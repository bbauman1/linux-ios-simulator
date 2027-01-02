// Unpacks compressed textures: BC, ETC2, EAC, PVRTC, and ASTC without high dynamic range.
#pragma once
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
/// The size of a block in pixels and bytes, and the MTLPixelFormat it is unpacked to. False if `format` isn't compressed or can't be unpacked.
int tm_block_format(uint32_t format, uint32_t *width, uint32_t *height, uint32_t *bytes, uint32_t *unpacked);
/// One block, into rows that are `stride` bytes apart
void tm_unpack_block(uint32_t format, const uint8_t *block, uint8_t *out, size_t stride);
/// Rows `first` to `last` of a whole PVRTC level of `width` x `height` pixels, both powers of two. Its blocks depend on their neighbors.
void tm_unpack_pvrtc(uint32_t format, const uint8_t *words, int width, int height, int first, int last, uint8_t *out, size_t stride);
#ifdef __cplusplus
}
#endif
