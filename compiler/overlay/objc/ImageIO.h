// ImageIO's functions for C and Objective-C. Swift has them from its own module, whose ImageIO.swift gives them these names.
#ifndef __swift__
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
_Pragma("clang assume_nonnull begin")
_Pragma("clang arc_cf_code_audited begin")
typedef struct SIM_BRIDGED CGImageSource *CGImageSourceRef;
typedef struct SIM_BRIDGED CGImageDestination *CGImageDestinationRef;
typedef CF_ENUM(int32_t, CGImageSourceStatus) {
  kCGImageStatusUnexpectedEOF = -5, kCGImageStatusInvalidData = -4, kCGImageStatusUnknownType = -3, kCGImageStatusReadingHeader = -2, kCGImageStatusIncomplete = -1, kCGImageStatusComplete = 0,
};
typedef CF_ENUM(uint32_t, CGImagePropertyOrientation) {
  kCGImagePropertyOrientationUp = 1, kCGImagePropertyOrientationUpMirrored, kCGImagePropertyOrientationDown, kCGImagePropertyOrientationDownMirrored,
  kCGImagePropertyOrientationLeftMirrored, kCGImagePropertyOrientationRight, kCGImagePropertyOrientationRightMirrored, kCGImagePropertyOrientationLeft,
};
#ifdef __cplusplus
extern "C" {
#endif
CGImageSourceRef _Nullable CGImageSourceCreateWithData(CFDataRef data, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
CGImageSourceRef _Nullable CGImageSourceCreateWithURL(CFURLRef url, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
CGImageSourceRef CGImageSourceCreateIncremental(CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
void CGImageSourceUpdateData(CGImageSourceRef source, CFDataRef data, bool final);
CFStringRef _Nullable CGImageSourceGetType(CGImageSourceRef source);
size_t CGImageSourceGetCount(CGImageSourceRef source);
CGImageSourceStatus CGImageSourceGetStatus(CGImageSourceRef source);
CGImageSourceStatus CGImageSourceGetStatusAtIndex(CGImageSourceRef source, size_t index);
CFDictionaryRef _Nullable CGImageSourceCopyProperties(CGImageSourceRef source, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
CFDictionaryRef _Nullable CGImageSourceCopyPropertiesAtIndex(CGImageSourceRef source, size_t index, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
CGImageRef _Nullable CGImageSourceCreateImageAtIndex(CGImageSourceRef source, size_t index, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
CGImageRef _Nullable CGImageSourceCreateThumbnailAtIndex(CGImageSourceRef source, size_t index, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
void CGImageSourceRemoveCacheAtIndex(CGImageSourceRef source, size_t index);
CGImageDestinationRef _Nullable CGImageDestinationCreateWithData(CFMutableDataRef data, CFStringRef type, size_t count, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
CGImageDestinationRef _Nullable CGImageDestinationCreateWithURL(CFURLRef url, CFStringRef type, size_t count, CFDictionaryRef _Nullable options) CF_RETURNS_RETAINED;
void CGImageDestinationSetProperties(CGImageDestinationRef destination, CFDictionaryRef _Nullable properties);
void CGImageDestinationAddImage(CGImageDestinationRef destination, CGImageRef image, CFDictionaryRef _Nullable properties);
bool CGImageDestinationFinalize(CGImageDestinationRef destination);
#ifdef __cplusplus
}
#endif
_Pragma("clang arc_cf_code_audited end")
_Pragma("clang assume_nonnull end")
#endif
