#include <Compression/compression.h>
#include "blocks.h"
#include <dlfcn.h>
#include <limits.h>
#include <stdlib.h>
#include <zlib.h>

// zlib is always there, and so are LZFSE and LZ4 (blocks.c). Brotli and LZMA use the system's libraries if they are installed, as they are on Ubuntu; they are looked
// up when first needed, so that building and running apps doesn't depend on them.

typedef struct lzma_internal lzma_internal;
typedef struct {  // lzma_stream of liblzma 5
  const uint8_t *next_in; size_t avail_in; uint64_t total_in;
  uint8_t *next_out; size_t avail_out; uint64_t total_out;
  const void *allocator; lzma_internal *internal;
  void *reserved_pointers[4]; uint64_t reserved_64[2]; size_t reserved_sizes[2]; int reserved_enums[2];
} Lzma;

static struct {
  void *(*decoder)(void *, void *, void *); void (*freeDecoder)(void *);
  int (*decode)(void *, size_t *, const uint8_t **, size_t *, uint8_t **, size_t *);
  void *(*encoder)(void *, void *, void *); void (*freeEncoder)(void *);
  int (*set)(void *, int, uint32_t), (*isFinished)(void *);
  int (*encode)(void *, int, size_t *, const uint8_t **, size_t *, uint8_t **, size_t *);
  int (*lzmaEncoder)(Lzma *, uint32_t, int), (*lzmaDecoder)(Lzma *, uint64_t, uint32_t), (*lzmaCode)(Lzma *, int);
  void (*lzmaEnd)(Lzma *);
} lib;

static void *look(void *from, const char *name) { return from ? dlsym(from, name) : NULL; }
static int hasBrotli(void) {
  static int state;  // 1 = no, 2 = yes; looking twice does no harm
  if (!state) {
    void *d = dlopen("libbrotlidec.so.1", RTLD_NOW), *e = dlopen("libbrotlienc.so.1", RTLD_NOW);
    lib.decoder = look(d, "BrotliDecoderCreateInstance"); lib.freeDecoder = look(d, "BrotliDecoderDestroyInstance"); lib.decode = look(d, "BrotliDecoderDecompressStream");
    lib.encoder = look(e, "BrotliEncoderCreateInstance"); lib.freeEncoder = look(e, "BrotliEncoderDestroyInstance"); lib.encode = look(e, "BrotliEncoderCompressStream");
    lib.set = look(e, "BrotliEncoderSetParameter"); lib.isFinished = look(e, "BrotliEncoderIsFinished");
    state = lib.decoder && lib.freeDecoder && lib.decode && lib.encoder && lib.freeEncoder && lib.encode && lib.set && lib.isFinished ? 2 : 1;
  }
  return state == 2;
}
static int hasLzma(void) {
  static int state;
  if (!state) {
    void *l = dlopen("liblzma.so.5", RTLD_NOW);
    lib.lzmaEncoder = look(l, "lzma_easy_encoder"); lib.lzmaDecoder = look(l, "lzma_stream_decoder"); lib.lzmaCode = look(l, "lzma_code"); lib.lzmaEnd = look(l, "lzma_end");
    state = lib.lzmaEncoder && lib.lzmaDecoder && lib.lzmaCode && lib.lzmaEnd ? 2 : 1;
  }
  return state == 2;
}

typedef struct { compression_algorithm kind; int decode, ended; z_stream z; void *brotli; Lzma lzma; Blocks blocks; } State;
static int hasBlocks(compression_algorithm a) { return a == COMPRESSION_LZFSE || a == COMPRESSION_LZ4 || a == COMPRESSION_LZ4_RAW; }

size_t compression_encode_scratch_buffer_size(compression_algorithm a) { (void)a; return 1; }
size_t compression_decode_scratch_buffer_size(compression_algorithm a) { (void)a; return 1; }

static int start(State *st) {
  switch (st->kind) {
    case COMPRESSION_ZLIB:
      // Negative window bits mean raw DEFLATE. Apple documents level 5 for encoding.
      return (st->decode ? inflateInit2(&st->z, -15) : deflateInit2(&st->z, 5, Z_DEFLATED, -15, 8, Z_DEFAULT_STRATEGY)) == Z_OK;
    case COMPRESSION_BROTLI:
      if (!hasBrotli()) return 0;
      st->brotli = st->decode ? lib.decoder(NULL, NULL, NULL) : lib.encoder(NULL, NULL, NULL);
      if (st->brotli && !st->decode) lib.set(st->brotli, 1, 2);  // BROTLI_PARAM_QUALITY; Apple documents level 2
      return st->brotli != NULL;
    case COMPRESSION_LZMA:
      if (!hasLzma()) return 0;
      return (st->decode ? lib.lzmaDecoder(&st->lzma, UINT64_MAX, 0) : lib.lzmaEncoder(&st->lzma, 6, 0)) == 0;  // Apple documents level 6
    case COMPRESSION_LZFSE: case COMPRESSION_LZ4: case COMPRESSION_LZ4_RAW:
      st->blocks.kind = st->kind == COMPRESSION_LZFSE ? BLOCKS_LZFSE : st->kind == COMPRESSION_LZ4 ? BLOCKS_LZ4 : BLOCKS_LZ4_RAW; st->blocks.decode = st->decode; return 1;
    default: return 0;
  }
}

compression_status compression_stream_init(compression_stream *s, compression_stream_operation op, compression_algorithm a) {
  s->state = NULL;
  State *st = calloc(1, sizeof *st);
  if (!st) return COMPRESSION_STATUS_ERROR;
  st->kind = a; st->decode = op == COMPRESSION_STREAM_DECODE;
  if (!start(st)) { free(st); return COMPRESSION_STATUS_ERROR; }
  s->state = st;
  return COMPRESSION_STATUS_OK;
}

// One step: -1 is an error, 1 the end, and 0 neither.
static int step(State *st, const uint8_t **in, size_t *in_size, uint8_t **out, size_t *out_size, int last) {
  if (hasBlocks(st->kind)) return blocks_step(&st->blocks, in, in_size, out, out_size, last);
  if (st->kind == COMPRESSION_BROTLI) {
    if (st->decode) { int r = lib.decode(st->brotli, in_size, in, out_size, out, NULL); return r == 0 ? -1 : r == 1; }
    if (!lib.encode(st->brotli, last ? 2 : 0, in_size, in, out_size, out, NULL)) return -1;
    return last && lib.isFinished(st->brotli);
  }
  if (st->kind == COMPRESSION_LZMA) {
    st->lzma.next_in = *in; st->lzma.avail_in = *in_size; st->lzma.next_out = *out; st->lzma.avail_out = *out_size;
    int r = lib.lzmaCode(&st->lzma, last ? 3 : 0);  // LZMA_FINISH, LZMA_RUN
    *in = st->lzma.next_in; *in_size = st->lzma.avail_in; *out = st->lzma.next_out; *out_size = st->lzma.avail_out;
    return r == 1 ? 1 : r == 0 || r == 10 ? 0 : -1;  // LZMA_STREAM_END, LZMA_OK, LZMA_BUF_ERROR
  }
  uInt n = *in_size > INT_MAX ? INT_MAX : (uInt)*in_size, room = *out_size > INT_MAX ? INT_MAX : (uInt)*out_size;
  last = last && n == *in_size;
  st->z.next_in = (Bytef *)*in; st->z.avail_in = n; st->z.next_out = *out; st->z.avail_out = room;
  int r = st->decode ? inflate(&st->z, Z_NO_FLUSH) : deflate(&st->z, last ? Z_FINISH : Z_NO_FLUSH);
  *in += n - st->z.avail_in; *in_size -= n - st->z.avail_in; *out += room - st->z.avail_out; *out_size -= room - st->z.avail_out;
  return r == Z_STREAM_END ? 1 : r == Z_OK || r == Z_BUF_ERROR ? 0 : -1;
}

compression_status compression_stream_process(compression_stream *s, int flags) {
  State *st = s->state;
  int finalize = flags & COMPRESSION_STREAM_FINALIZE;
  if (!st) return COMPRESSION_STATUS_ERROR;
  if (st->ended) return COMPRESSION_STATUS_END;
  for (;;) {
    size_t in = s->src_size, out = s->dst_size;
    int r = step(st, &s->src_ptr, &s->src_size, &s->dst_ptr, &s->dst_size, finalize);
    if (r > 0) { st->ended = 1; return COMPRESSION_STATUS_END; }
    if (r < 0) return COMPRESSION_STATUS_ERROR;
    if (!s->dst_size) return COMPRESSION_STATUS_OK;
    if (in != s->src_size || out != s->dst_size) continue;
    // No progress with room to write: more input is needed, and with FINALIZE none will come.
    return finalize && !s->src_size ? COMPRESSION_STATUS_ERROR : COMPRESSION_STATUS_OK;
  }
}

compression_status compression_stream_destroy(compression_stream *s) {
  State *st = s->state;
  if (!st) return COMPRESSION_STATUS_ERROR;
  if (st->kind == COMPRESSION_BROTLI) { if (st->decode) lib.freeDecoder(st->brotli); else lib.freeEncoder(st->brotli); }
  else if (st->kind == COMPRESSION_LZMA) lib.lzmaEnd(&st->lzma);
  else if (hasBlocks(st->kind)) blocks_free(&st->blocks);
  else if (st->decode) inflateEnd(&st->z); else deflateEnd(&st->z);
  free(st);
  s->state = NULL;
  return COMPRESSION_STATUS_OK;
}

static size_t whole(uint8_t *dst, size_t dst_size, const uint8_t *src, size_t src_size, compression_algorithm a, int decode) {
  compression_stream s;
  if (compression_stream_init(&s, decode ? COMPRESSION_STREAM_DECODE : COMPRESSION_STREAM_ENCODE, a)) return 0;
  s.src_ptr = src; s.src_size = src_size; s.dst_ptr = dst; s.dst_size = dst_size;
  compression_status r = compression_stream_process(&s, COMPRESSION_STREAM_FINALIZE);
  size_t made = dst_size - s.dst_size;
  compression_stream_destroy(&s);
  return r == COMPRESSION_STATUS_END || (decode && r == COMPRESSION_STATUS_OK) ? made : 0;
}
size_t compression_encode_buffer(uint8_t *restrict dst, size_t dn, const uint8_t *restrict src, size_t sn, void *restrict scratch, compression_algorithm a) {
  (void)scratch;
  return whole(dst, dn, src, sn, a, 0);
}
size_t compression_decode_buffer(uint8_t *restrict dst, size_t dn, const uint8_t *restrict src, size_t sn, void *restrict scratch, compression_algorithm a) {
  (void)scratch;
  return whole(dst, dn, src, sn, a, 1);
}
