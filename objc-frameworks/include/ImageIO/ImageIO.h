// Clean-room ImageIO, written from public documentation.
//
// Reads PNG (also animated), JPEG, WebP, GIF, HEIC, AVIF, TIFF, BMP and Windows icons. Writes PNG (also animated), JPEG, GIF, TIFF and,
// if libheif and its encoder are installed, HEIC and AVIF.
#pragma once
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>

#define IMAGEIO_EXTERN CG_EXTERN

NS_ASSUME_NONNULL_BEGIN
#pragma clang arc_cf_code_audited begin

typedef struct SIM_BRIDGED CGImageSource *CGImageSourceRef;
typedef struct SIM_BRIDGED CGImageDestination *CGImageDestinationRef;

typedef CF_ENUM(int32_t, CGImageSourceStatus) {
  kCGImageStatusUnexpectedEOF = -5, kCGImageStatusInvalidData = -4, kCGImageStatusUnknownType = -3,
  kCGImageStatusReadingHeader = -2, kCGImageStatusIncomplete = -1, kCGImageStatusComplete = 0,
};
typedef CF_ENUM(uint32_t, CGImagePropertyOrientation) {
  kCGImagePropertyOrientationUp = 1, kCGImagePropertyOrientationUpMirrored, kCGImagePropertyOrientationDown, kCGImagePropertyOrientationDownMirrored,
  kCGImagePropertyOrientationLeftMirrored, kCGImagePropertyOrientationRight, kCGImagePropertyOrientationRightMirrored, kCGImagePropertyOrientationLeft,
};

#pragma mark Reading
IMAGEIO_EXTERN const CFStringRef kCGImageSourceTypeIdentifierHint, kCGImageSourceShouldCache, kCGImageSourceShouldCacheImmediately,
    kCGImageSourceShouldAllowFloat, kCGImageSourceCreateThumbnailFromImageIfAbsent, kCGImageSourceCreateThumbnailFromImageAlways,
    kCGImageSourceThumbnailMaxPixelSize, kCGImageSourceCreateThumbnailWithTransform, kCGImageSourceSubsampleFactor;

/// Data that isn't an image gives a source with no images, as on iOS.
IMAGEIO_EXTERN CGImageSourceRef _Nullable CGImageSourceCreateWithData(CFDataRef data, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
IMAGEIO_EXTERN CGImageSourceRef _Nullable CGImageSourceCreateWithURL(CFURLRef url, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
IMAGEIO_EXTERN CGImageSourceRef _Nullable CGImageSourceCreateWithDataProvider(CGDataProviderRef provider, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
/// For a file that is still loading. Give UpdateData everything so far each time, not only the new part.
IMAGEIO_EXTERN CGImageSourceRef CGImageSourceCreateIncremental(CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
IMAGEIO_EXTERN void CGImageSourceUpdateData(CGImageSourceRef s, CFDataRef data, bool final);
IMAGEIO_EXTERN void CGImageSourceUpdateDataProvider(CGImageSourceRef s, CGDataProviderRef provider, bool final);

IMAGEIO_EXTERN CFStringRef _Nullable CGImageSourceGetType(CGImageSourceRef s);
IMAGEIO_EXTERN size_t CGImageSourceGetCount(CGImageSourceRef s);
IMAGEIO_EXTERN size_t CGImageSourceGetPrimaryImageIndex(CGImageSourceRef s);
IMAGEIO_EXTERN CGImageSourceStatus CGImageSourceGetStatus(CGImageSourceRef s);
IMAGEIO_EXTERN CGImageSourceStatus CGImageSourceGetStatusAtIndex(CGImageSourceRef s, size_t index);
IMAGEIO_EXTERN CFDictionaryRef _Nullable CGImageSourceCopyProperties(CGImageSourceRef s, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
IMAGEIO_EXTERN CFDictionaryRef _Nullable CGImageSourceCopyPropertiesAtIndex(CGImageSourceRef s, size_t index, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
IMAGEIO_EXTERN CGImageRef _Nullable CGImageSourceCreateImageAtIndex(CGImageSourceRef s, size_t index, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
/// NULL unless the options ask for a thumbnail made from the image: those stored inside files aren't read.
IMAGEIO_EXTERN CGImageRef _Nullable CGImageSourceCreateThumbnailAtIndex(CGImageSourceRef s, size_t index, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
IMAGEIO_EXTERN void CGImageSourceRemoveCacheAtIndex(CGImageSourceRef s, size_t index);
IMAGEIO_EXTERN CFArrayRef CGImageSourceCopyTypeIdentifiers(void) CF_RETURNS_RETAINED;
IMAGEIO_EXTERN CFTypeID CGImageSourceGetTypeID(void);

#pragma mark Writing
IMAGEIO_EXTERN const CFStringRef kCGImageDestinationLossyCompressionQuality, kCGImageDestinationBackgroundColor,
    kCGImageDestinationImageMaxPixelSize, kCGImageDestinationEmbedThumbnail;
// Images are always standard range, so these change nothing.
IMAGEIO_EXTERN const CFStringRef kCGImageDestinationEncodeRequest, kCGImageDestinationEncodeToSDR, kCGImageDestinationEncodeToISOHDR, kCGImageDestinationEncodeToISOGainmap,
    kCGImageSourceDecodeRequest, kCGImageSourceDecodeToSDR, kCGImageSourceDecodeToHDR;

IMAGEIO_EXTERN CGImageDestinationRef _Nullable CGImageDestinationCreateWithData(CFMutableDataRef data, CFStringRef type, size_t count, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
IMAGEIO_EXTERN CGImageDestinationRef _Nullable CGImageDestinationCreateWithURL(CFURLRef url, CFStringRef type, size_t count, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
IMAGEIO_EXTERN void CGImageDestinationSetProperties(CGImageDestinationRef d, CFDictionaryRef _Nullable properties);
IMAGEIO_EXTERN void CGImageDestinationAddImage(CGImageDestinationRef d, CGImageRef image, CFDictionaryRef _Nullable properties);
IMAGEIO_EXTERN void CGImageDestinationAddImageFromSource(CGImageDestinationRef d, CGImageSourceRef s, size_t index, CFDictionaryRef _Nullable properties);
/// Writes the file. False if fewer images were added than promised. Of several images for a PNG or JPEG, only the first is written.
IMAGEIO_EXTERN bool CGImageDestinationFinalize(CGImageDestinationRef d);
IMAGEIO_EXTERN CFArrayRef CGImageDestinationCopyTypeIdentifiers(void) CF_RETURNS_RETAINED;
IMAGEIO_EXTERN CFTypeID CGImageDestinationGetTypeID(void);

#pragma mark Properties
// A source gives PixelWidth, PixelHeight, Depth, ColorModel, HasAlpha, Orientation unless it is upright, and the delays and
// loop count of a GIF or WebP. The other names are here so that code using them compiles.
IMAGEIO_EXTERN const CFStringRef kCGImagePropertyFileSize, kCGImagePropertyPixelWidth, kCGImagePropertyPixelHeight, kCGImagePropertyDPIWidth,
    kCGImagePropertyDPIHeight, kCGImagePropertyDepth, kCGImagePropertyOrientation, kCGImagePropertyHasAlpha, kCGImagePropertyColorModel,
    kCGImagePropertyColorModelRGB, kCGImagePropertyColorModelGray, kCGImagePropertyProfileName;
IMAGEIO_EXTERN const CFStringRef kCGImagePropertyJFIFVersion, kCGImagePropertyJFIFXDensity, kCGImagePropertyJFIFYDensity, kCGImagePropertyJFIFDensityUnit, kCGImagePropertyJFIFIsProgressive;
IMAGEIO_EXTERN const CFStringRef kCGImagePropertyTIFFDictionary, kCGImagePropertyGIFDictionary, kCGImagePropertyJFIFDictionary, kCGImagePropertyExifDictionary,
    kCGImagePropertyPNGDictionary, kCGImagePropertyIPTCDictionary, kCGImagePropertyGPSDictionary, kCGImagePropertyMakerAppleDictionary,
    kCGImagePropertyHEICSDictionary, kCGImagePropertyWebPDictionary;
IMAGEIO_EXTERN const CFStringRef kCGImagePropertyGIFLoopCount, kCGImagePropertyGIFDelayTime, kCGImagePropertyGIFUnclampedDelayTime, kCGImagePropertyGIFHasGlobalColorMap;
IMAGEIO_EXTERN const CFStringRef kCGImagePropertyAPNGLoopCount, kCGImagePropertyAPNGDelayTime, kCGImagePropertyAPNGUnclampedDelayTime, kCGImagePropertyAPNGFrameInfoArray;
IMAGEIO_EXTERN const CFStringRef kCGImagePropertyHEICSLoopCount, kCGImagePropertyHEICSDelayTime, kCGImagePropertyHEICSUnclampedDelayTime;
IMAGEIO_EXTERN const CFStringRef kCGImagePropertyWebPLoopCount, kCGImagePropertyWebPDelayTime, kCGImagePropertyWebPUnclampedDelayTime;
IMAGEIO_EXTERN const CFStringRef kCGImagePropertyPNGInterlaceType, kCGImagePropertyTIFFOrientation, kCGImagePropertyTIFFTileWidth, kCGImagePropertyTIFFTileLength;

#pragma clang arc_cf_code_audited end
NS_ASSUME_NONNULL_END
