#pragma once
// Core Graphics functions that name Core Foundation types, which uikit/ doesn't have, and some that apps rarely call.
#include <CoreFoundation/CoreFoundation.h>
#include <CoreGraphics/CoreGraphics.h>
NS_ASSUME_NONNULL_BEGIN
CG_EXTERN CFStringRef _Nullable CGColorSpaceCopyName(CGColorSpaceRef _Nullable space) CF_RETURNS_RETAINED;
/// NULL: an image doesn't keep where it came from.
CG_EXTERN CFStringRef _Nullable CGImageGetUTType(CGImageRef _Nullable image);
CG_EXTERN CGColorRenderingIntent CGImageGetRenderingIntent(CGImageRef _Nullable image);
CG_EXTERN const CGFloat *_Nullable CGImageGetDecode(CGImageRef _Nullable image);
CG_EXTERN bool CGImageGetShouldInterpolate(CGImageRef _Nullable image);
typedef uint32_t CGImageByteOrderInfo, CGImagePixelFormatInfo;
enum { kCGImagePixelFormatMask = 0xF0000, kCGImagePixelFormatPacked = 0 };
enum { kCGImageByteOrderMask = 0x7000, kCGImageByteOrderDefault = 0, kCGImageByteOrder16Little = 1 << 12, kCGImageByteOrder16Big = 3 << 12 };
CG_EXTERN CGImageByteOrderInfo CGImageGetByteOrderInfo(CGImageRef _Nullable image);

CG_EXTERN CGDataProviderRef _Nullable CGDataProviderCreateWithFilename(const char *_Nullable path) CF_RETURNS_RETAINED;
CG_EXTERN CGDataProviderRef _Nullable CGDataProviderCreateWithURL(CFURLRef _Nullable url) CF_RETURNS_RETAINED;

/// A font file, to register with CTFontManagerRegisterGraphicsFont. Text is drawn with Core Text's fonts.
typedef struct SIM_BRIDGED CGFont *CGFontRef;
CG_EXTERN CGFontRef _Nullable CGFontCreateWithDataProvider(CGDataProviderRef _Nullable provider) CF_RETURNS_RETAINED;
CG_EXTERN CGFontRef _Nullable CGFontRetain(CGFontRef _Nullable font);
CG_EXTERN void CGFontRelease(CGFontRef _Nullable font);

// Files in PDF can't be read here: no document opens.
typedef struct SIM_BRIDGED CGPDFDocument *CGPDFDocumentRef;
typedef struct SIM_BRIDGED CGPDFPage *CGPDFPageRef;
typedef NS_ENUM(int32_t, CGPDFBox) { kCGPDFMediaBox, kCGPDFCropBox, kCGPDFBleedBox, kCGPDFTrimBox, kCGPDFArtBox };
CG_EXTERN CGPDFDocumentRef _Nullable CGPDFDocumentCreateWithProvider(CGDataProviderRef _Nullable provider) CF_RETURNS_RETAINED;
CG_EXTERN CGPDFDocumentRef _Nullable CGPDFDocumentCreateWithURL(CFURLRef _Nullable url) CF_RETURNS_RETAINED;
CG_EXTERN size_t CGPDFDocumentGetNumberOfPages(CGPDFDocumentRef _Nullable document);
CG_EXTERN CGPDFPageRef _Nullable CGPDFDocumentGetPage(CGPDFDocumentRef _Nullable document, size_t number);
CG_EXTERN void CGPDFDocumentRelease(CGPDFDocumentRef _Nullable document);
CG_EXTERN CGRect CGPDFPageGetBoxRect(CGPDFPageRef _Nullable page, CGPDFBox box);
CG_EXTERN CGAffineTransform CGPDFPageGetDrawingTransform(CGPDFPageRef _Nullable page, CGPDFBox box, CGRect rect, int rotate, bool preserveAspectRatio);
CG_EXTERN void CGContextDrawPDFPage(CGContextRef _Nullable context, CGPDFPageRef _Nullable page);
#define cg_nullable _Nullable

// Apple's names of color spaces are Core Foundation strings.
#define kCGColorSpaceSRGB ((__bridge CFStringRef)kCGColorSpaceSRGB)
#define kCGColorSpaceExtendedSRGB ((__bridge CFStringRef)kCGColorSpaceExtendedSRGB)
#define kCGColorSpaceDisplayP3 ((__bridge CFStringRef)kCGColorSpaceDisplayP3)
#define kCGColorSpaceExtendedLinearSRGB ((__bridge CFStringRef)kCGColorSpaceExtendedLinearSRGB)
#define kCGColorSpaceGenericGrayGamma2_2 ((__bridge CFStringRef)kCGColorSpaceGenericGrayGamma2_2)
#define kCGColorSpaceDeviceRGB ((__bridge CFStringRef)@"kCGColorSpaceDeviceRGB")
#define kCGColorSpaceDeviceGray ((__bridge CFStringRef)@"kCGColorSpaceDeviceGray")
#define CGColorSpaceCreateWithName(name) CGColorSpaceCreateWithName((__bridge NSString *)(CFStringRef)(name))
NS_ASSUME_NONNULL_END
