#include "blocks.h"
#include "lzfse/lzfse.h"
#include "lzfse/lzfse_internal.h"
#include <stdlib.h>
#include <string.h>

// LZ4's format: https://github.com/lz4/lz4/blob/dev/doc/lz4_Block_format.md. Apple's framing around it is described with COMPRESSION_LZ4:
// "bv41", size, compressed size, block; "bv4-", size, bytes; and "bv4$" at the end.

enum { HISTORY = 1 << 18, CHUNK = 1 << 20, LZ4_CHUNK = 1 << 16 };
#define MAGIC(a, b, c, d) ((uint32_t)(a) | (uint32_t)(b) << 8 | (uint32_t)(c) << 16 | (uint32_t)(d) << 24)
static uint32_t read4(const uint8_t *p) { uint32_t v; memcpy(&v, p, 4); return v; }
static uint64_t read8(const uint8_t *p) { uint64_t v; memcpy(&v, p, 8); return v; }
static void write4(uint8_t *p, uint32_t v) { memcpy(p, &v, 4); }

static int grow(uint8_t **buffer, size_t *room, size_t need) {
  if (need <= *room) return 1;
  size_t size = *room * 2 > need ? *room * 2 : need; uint8_t *new = realloc(*buffer, size); if (!new) return 0;
  *buffer = new; *room = size; return 1;
}

// MARK: LZ4 blocks

static size_t lz4_bound(size_t n) { return n + n / 255 + 16; }
static uint8_t *lz4_length(uint8_t *to, size_t left) { for (; left >= 255; left -= 255) *to++ = 255; *to++ = (uint8_t)left; return to; }
static uint8_t *lz4_part(uint8_t *to, const uint8_t *literals, size_t n, size_t match, size_t distance) {
  uint8_t *token = to++; *token = (uint8_t)((n < 15 ? n : 15) << 4); if (n >= 15) to = lz4_length(to, n - 15);
  if (n) memcpy(to, literals, n);
  to += n; if (!match) return to;
  *to++ = (uint8_t)distance; *to++ = (uint8_t)(distance >> 8); match -= 4; *token |= match < 15 ? match : 15; return match >= 15 ? lz4_length(to, match - 15) : to;
}
// `to` has lz4_bound(n) bytes.
static size_t lz4_encode(uint8_t *to, const uint8_t *from, size_t n) {
  uint8_t *start = to; size_t done = 0, at = 0, misses = 0; uint32_t *seen = n > 12 && n < UINT32_MAX ? calloc(1 << 14, sizeof *seen) : NULL;  // positions plus one
  // The last match starts at least 12 bytes before the end, and the last 5 bytes are literals.
  while (seen && at + 12 <= n) {
    uint32_t here = read4(from + at), *slot = seen + (here * 2654435761u >> 18); size_t old = *slot; *slot = (uint32_t)at + 1;
    if (!old-- || at - old > 65535 || read4(from + old) != here) { at += 1 + (misses++ >> 6); continue; }  // data that hardly repeats is passed over faster and faster
    misses = 0; size_t length = 4; while (at + length < n - 5 && from[old + length] == from[at + length]) length++;
    while (at > done && old && from[at - 1] == from[old - 1]) { at--; old--; length++; }
    to = lz4_part(to, from + done, at - done, length, at - old); at += length; done = at;
  }
  free(seen); to = lz4_part(to, from + done, n - done, 0, 0); return (size_t)(to - start);
}
static int lz4_read_length(const uint8_t **p, const uint8_t *end, size_t *length) { uint8_t b; do { if (*p == end) return 0; b = *(*p)++; *length += b; } while (b == 255); return 1; }
// Adds the block to s->out[..to]. `limit` is where the output has to end, if that is known.
static int lz4_decode(Blocks *s, const uint8_t *p, size_t n, size_t limit) {
  const uint8_t *end = p + n;
  while (p < end) {
    uint8_t token = *p++; size_t literals = token >> 4, match = token & 15;
    if (literals == 15 && !lz4_read_length(&p, end, &literals)) return 0;
    if (literals > (size_t)(end - p) || literals > limit - s->to || !grow(&s->out, &s->room, s->to + literals + 1)) return 0;
    memcpy(s->out + s->to, p, literals); s->to += literals; p += literals; if (p == end) return 1;  // the last part has no match
    if (end - p < 2) return 0;
    size_t distance = p[0] | (size_t)p[1] << 8; p += 2; if (match == 15 && !lz4_read_length(&p, end, &match)) return 0;
    match += 4; if (!distance || distance > s->to || match > limit - s->to || !grow(&s->out, &s->room, s->to + match)) return 0;
    uint8_t *to = s->out + s->to; const uint8_t *old = to - distance; for (size_t i = 0; i < match; i++) to[i] = old[i];
    s->to += match;
  }
  return 0;  // no last part
}

// MARK: Reading

// How many bytes the next block has, as far as its first bytes say. 0 means that they make no sense.
static size_t block_size(const Blocks *s) {
  const uint8_t *p = s->in; size_t n = s->in_n; if (n < 4) return 4;
  switch (read4(p)) {
    case MAGIC('b', 'v', '4', '1'): return s->kind != BLOCKS_LZ4 ? 0 : n < 12 ? 12 : 12 + (size_t)read4(p + 8);
    case MAGIC('b', 'v', '4', '-'): return s->kind != BLOCKS_LZ4 ? 0 : n < 8 ? 8 : 8 + (size_t)read4(p + 4);
    case MAGIC('b', 'v', '4', '$'): return s->kind == BLOCKS_LZ4 ? 4 : 0;
  }
  if (s->kind != BLOCKS_LZFSE) return 0;
  switch (read4(p)) {
    case LZFSE_ENDOFSTREAM_BLOCK_MAGIC: return 4;
    case LZFSE_UNCOMPRESSED_BLOCK_MAGIC: return n < 8 ? 8 : 8 + (size_t)read4(p + 4);
    case LZFSE_COMPRESSEDLZVN_BLOCK_MAGIC: return n < 12 ? 12 : 12 + (size_t)read4(p + 8);
    case LZFSE_COMPRESSEDV1_BLOCK_MAGIC: {
      size_t head = sizeof(lzfse_compressed_block_header_v1); if (n < head) return head;
      const lzfse_compressed_block_header_v1 *h = NULL; return head + read4(p + (size_t)&h->n_literal_payload_bytes) + read4(p + (size_t)&h->n_lmd_payload_bytes);
    }
    case LZFSE_COMPRESSEDV2_BLOCK_MAGIC: {
      if (n < 32) return 32;
      size_t head = (uint32_t)read8(p + 24); return head < 32 || head > sizeof(lzfse_compressed_block_header_v1) ? 0 : head + (read8(p + 8) >> 20 & 0xFFFFF) + (read8(p + 16) >> 40 & 0xFFFFF);
    }
  }
  return 0;
}
static int read_block(Blocks *s) {
  const uint8_t *p = s->in; uint32_t magic = read4(p); size_t raw;
  if (magic == LZFSE_ENDOFSTREAM_BLOCK_MAGIC || magic == MAGIC('b', 'v', '4', '$')) return s->ended = 1;
  raw = read4(p + 4);
  if (s->to > HISTORY) { memmove(s->out, s->out + s->to - HISTORY, HISTORY); s->to = HISTORY; }
  s->from = s->to; if (!grow(&s->out, &s->room, s->to + raw + 64)) return 0;
  if (magic == MAGIC('b', 'v', '4', '-')) { memcpy(s->out + s->to, p + 8, raw); s->to += raw; return 1; }
  if (magic == MAGIC('b', 'v', '4', '1')) return lz4_decode(s, p + 12, s->in_n - 12, s->to + raw) && s->to - s->from == raw;
  lzfse_decoder_state *state = calloc(1, sizeof *state); if (!state) return 0;
  state->src_begin = state->src = p; state->src_end = p + s->in_n; state->dst_begin = s->out; state->dst = s->out + s->to; state->dst_end = state->dst + raw;
  int status = lzfse_decode(state); size_t made = (size_t)(state->dst - s->out) - s->to; free(state);
  s->to += made; return status != LZFSE_STATUS_ERROR && made == raw;
}

// MARK: Writing

static int write_block(Blocks *s) {
  size_t n = s->in_n; s->from = s->to = 0; if (!n && s->kind != BLOCKS_LZ4_RAW) return 1;
  if (s->kind == BLOCKS_LZFSE) {
    if (!grow(&s->out, &s->room, n + 4096)) return 0;
    size_t made = lzfse_encode_buffer(s->out, s->room, s->in, n, NULL); if (made < 4 || read4(s->out + made - 4) != LZFSE_ENDOFSTREAM_BLOCK_MAGIC) return 0;
    s->to = made - 4;
  } else {
    size_t head = s->kind == BLOCKS_LZ4 ? 12 : 0; if (!grow(&s->out, &s->room, head + lz4_bound(n))) return 0;
    size_t made = lz4_encode(s->out + head, s->in, n);
    if (!head) s->to = made;
    else if (made < n) { write4(s->out, MAGIC('b', 'v', '4', '1')); write4(s->out + 4, (uint32_t)n); write4(s->out + 8, (uint32_t)made); s->to = made + 12; }
    else { write4(s->out, MAGIC('b', 'v', '4', '-')); write4(s->out + 4, (uint32_t)n); memcpy(s->out + 8, s->in, n); s->to = n + 8; }
  }
  s->in_n = 0; return 1;
}

int blocks_step(Blocks *s, const uint8_t **in, size_t *in_size, uint8_t **out, size_t *out_size, int last) {
  for (;;) {
    size_t n = s->to - s->from; if (n > *out_size) n = *out_size;
    if (n) { memcpy(*out, s->out + s->from, n); s->from += n; *out += n; *out_size -= n; }
    if (s->from < s->to) return 0;
    if (s->ended) return 1;
    // Exactly what the next block needs, so that whatever follows the end stays with the caller
    size_t want = s->kind == BLOCKS_LZ4_RAW ? SIZE_MAX : !s->decode ? s->kind == BLOCKS_LZFSE ? CHUNK : LZ4_CHUNK : block_size(s); if (!want) return -1;
    size_t take = want - s->in_n < *in_size ? want - s->in_n : *in_size;
    if (take) { if (!grow(&s->in, &s->in_room, s->in_n + take + 32)) return -1;  // Apple's decoder looks a few bytes past the end of damaged data
      memcpy(s->in + s->in_n, *in, take); s->in_n += take; *in += take; *in_size -= take; }
    int all = last && !*in_size;
    if (s->decode && s->kind != BLOCKS_LZ4_RAW) {
      if (s->in_n < want) return 0;
      if (block_size(s) != want) continue;  // now the rest of the block is known
      if (!read_block(s)) return -1;
      s->in_n = 0; continue;
    }
    if (s->in_n < want && !all) return 0;
    if (s->decode) { if (!lz4_decode(s, s->in, s->in_n, SIZE_MAX)) return -1; s->ended = 1; continue; }
    if (!write_block(s)) return -1;
    if (all && !s->in_n) {
      if (s->kind != BLOCKS_LZ4_RAW) { if (!grow(&s->out, &s->room, s->to + 4)) return -1; write4(s->out + s->to, s->kind == BLOCKS_LZFSE ? LZFSE_ENDOFSTREAM_BLOCK_MAGIC : MAGIC('b', 'v', '4', '$')); s->to += 4; }
      s->ended = 1;
    }
  }
}
void blocks_free(Blocks *s) { free(s->in); free(s->out); }
