// Flate (RFC 1950 and 1951), which most streams in a PDF are packed with. Small, and without another library.
#include "pdf.h"
#include <stdlib.h>
#include <string.h>

struct state { const uint8_t *in; size_t count, at; uint32_t hold; int held; bool failed; uint8_t *out; size_t size, room; };
struct codes { uint16_t count[16], symbol[288]; };

static int bits(struct state *s, int need) {
  while (s->held < need) {
    if (s->at == s->count) { s->failed = true; return 0; }
    s->hold |= (uint32_t)s->in[s->at++] << s->held; s->held += 8;
  }
  int value = (int)(s->hold & ((1u << need) - 1));
  s->hold >>= need; s->held -= need;
  return value;
}
static void put(struct state *s, uint8_t byte) {
  if (s->size == s->room) {
    uint8_t *more = s->room < ((size_t)1 << 30) ? realloc(s->out, s->room * 2) : NULL;
    if (!more) { s->failed = true; return; }
    s->out = more; s->room *= 2;
  }
  s->out[s->size++] = byte;
}
static int next(struct state *s, const struct codes *c) {
  int code = 0, first = 0, index = 0;
  for (int length = 1; length < 16; length++) {
    code |= bits(s, 1);
    if (s->failed) return -1;
    int count = c->count[length];
    if (code - count < first) return c->symbol[index + code - first];
    index += count; first = (first + count) << 1; code <<= 1;
  }
  s->failed = true;
  return -1;
}
static void make(struct codes *c, const uint8_t *lengths, int n) {
  uint16_t start[16] = {0};
  memset(c->count, 0, sizeof c->count);
  for (int i = 0; i < n; i++) c->count[lengths[i]]++;
  c->count[0] = 0;
  for (int i = 1; i < 15; i++) start[i + 1] = start[i] + c->count[i];
  for (int i = 0; i < n; i++) if (lengths[i]) c->symbol[start[lengths[i]]++] = (uint16_t)i;
}
static void block(struct state *s, const struct codes *literals, const struct codes *distances) {
  static const uint16_t base[] = {3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258};
  static const uint8_t extra[] = {0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0};
  static const uint16_t far[] = {1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577};
  while (!s->failed) {
    int symbol = next(s, literals);
    if (symbol < 0 || symbol == 256) return;
    if (symbol < 256) { put(s, (uint8_t)symbol); continue; }
    if ((symbol -= 257) >= 29) break;
    int length = base[symbol] + bits(s, extra[symbol]), d = next(s, distances);
    if (d < 0 || d >= 30) break;
    size_t back = far[d] + (size_t)bits(s, d < 4 ? 0 : d / 2 - 1);
    if (back > s->size) break;
    while (length-- && !s->failed) put(s, s->out[s->size - back]);
  }
  s->failed = true;
}
size_t sim_pdf_inflate(const uint8_t *bytes, size_t count, uint8_t **out) {
  struct state s = {.in = bytes, .count = count, .room = count * 4 + 256};
  bool wrapped = count >= 2 && (bytes[0] & 15) == 8 && (bytes[0] << 8 | bytes[1]) % 31 == 0;
  s.at = wrapped ? 2 : 0; s.out = malloc(s.room); *out = NULL;
  if (!s.out) return 0;
  struct codes literals, distances;
  for (int last = 0; !last && !s.failed;) {
    last = bits(&s, 1);
    int kind = bits(&s, 2);
    uint8_t lengths[320] = {0};
    if (s.failed) break;
    if (kind == 0) {
      s.hold = 0; s.held = 0;
      if (s.at + 4 > s.count) { s.failed = true; break; }
      size_t n = s.in[s.at] | (size_t)s.in[s.at + 1] << 8;
      s.at += 4;
      while (n-- && !s.failed) { if (s.at == s.count) s.failed = true; else put(&s, s.in[s.at++]); }
    } else if (kind == 1) {
      for (int i = 0; i < 288; i++) lengths[i] = i < 144 ? 8 : i < 256 ? 9 : i < 280 ? 7 : 8;
      make(&literals, lengths, 288);
      memset(lengths, 5, 30); make(&distances, lengths, 30);
      block(&s, &literals, &distances);
    } else if (kind == 2) {
      static const uint8_t order[19] = {16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15};
      int n = bits(&s, 5) + 257, d = bits(&s, 5) + 1, c = bits(&s, 4) + 4;
      for (int i = 0; i < c; i++) lengths[order[i]] = (uint8_t)bits(&s, 3);
      make(&literals, lengths, 19);
      memset(lengths, 0, sizeof lengths);
      if (n > 286 || d > 30) { s.failed = true; break; }
      for (int i = 0; i < n + d && !s.failed;) {
        int symbol = next(&s, &literals);
        if (symbol < 0) break;
        if (symbol < 16) { lengths[i++] = (uint8_t)symbol; continue; }
        uint8_t again = symbol == 16 && i ? lengths[i - 1] : 0;
        int times = symbol == 16 ? 3 + bits(&s, 2) : symbol == 17 ? 3 + bits(&s, 3) : 11 + bits(&s, 7);
        while (times-- && i < n + d) lengths[i++] = again;
      }
      if (s.failed) break;
      make(&literals, lengths, n); make(&distances, lengths + n, d);
      block(&s, &literals, &distances);
    } else s.failed = true;
  }
  if (s.failed && !s.size) { free(s.out); return 0; }
  *out = s.out;
  return s.size;
}
