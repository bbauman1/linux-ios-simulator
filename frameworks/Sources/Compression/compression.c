#include <Compression/compression.h>
#include <limits.h>
#include <stdlib.h>
#include <zlib.h>

typedef struct { z_stream z; int decode; int ended; } State;

size_t compression_encode_scratch_buffer_size(compression_algorithm a) { (void)a; return 1; }
size_t compression_decode_scratch_buffer_size(compression_algorithm a) { (void)a; return 1; }

compression_status compression_stream_init(compression_stream *s, compression_stream_operation op, compression_algorithm a) {
  s->state = NULL;
  if (a != COMPRESSION_ZLIB) return COMPRESSION_STATUS_ERROR;
  State *st = calloc(1, sizeof *st);
  if (!st) return COMPRESSION_STATUS_ERROR;
  st->decode = op == COMPRESSION_STREAM_DECODE;
  // Negative window bits mean raw DEFLATE. Apple documents level 5 for encoding.
  int r = st->decode ? inflateInit2(&st->z, -15) : deflateInit2(&st->z, 5, Z_DEFLATED, -15, 8, Z_DEFAULT_STRATEGY);
  if (r != Z_OK) { free(st); return COMPRESSION_STATUS_ERROR; }
  s->state = st;
  return COMPRESSION_STATUS_OK;
}

compression_status compression_stream_process(compression_stream *s, int flags) {
  State *st = s->state;
  int finalize = flags & COMPRESSION_STREAM_FINALIZE;
  if (!st) return COMPRESSION_STATUS_ERROR;
  if (st->ended) return COMPRESSION_STATUS_END;
  for (;;) {
    uInt in = s->src_size > INT_MAX ? INT_MAX : (uInt)s->src_size, out = s->dst_size > INT_MAX ? INT_MAX : (uInt)s->dst_size;
    int all = in == s->src_size;
    st->z.next_in = (Bytef *)s->src_ptr; st->z.avail_in = in;
    st->z.next_out = s->dst_ptr; st->z.avail_out = out;
    int r = st->decode ? inflate(&st->z, Z_NO_FLUSH) : deflate(&st->z, finalize && all ? Z_FINISH : Z_NO_FLUSH);
    size_t used = in - st->z.avail_in, made = out - st->z.avail_out;
    s->src_ptr += used; s->src_size -= used;
    s->dst_ptr += made; s->dst_size -= made;
    if (r == Z_STREAM_END) { st->ended = 1; return COMPRESSION_STATUS_END; }
    if (r != Z_OK && r != Z_BUF_ERROR) return COMPRESSION_STATUS_ERROR;
    if (!s->dst_size) return COMPRESSION_STATUS_OK;
    if (used || made) continue;
    // No progress with room to write: more input is needed, and with FINALIZE none will come.
    return finalize && !s->src_size ? COMPRESSION_STATUS_ERROR : COMPRESSION_STATUS_OK;
  }
}

compression_status compression_stream_destroy(compression_stream *s) {
  State *st = s->state;
  if (!st) return COMPRESSION_STATUS_ERROR;
  if (st->decode) inflateEnd(&st->z); else deflateEnd(&st->z);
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
