// Clean-room libcompression for Linux. COMPRESSION_ZLIB works; the other algorithms report an error.
#pragma once
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef enum {
  COMPRESSION_LZ4 = 0x100,
  COMPRESSION_LZ4_RAW = 0x101,
  COMPRESSION_ZLIB = 0x205,  // raw DEFLATE (RFC 1951), without the zlib header
  COMPRESSION_LZMA = 0x306,
  COMPRESSION_LZBITMAP = 0x702,
  COMPRESSION_LZFSE = 0x801,
  COMPRESSION_BROTLI = 0xB02,
} compression_algorithm;

size_t compression_encode_scratch_buffer_size(compression_algorithm algorithm);
size_t compression_decode_scratch_buffer_size(compression_algorithm algorithm);
// Both return the bytes written, or 0 on failure. Encoding fails if the result does not fit; decoding
// fills the buffer and stops.
size_t compression_encode_buffer(uint8_t *_Nonnull __restrict dst, size_t dst_size, const uint8_t *_Nonnull __restrict src, size_t src_size,
                                 void *_Nullable __restrict scratch, compression_algorithm algorithm);
size_t compression_decode_buffer(uint8_t *_Nonnull __restrict dst, size_t dst_size, const uint8_t *_Nonnull __restrict src, size_t src_size,
                                 void *_Nullable __restrict scratch, compression_algorithm algorithm);

typedef struct {
  uint8_t *_Nonnull dst_ptr;
  size_t dst_size;
  const uint8_t *_Nonnull src_ptr;
  size_t src_size;
  void *_Nullable state;
} compression_stream;

typedef enum { COMPRESSION_STREAM_ENCODE = 0, COMPRESSION_STREAM_DECODE = 1 } compression_stream_operation;
typedef enum { COMPRESSION_STREAM_FINALIZE = 0x0001 } compression_stream_flags;
typedef enum { COMPRESSION_STATUS_OK = 0, COMPRESSION_STATUS_ERROR = -1, COMPRESSION_STATUS_END = 1 } compression_status;

compression_status compression_stream_init(compression_stream *_Nonnull stream, compression_stream_operation operation,
                                           compression_algorithm algorithm);
compression_status compression_stream_process(compression_stream *_Nonnull stream, int flags);
compression_status compression_stream_destroy(compression_stream *_Nonnull stream);
#ifdef __cplusplus
}
#endif
