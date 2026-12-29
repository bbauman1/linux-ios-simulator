#pragma once
// The vImage functions for 8-bit, 4-channel images that apps use to shrink, blur and tint. Clean room, from public documentation.
#include <CoreFoundation/CoreFoundation.h>
#include <CoreGraphics/CoreGraphics.h>
typedef unsigned long vImagePixelCount;
typedef ssize_t vImage_Error;
typedef uint32_t vImage_Flags;
typedef uint8_t Pixel_8888[4];
typedef struct vImage_Buffer { void *data; vImagePixelCount height, width; size_t rowBytes; } vImage_Buffer;
enum { kvImageNoFlags = 0, kvImageLeaveAlphaUnchanged = 1, kvImageCopyInPlace = 2, kvImageBackgroundColorFill = 4, kvImageEdgeExtend = 8, kvImageDoNotTile = 16, kvImageHighQualityResampling = 32,
       kvImageTruncateKernel = 64, kvImageGetTempBufferSize = 128, kvImageNoAllocate = 512 };
enum { kvImageNoError = 0, kvImageRoiLargerThanInputBuffer = -21766, kvImageInvalidKernelSize = -21767, kvImageInvalidEdgeStyle = -21768, kvImageMemoryAllocationError = -21771, kvImageNullPointerArgument = -21772, kvImageInvalidParameter = -21773,
       kvImageBufferSizeMismatch = -21774, kvImageUnknownFlagsBit = -21775, kvImageInvalidImageFormat = -21778 };
typedef struct vImage_CGImageFormat { uint32_t bitsPerComponent, bitsPerPixel; CGColorSpaceRef colorSpace; CGBitmapInfo bitmapInfo; uint32_t version; const CGFloat *decode; CGColorRenderingIntent renderingIntent; } vImage_CGImageFormat;
/// Averages when it shrinks, and mixes neighbours when it enlarges. Apple uses a Lanczos filter, so pixels differ slightly.
CF_EXPORT vImage_Error vImageScale_ARGB8888(const vImage_Buffer *src, const vImage_Buffer *dst, void *temp, vImage_Flags flags);
/// Kernels must be odd. Edges are always extended.
CF_EXPORT vImage_Error vImageBoxConvolve_ARGB8888(const vImage_Buffer *src, const vImage_Buffer *dst, void *temp, vImagePixelCount x, vImagePixelCount y, uint32_t kernelHeight, uint32_t kernelWidth, const Pixel_8888 background, vImage_Flags flags);
CF_EXPORT vImage_Error vImageMatrixMultiply_ARGB8888(const vImage_Buffer *src, const vImage_Buffer *dst, const int16_t matrix[16], int32_t divisor, const int16_t *preBias, const int32_t *postBias, vImage_Flags flags);
CF_EXPORT vImage_Error vImagePermuteChannels_ARGB8888(const vImage_Buffer *src, const vImage_Buffer *dst, const uint8_t map[4], vImage_Flags flags);
/// 8 bits per component and 32 per pixel only.
CF_EXPORT vImage_Error vImageBuffer_InitWithCGImage(vImage_Buffer *buffer, vImage_CGImageFormat *format, const CGFloat *background, CGImageRef image, vImage_Flags flags);
CF_EXPORT CGImageRef vImageCreateCGImageFromBuffer(const vImage_Buffer *buffer, const vImage_CGImageFormat *format, void (*callback)(void *info, void *data), void *info, vImage_Flags flags, vImage_Error *error) CF_RETURNS_RETAINED;
