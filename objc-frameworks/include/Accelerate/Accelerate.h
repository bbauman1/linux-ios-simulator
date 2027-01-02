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
       kvImageTruncateKernel = 64, kvImageGetTempBufferSize = 128, kvImagePrintDiagnosticsToConsole = 256, kvImageNoAllocate = 512 };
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
CF_EXPORT CGImageRef vImageCreateCGImageFromBuffer(const vImage_Buffer *buffer, const vImage_CGImageFormat *format, void (*callback)(void *info, void *data), void *info, vImage_Flags flags, vImage_Error *error);

// Alpha comes first, as in the functions' names. Other orders go through vImagePermuteChannels_ARGB8888.
CF_EXPORT vImage_Error vImagePremultiplyData_ARGB8888(const vImage_Buffer *src, const vImage_Buffer *dst, vImage_Flags flags);
CF_EXPORT vImage_Error vImageUnpremultiplyData_ARGB8888(const vImage_Buffer *src, const vImage_Buffer *dst, vImage_Flags flags);
CF_EXPORT vImage_Error vImagePremultiplyData_RGBA8888(const vImage_Buffer *src, const vImage_Buffer *dst, vImage_Flags flags);
CF_EXPORT vImage_Error vImageUnpremultiplyData_RGBA8888(const vImage_Buffer *src, const vImage_Buffer *dst, vImage_Flags flags);
CF_EXPORT vImage_Error vImageScale_Planar8(const vImage_Buffer *src, const vImage_Buffer *dst, void *temp, vImage_Flags flags);
CF_EXPORT vImage_Error vImageExtractChannel_ARGB8888(const vImage_Buffer *src, const vImage_Buffer *dst, long channel, vImage_Flags flags);
/// The mask's bit 8 is the first channel, and 1 the last.
CF_EXPORT vImage_Error vImageOverwriteChannels_ARGB8888(const vImage_Buffer *channel, const vImage_Buffer *src, const vImage_Buffer *dst, uint8_t mask, vImage_Flags flags);

// Between RGB and video's brightness and color planes, where two by two pixels share a color.
typedef struct { float Yp, Cr_R, Cr_G, Cb_G, Cb_B; } vImage_YpCbCrToARGBMatrix;
typedef struct { float R_Yp, G_Yp, B_Yp, R_Cb, G_Cb, B_Cb_R_Cr, G_Cr, B_Cr; } vImage_ARGBToYpCbCrMatrix;
typedef struct { int32_t Yp_bias, CbCr_bias, YpRangeMax, CbCrRangeMax, YpMax, YpMin, CbCrMax, CbCrMin; } vImage_YpCbCrPixelRange;
typedef struct { vImage_YpCbCrToARGBMatrix matrix; vImage_YpCbCrPixelRange range; } vImage_YpCbCrToARGB;
typedef struct { vImage_ARGBToYpCbCrMatrix matrix; vImage_YpCbCrPixelRange range; } vImage_ARGBToYpCbCr;
typedef enum { kvImage422CbYpCrYp8 = 0, kvImage422YpCbYpCr8 = 1, kvImage420Yp8_Cb8_Cr8 = 3, kvImage420Yp8_CbCr8 = 4 } vImageYpCbCrType;
typedef enum { kvImageARGB8888 = 0 } vImageARGBType;
CF_EXPORT const vImage_YpCbCrToARGBMatrix *const kvImage_YpCbCrToARGBMatrix_ITU_R_601_4, *const kvImage_YpCbCrToARGBMatrix_ITU_R_709_2;
CF_EXPORT const vImage_ARGBToYpCbCrMatrix *const kvImage_ARGBToYpCbCrMatrix_ITU_R_601_4, *const kvImage_ARGBToYpCbCrMatrix_ITU_R_709_2;
CF_EXPORT vImage_Error vImageConvert_YpCbCrToARGB_GenerateConversion(const vImage_YpCbCrToARGBMatrix *matrix, const vImage_YpCbCrPixelRange *range, vImage_YpCbCrToARGB *out, vImageYpCbCrType in, vImageARGBType to, vImage_Flags flags);
CF_EXPORT vImage_Error vImageConvert_ARGBToYpCbCr_GenerateConversion(const vImage_ARGBToYpCbCrMatrix *matrix, const vImage_YpCbCrPixelRange *range, vImage_ARGBToYpCbCr *out, vImageARGBType in, vImageYpCbCrType to, vImage_Flags flags);
CF_EXPORT vImage_Error vImageConvert_420Yp8_CbCr8ToARGB8888(const vImage_Buffer *yp, const vImage_Buffer *cbcr, const vImage_Buffer *dst, const vImage_YpCbCrToARGB *info, const uint8_t map[4], uint8_t alpha, vImage_Flags flags);
CF_EXPORT vImage_Error vImageConvert_420Yp8_Cb8_Cr8ToARGB8888(const vImage_Buffer *yp, const vImage_Buffer *cb, const vImage_Buffer *cr, const vImage_Buffer *dst, const vImage_YpCbCrToARGB *info, const uint8_t map[4], uint8_t alpha, vImage_Flags flags);
CF_EXPORT vImage_Error vImageConvert_ARGB8888To420Yp8_CbCr8(const vImage_Buffer *src, const vImage_Buffer *yp, const vImage_Buffer *cbcr, const vImage_ARGBToYpCbCr *info, const uint8_t map[4], vImage_Flags flags);
CF_EXPORT vImage_Error vImageConvert_ARGB8888To420Yp8_Cb8_Cr8(const vImage_Buffer *src, const vImage_Buffer *yp, const vImage_Buffer *cb, const vImage_Buffer *cr, const vImage_ARGBToYpCbCr *info, const uint8_t map[4], vImage_Flags flags);

// One channel at a time.
typedef uint8_t Pixel_8;
typedef uint8_t Pixel_88[2];
typedef uint16_t Pixel_16U, Pixel_ARGB_16U[4];
typedef float Pixel_F, Pixel_FFFF[4];
// Scaling as vImageScale_ARGB8888 does it, for other kinds of pixels.
CF_EXPORT vImage_Error vImageScale_ARGB16U(const vImage_Buffer *src, const vImage_Buffer *dst, void *_Nullable temp, vImage_Flags flags);
CF_EXPORT vImage_Error vImageScale_ARGBFFFF(const vImage_Buffer *src, const vImage_Buffer *dst, void *_Nullable temp, vImage_Flags flags);
CF_EXPORT vImage_Error vImageScale_Planar16U(const vImage_Buffer *src, const vImage_Buffer *dst, void *_Nullable temp, vImage_Flags flags);
CF_EXPORT vImage_Error vImageScale_PlanarF(const vImage_Buffer *src, const vImage_Buffer *dst, void *_Nullable temp, vImage_Flags flags);
// Leaving out the first channel.
CF_EXPORT vImage_Error vImageConvert_ARGB8888toRGB888(const vImage_Buffer *src, const vImage_Buffer *dst, vImage_Flags flags);
CF_EXPORT vImage_Error vImageConvert_ARGB16UtoRGB16U(const vImage_Buffer *src, const vImage_Buffer *dst, vImage_Flags flags);
CF_EXPORT vImage_Error vImageConvert_ARGBFFFFtoRGBFFF(const vImage_Buffer *src, const vImage_Buffer *dst, vImage_Flags flags);
CF_EXPORT vImage_Error vImageBuffer_Init(vImage_Buffer *buffer, vImagePixelCount height, vImagePixelCount width, uint32_t pixelBits, vImage_Flags flags);
/// Kernels must be odd. Edges are always extended.
CF_EXPORT vImage_Error vImageBoxConvolve_Planar8(const vImage_Buffer *src, const vImage_Buffer *dst, void *temp, vImagePixelCount x, vImagePixelCount y, uint32_t kernelHeight, uint32_t kernelWidth, Pixel_8 background, vImage_Flags flags);
/// Each pixel becomes the brightest one around it.
CF_EXPORT vImage_Error vImageMax_Planar8(const vImage_Buffer *src, const vImage_Buffer *dst, void *temp, vImagePixelCount x, vImagePixelCount y, vImagePixelCount kernelHeight, vImagePixelCount kernelWidth, vImage_Flags flags);
CF_EXPORT vImage_Error vImageTableLookUp_Planar8(const vImage_Buffer *src, const vImage_Buffer *dst, const Pixel_8 *table, vImage_Flags flags);
CF_EXPORT vImage_Error vImageCopyBuffer(const vImage_Buffer *src, const vImage_Buffer *dst, size_t pixelSize, vImage_Flags flags);
/// Weighs the pixels around each one. Edges are always extended.
CF_EXPORT vImage_Error vImageConvolve_Planar8(const vImage_Buffer *src, const vImage_Buffer *dst, void *_Nullable temp, vImagePixelCount x, vImagePixelCount y, const int16_t *kernel, uint32_t kernelHeight, uint32_t kernelWidth, int32_t divisor, Pixel_8 background, vImage_Flags flags);
/// Gives the area of one brightness around a pixel a new value. Pixels touch at their sides (4) or also at their corners (8).
CF_EXPORT vImage_Error vImageFloodFill_Planar8(const vImage_Buffer *srcDst, void *_Nullable temp, vImagePixelCount seedX, vImagePixelCount seedY, Pixel_8 newValue, int connectivity, vImage_Flags flags);
CF_EXPORT vImage_Error vImagePremultiplyData_Planar8(const vImage_Buffer *src, const vImage_Buffer *alpha, const vImage_Buffer *dst, vImage_Flags flags);
CF_EXPORT vImage_Error vImageConvert_PlanarToChunky8(const vImage_Buffer *_Nullable *_Nonnull planes, void *_Nullable *_Nonnull channels, unsigned int count, size_t strideBytes, vImagePixelCount width, vImagePixelCount height, size_t rowBytes, vImage_Flags flags);
/// How often each of the 256 values occurs, for each channel.
CF_EXPORT vImage_Error vImageHistogramCalculation_ARGB8888(const vImage_Buffer *src, vImagePixelCount *_Nullable *_Nonnull histogram, vImage_Flags flags);
CF_EXPORT vImage_Error vImageConvert_BGRA8888toRGB565(const vImage_Buffer *src, const vImage_Buffer *dst, vImage_Flags flags);
CF_EXPORT vImage_Error vImageConvert_RGB565toBGRA8888(Pixel_8 alpha, const vImage_Buffer *src, const vImage_Buffer *dst, vImage_Flags flags);

// vDSP: Fourier transforms. Swift's Accelerate module has the simple vector functions and the names for lengths and strides.
#ifndef __swift__
typedef unsigned long vDSP_Length;
typedef long vDSP_Stride;
#endif
typedef struct DSPComplex { float real, imag; } DSPComplex;
typedef struct DSPSplitComplex { float *_Nonnull realp, *_Nonnull imagp; } DSPSplitComplex;
typedef struct OpaqueFFTSetup *FFTSetup;
typedef int FFTDirection, FFTRadix;
enum { kFFTDirection_Forward = 1, kFFTDirection_Inverse = -1, kFFTRadix2 = 0, kFFTRadix3 = 1, kFFTRadix5 = 2 };
enum { FFT_FORWARD = 1, FFT_INVERSE = -1, FFT_RADIX2 = 0 };
enum { vDSP_HANN_DENORM = 0, vDSP_HALF_WINDOW = 1, vDSP_HANN_NORM = 2 };
CF_EXPORT FFTSetup _Nullable vDSP_create_fftsetup(unsigned long log2n, FFTRadix radix);
CF_EXPORT void vDSP_destroy_fftsetup(FFTSetup _Nullable setup);
/// A real signal of 2^log2n values, even ones in realp and odd ones in imagp. Forward gives twice the transform; the last frequency sits in imagp[0].
CF_EXPORT void vDSP_fft_zrip(FFTSetup setup, const DSPSplitComplex *c, long stride, unsigned long log2n, FFTDirection direction);
/// The interleaved input's stride counts floats, so it is 2 for packed values.
CF_EXPORT void vDSP_ctoz(const DSPComplex *c, long ic, const DSPSplitComplex *z, long iz, unsigned long n);
CF_EXPORT void vDSP_ztoc(const DSPSplitComplex *z, long iz, DSPComplex *c, long ic, unsigned long n);
CF_EXPORT void vDSP_zvabs(const DSPSplitComplex *a, long ia, float *c, long ic, unsigned long n);
CF_EXPORT void vDSP_zvmags(const DSPSplitComplex *a, long ia, float *c, long ic, unsigned long n);
CF_EXPORT void vDSP_hann_window(float *c, unsigned long n, int flags);
#ifndef __swift__
// A single number comes as a pointer. vsub and vdiv take what is subtracted, or divided by, first.
CF_EXPORT void vDSP_vadd(const float *a, vDSP_Stride ia, const float *b, vDSP_Stride ib, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vsub(const float *b, vDSP_Stride ib, const float *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vmul(const float *a, vDSP_Stride ia, const float *b, vDSP_Stride ib, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vdiv(const float *b, vDSP_Stride ib, const float *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vsmul(const float *a, vDSP_Stride ia, const float *b, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vsadd(const float *a, vDSP_Stride ia, const float *b, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vsdiv(const float *a, vDSP_Stride ia, const float *b, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vsma(const float *a, vDSP_Stride ia, const float *b, const float *c, vDSP_Stride ic, float *d, vDSP_Stride id, vDSP_Length n);
CF_EXPORT void vDSP_vma(const float *a, vDSP_Stride ia, const float *b, vDSP_Stride ib, const float *c, vDSP_Stride ic, float *d, vDSP_Stride id, vDSP_Length n);
CF_EXPORT void vDSP_sve(const float *a, vDSP_Stride ia, float *c, vDSP_Length n);
CF_EXPORT void vDSP_svesq(const float *a, vDSP_Stride ia, float *c, vDSP_Length n);
CF_EXPORT void vDSP_svemg(const float *a, vDSP_Stride ia, float *c, vDSP_Length n);
CF_EXPORT void vDSP_meanv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n);
CF_EXPORT void vDSP_measqv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n);
CF_EXPORT void vDSP_rmsqv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n);
CF_EXPORT void vDSP_maxv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n);
CF_EXPORT void vDSP_minv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n);
CF_EXPORT void vDSP_maxmgv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n);
CF_EXPORT void vDSP_minmgv(const float *a, vDSP_Stride ia, float *c, vDSP_Length n);
CF_EXPORT void vDSP_dotpr(const float *a, vDSP_Stride ia, const float *b, vDSP_Stride ib, float *c, vDSP_Length n);
CF_EXPORT void vDSP_vclr(float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vfill(const float *a, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vclip(const float *a, vDSP_Stride ia, const float *b, const float *c, float *d, vDSP_Stride id, vDSP_Length n);
CF_EXPORT void vDSP_vabs(const float *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vneg(const float *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vsq(const float *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vramp(const float *a, const float *b, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vdbcon(const float *a, vDSP_Stride ia, const float *b, float *c, vDSP_Stride ic, vDSP_Length n, unsigned int f);
CF_EXPORT void vDSP_vflt16(const short *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vfltu8(const unsigned char *a, vDSP_Stride ia, float *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vfix16(const float *a, vDSP_Stride ia, short *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vfixu8(const float *a, vDSP_Stride ia, unsigned char *c, vDSP_Stride ic, vDSP_Length n);
CF_EXPORT void vDSP_vswap(float *a, vDSP_Stride ia, float *b, vDSP_Stride ib, vDSP_Length n);
CF_EXPORT void vDSP_mmul(const float *a, vDSP_Stride ia, const float *b, vDSP_Stride ib, float *c, vDSP_Stride ic, vDSP_Length m, vDSP_Length n, vDSP_Length p);
#endif
