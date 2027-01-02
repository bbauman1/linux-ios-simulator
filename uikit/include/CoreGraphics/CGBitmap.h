// Colour spaces, bitmaps, image pixels, data providers and gradients. Clean room, from public documentation.
// Imported by CoreGraphics.h. Everything is sRGB or grey: other colour spaces keep their name but not their colours.
#pragma once
#import <CoreGraphics/CoreGraphics.h>
NS_ASSUME_NONNULL_BEGIN
#pragma clang arc_cf_code_audited begin  // Swift gets the objects themselves, not Unmanaged ones

typedef struct SIM_BRIDGED CGColorSpace *CGColorSpaceRef;
typedef struct SIM_BRIDGED CGDataProvider *CGDataProviderRef;

typedef NS_ENUM(int32_t, CGColorSpaceModel) {
  kCGColorSpaceModelUnknown = -1, kCGColorSpaceModelMonochrome, kCGColorSpaceModelRGB, kCGColorSpaceModelCMYK, kCGColorSpaceModelLab,
  kCGColorSpaceModelDeviceN, kCGColorSpaceModelIndexed, kCGColorSpaceModelPattern, kCGColorSpaceModelXYZ,
};
typedef NS_ENUM(int32_t, CGColorRenderingIntent) {
  kCGRenderingIntentDefault, kCGRenderingIntentAbsoluteColorimetric, kCGRenderingIntentRelativeColorimetric,
  kCGRenderingIntentPerceptual, kCGRenderingIntentSaturation,
};
typedef NS_ENUM(uint32_t, CGImageAlphaInfo) {
  kCGImageAlphaNone, kCGImageAlphaPremultipliedLast, kCGImageAlphaPremultipliedFirst, kCGImageAlphaLast, kCGImageAlphaFirst,
  kCGImageAlphaNoneSkipLast, kCGImageAlphaNoneSkipFirst, kCGImageAlphaOnly __attribute__((swift_name("alphaOnly"))),
};
typedef NS_OPTIONS(uint32_t, CGBitmapInfo) {
  kCGBitmapAlphaInfoMask = 0x1F, kCGBitmapFloatInfoMask = 0xF00, kCGBitmapFloatComponents = 1 << 8,
  kCGBitmapByteOrderMask = 0x7000, kCGBitmapByteOrderDefault __attribute__((swift_name("byteOrderDefault"))) = 0, /* Swift hides a zero without a name of its own */ kCGBitmapByteOrder16Little = 1 << 12,
  kCGBitmapByteOrder32Little = 2 << 12, kCGBitmapByteOrder16Big = 3 << 12, kCGBitmapByteOrder32Big = 4 << 12,
};
#define kCGBitmapByteOrder16Host kCGBitmapByteOrder16Little
#define kCGBitmapByteOrder32Host kCGBitmapByteOrder32Little
typedef NS_ENUM(int32_t, CGInterpolationQuality) {
  kCGInterpolationDefault = 0, kCGInterpolationNone = 1, kCGInterpolationLow = 2, kCGInterpolationMedium = 4, kCGInterpolationHigh = 3,
};
typedef NS_OPTIONS(uint32_t, CGGradientDrawingOptions) { kCGGradientDrawsBeforeStartLocation = 1, kCGGradientDrawsAfterEndLocation = 2 };

CG_EXTERN NSString *const kCGColorSpaceSRGB;
CG_EXTERN NSString *const kCGColorSpaceExtendedSRGB;
CG_EXTERN NSString *const kCGColorSpaceDisplayP3;
CG_EXTERN NSString *const kCGColorSpaceExtendedLinearSRGB;
/// The same space: nothing here is brighter than white.
CG_EXTERN CGColorSpaceRef _Nullable CGColorSpaceCreateExtended(CGColorSpaceRef _Nullable s);
CG_EXTERN bool CGColorSpaceUsesITUR_2100TF(CGColorSpaceRef _Nullable s);
CG_EXTERN NSString *const kCGColorSpaceGenericGrayGamma2_2;
/// For the Swift half: a space of `count` numbers with a conversion of its own, from numbers with alpha last to four of sRGB. `more` is kept for it.
/// The space that a color was made in and its numbers there. NULL for plain RGB, whose numbers CGColorGetComponents has.
CG_EXTERN CGColorSpaceRef _Nullable SIMColorGetSpace(CGColorRef _Nullable c);
CG_EXTERN const CGFloat *_Nullable SIMColorGetOwnComponents(CGColorRef _Nullable c);
CG_EXTERN CGColorSpaceRef SIMColorSpaceCreate(CGColorSpaceModel model, size_t count, NSString *_Nullable name, id _Nullable more, void (^toSRGB)(const CGFloat *numbers, CGFloat *srgb));
CG_EXTERN id _Nullable SIMColorSpaceGetMore(CGColorSpaceRef _Nullable s);
CG_EXTERN CGColorSpaceRef CGColorSpaceCreateDeviceRGB(void);
CG_EXTERN CGColorSpaceRef CGColorSpaceCreateDeviceGray(void);
/// NULL for a name it doesn't know.
CG_EXTERN CGColorSpaceRef _Nullable CGColorSpaceCreateWithName(NSString *_Nullable name);
#ifndef __swift__  // CGColorSpace(iccData:) there
/// From a profile, as NSData or a data provider. NULL if it isn't one.
CG_EXTERN CGColorSpaceRef _Nullable CGColorSpaceCreateWithICCData(const void *_Nullable data);
CG_EXTERN CGColorSpaceRef _Nullable CGColorSpaceCreateWithICCProfile(const void *_Nullable data);
#endif
/// NULL for the device spaces
CG_EXTERN NSString *_Nullable CGColorSpaceGetName(CGColorSpaceRef _Nullable s);
CG_EXTERN CGColorSpaceRef _Nullable CGColorSpaceRetain(CGColorSpaceRef _Nullable s);
CG_EXTERN void CGColorSpaceRelease(CGColorSpaceRef _Nullable s);
CG_EXTERN size_t CGColorSpaceGetNumberOfComponents(CGColorSpaceRef _Nullable s);
CG_EXTERN CGColorSpaceModel CGColorSpaceGetModel(CGColorSpaceRef _Nullable s);
/// Whether pictures can be drawn in it.
CG_EXTERN bool CGColorSpaceSupportsOutput(CGColorSpaceRef _Nullable s);
/// Components in the space's order, alpha last.
CG_EXTERN CGColorRef _Nullable CGColorCreate(CGColorSpaceRef _Nullable s, const CGFloat *_Nullable components);
CG_EXTERN CGColorSpaceRef _Nullable CGColorGetColorSpace(CGColorRef _Nullable c);
CG_EXTERN bool CGColorSpaceIsWideGamutRGB(CGColorSpaceRef _Nullable s);
/// Every colour is held as sRGB, so this changes one only for a grey colour space.
CG_EXTERN CGColorRef _Nullable CGColorCreateCopyByMatchingToColorSpace(CGColorSpaceRef _Nullable s, CGColorRenderingIntent intent, CGColorRef _Nullable c, NSDictionary *_Nullable options);
/// What CFGetTypeID gives for these objects.
CG_EXTERN unsigned long CGColorGetTypeID(void);
CG_EXTERN unsigned long CGColorSpaceGetTypeID(void);
CG_EXTERN unsigned long CGPathGetTypeID(void);
CG_EXTERN unsigned long CGImageGetTypeID(void);
CG_EXTERN unsigned long CGContextGetTypeID(void);

typedef NS_ENUM(int32_t, CGPathElementType) {
  kCGPathElementMoveToPoint, kCGPathElementAddLineToPoint, kCGPathElementAddQuadCurveToPoint, kCGPathElementAddCurveToPoint, kCGPathElementCloseSubpath,
};
/// `points` holds 1, 1, 2, 3 or 0 points, and is only valid during the call.
typedef struct CGPathElement { CGPathElementType type; CGPoint *points; } CGPathElement;
typedef void (*CGPathApplierFunction)(void *_Nullable info, const CGPathElement *element);
typedef void (^CGPathApplyBlock)(const CGPathElement *element);
CG_EXTERN void CGPathApply(CGPathRef _Nullable p, void *_Nullable info, CGPathApplierFunction _Nullable function);
CG_EXTERN void CGPathApplyWithBlock(CGPathRef _Nullable p, CGPathApplyBlock block);
CG_EXTERN CGColorRef CGColorCreateGenericRGB(CGFloat r, CGFloat g, CGFloat b, CGFloat a);
CG_EXTERN CGColorRef _Nullable CGColorCreateCopyWithAlpha(CGColorRef _Nullable c, CGFloat alpha);

typedef void (*CGDataProviderReleaseDataCallback)(void *_Nullable info, const void *data, size_t size);
CG_EXTERN CGDataProviderRef _Nullable CGDataProviderCreateWithData(void *_Nullable info, const void *_Nullable data, size_t size, CGDataProviderReleaseDataCallback _Nullable release);
/// Swift and Objective-C both reach CFData as NSData here.
CG_EXTERN CGDataProviderRef _Nullable CGDataProviderCreateWithNSData(NSData *_Nullable data);
CG_EXTERN NSData *_Nullable CGDataProviderCopyNSData(CGDataProviderRef _Nullable p) NS_RETURNS_RETAINED;
CG_EXTERN CGDataProviderRef _Nullable CGDataProviderRetain(CGDataProviderRef _Nullable p);
CG_EXTERN void CGDataProviderRelease(CGDataProviderRef _Nullable p);

/// 8 bits per component: RGB with or without alpha in either byte order, grey, and alpha only. Others give NULL.
/// Images are kept as premultiplied RGBA, and the getters below describe that and not the format they were made from.
CG_EXTERN CGImageRef _Nullable CGImageCreate(size_t width, size_t height, size_t bitsPerComponent, size_t bitsPerPixel, size_t bytesPerRow,
    CGColorSpaceRef _Nullable space, CGBitmapInfo info, CGDataProviderRef _Nullable provider, const CGFloat *_Nullable decode,
    bool shouldInterpolate, CGColorRenderingIntent intent);
CG_EXTERN CGImageRef _Nullable CGImageCreateCopy(CGImageRef _Nullable i);
/// The same picture. All spaces with as many components are treated alike.
CG_EXTERN CGImageRef _Nullable CGImageCreateCopyWithColorSpace(CGImageRef _Nullable i, CGColorSpaceRef _Nullable space);
/// From a file in that format. `decode`, `shouldInterpolate` and `intent` have no effect.
CG_EXTERN CGImageRef _Nullable CGImageCreateWithJPEGDataProvider(CGDataProviderRef _Nullable source, const CGFloat *_Nullable decode, bool shouldInterpolate, CGColorRenderingIntent intent);
CG_EXTERN CGImageRef _Nullable CGImageCreateWithPNGDataProvider(CGDataProviderRef _Nullable source, const CGFloat *_Nullable decode, bool shouldInterpolate, CGColorRenderingIntent intent);
/// 1 or 8 bits for each pixel: 0 is where it paints, unless `decode` is {1, 0}. Drawing it fills that part with the fill color.
CG_EXTERN CGImageRef _Nullable CGImageMaskCreate(size_t width, size_t height, size_t bitsPerComponent, size_t bitsPerPixel, size_t bytesPerRow,
    CGDataProviderRef _Nullable provider, const CGFloat *_Nullable decode, bool shouldInterpolate);
CG_EXTERN bool CGImageIsMask(CGImageRef _Nullable i);
/// `mask` is an image mask, or a gray image whose white parts show.
CG_EXTERN CGImageRef _Nullable CGImageCreateWithMask(CGImageRef _Nullable i, CGImageRef _Nullable mask);
/// `rect` is in pixels from the top left.
CG_EXTERN CGImageRef _Nullable CGImageCreateWithImageInRect(CGImageRef _Nullable i, CGRect rect);
CG_EXTERN size_t CGImageGetBitsPerComponent(CGImageRef _Nullable i);
CG_EXTERN size_t CGImageGetBitsPerPixel(CGImageRef _Nullable i);
CG_EXTERN size_t CGImageGetBytesPerRow(CGImageRef _Nullable i);
CG_EXTERN CGImageAlphaInfo CGImageGetAlphaInfo(CGImageRef _Nullable i);
CG_EXTERN CGBitmapInfo CGImageGetBitmapInfo(CGImageRef _Nullable i);
CG_EXTERN CGColorSpaceRef _Nullable CGImageGetColorSpace(CGImageRef _Nullable i);
/// Lives as long as the image.
CG_EXTERN CGDataProviderRef _Nullable CGImageGetDataProvider(CGImageRef _Nullable i);

/// Draws straight into `data`, or into memory of its own if that is NULL. 8 bits per component; premultiplied or no alpha.
/// The origin is at the bottom left, as in Core Graphics.
CG_EXTERN CGContextRef _Nullable CGBitmapContextCreate(void *_Nullable data, size_t width, size_t height, size_t bitsPerComponent,
    size_t bytesPerRow, CGColorSpaceRef _Nullable space, uint32_t bitmapInfo);
typedef void (*CGBitmapContextReleaseDataCallback)(void *_Nullable info, void *_Nullable data);
CG_EXTERN CGContextRef _Nullable CGBitmapContextCreateWithData(void *_Nullable data, size_t width, size_t height, size_t bitsPerComponent,
    size_t bytesPerRow, CGColorSpaceRef _Nullable space, uint32_t bitmapInfo, CGBitmapContextReleaseDataCallback _Nullable release, void *_Nullable info);
/// These return 0 or NULL for a context that isn't a bitmap.
CG_EXTERN void *_Nullable CGBitmapContextGetData(CGContextRef _Nullable c);
CG_EXTERN size_t CGBitmapContextGetWidth(CGContextRef _Nullable c);
CG_EXTERN size_t CGBitmapContextGetHeight(CGContextRef _Nullable c);
CG_EXTERN size_t CGBitmapContextGetBytesPerRow(CGContextRef _Nullable c);
CG_EXTERN size_t CGBitmapContextGetBitsPerPixel(CGContextRef _Nullable c);
CG_EXTERN size_t CGBitmapContextGetBitsPerComponent(CGContextRef _Nullable c);
CG_EXTERN CGColorSpaceRef _Nullable CGBitmapContextGetColorSpace(CGContextRef _Nullable c);
CG_EXTERN CGBitmapInfo CGBitmapContextGetBitmapInfo(CGContextRef _Nullable c);
CG_EXTERN CGImageAlphaInfo CGBitmapContextGetAlphaInfo(CGContextRef _Nullable c);
CG_EXTERN CGImageRef _Nullable CGBitmapContextCreateImage(CGContextRef _Nullable c);
CG_EXTERN CGContextRef _Nullable CGContextRetain(CGContextRef _Nullable c);
CG_EXTERN void CGContextRelease(CGContextRef _Nullable c);

CG_EXTERN void CGContextSetInterpolationQuality(CGContextRef c, CGInterpolationQuality q);
CG_EXTERN void CGContextSetShouldAntialias(CGContextRef c, bool yes);
CG_EXTERN void CGContextSetAllowsAntialiasing(CGContextRef c, bool yes);
/// Text is always drawn with grey antialiasing, as on iOS, and letters sit where the renderer puts them, so these change nothing.
CG_EXTERN void CGContextSetShouldSmoothFonts(CGContextRef c, bool yes);
CG_EXTERN void CGContextSetAllowsFontSmoothing(CGContextRef c, bool yes);
CG_EXTERN void CGContextSetAllowsFontSubpixelPositioning(CGContextRef c, bool yes);
CG_EXTERN void CGContextSetShouldSubpixelPositionFonts(CGContextRef c, bool yes);
CG_EXTERN void CGContextSetAllowsFontSubpixelQuantization(CGContextRef c, bool yes);
CG_EXTERN void CGContextSetShouldSubpixelQuantizeFonts(CGContextRef c, bool yes);
CG_EXTERN CGRect CGContextGetClipBoundingBox(CGContextRef c);
CG_EXTERN void CGContextStrokeLineSegments(CGContextRef c, const CGPoint *points, size_t count);
CG_EXTERN void CGContextBeginTransparencyLayer(CGContextRef c, NSDictionary *_Nullable info);
CG_EXTERN void CGContextEndTransparencyLayer(CGContextRef c);
CG_EXTERN CGPathRef _Nullable CGPathCreateCopyByStrokingPath(CGPathRef p, const CGAffineTransform *_Nullable m, CGFloat width, CGLineCap cap, CGLineJoin join, CGFloat miterLimit);
CG_EXTERN CGPathRef _Nullable CGPathCreateCopyByTransformingPath(CGPathRef p, const CGAffineTransform *_Nullable m);
CG_EXTERN CGPathRef _Nullable CGPathCreateCopyByDashingPath(CGPathRef p, const CGAffineTransform *_Nullable m, CGFloat phase, const CGFloat *lengths, size_t count);
/// The rule says what is inside both paths. The results fill the same by either rule.
CG_EXTERN CGPathRef _Nullable CGPathCreateCopyByUnioningPath(CGPathRef p, CGPathRef _Nullable mask, bool evenOddFillRule);
CG_EXTERN CGPathRef _Nullable CGPathCreateCopyByIntersectingPath(CGPathRef p, CGPathRef _Nullable mask, bool evenOddFillRule);
CG_EXTERN CGPathRef _Nullable CGPathCreateCopyBySubtractingPath(CGPathRef p, CGPathRef _Nullable mask, bool evenOddFillRule);
CG_EXTERN CGPathRef _Nullable CGPathCreateCopyBySymmetricDifferenceOfPath(CGPathRef p, CGPathRef _Nullable mask, bool evenOddFillRule);

/// `colors` holds CGColorRefs. `locations` may be NULL for even spacing.
CG_EXTERN CGGradientRef _Nullable CGGradientCreateWithColors(CGColorSpaceRef _Nullable s, NSArray *colors, const CGFloat *_Nullable locations);
CG_EXTERN CGGradientRef _Nullable CGGradientCreateWithColorComponents(CGColorSpaceRef s, const CGFloat *components, const CGFloat *_Nullable locations, size_t count);
CG_EXTERN CGGradientRef _Nullable CGGradientRetain(CGGradientRef _Nullable g);
CG_EXTERN void CGGradientRelease(CGGradientRef _Nullable g);
CG_EXTERN void CGContextDrawLinearGradient(CGContextRef c, CGGradientRef _Nullable g, CGPoint start, CGPoint end, CGGradientDrawingOptions options);
CG_EXTERN void CGContextDrawRadialGradient(CGContextRef c, CGGradientRef _Nullable g, CGPoint c0, CGFloat r0, CGPoint c1, CGFloat r1, CGGradientDrawingOptions options);
CG_EXTERN void CGContextDrawConicGradient(CGContextRef c, CGGradientRef _Nullable g, CGPoint center, CGFloat angle);

#pragma mark Patterns and layers

typedef struct SIM_BRIDGED CGPattern *CGPatternRef;
typedef NS_ENUM(int32_t, CGPatternTiling) { kCGPatternTilingNoDistortion, kCGPatternTilingConstantSpacingMinimalDistortion, kCGPatternTilingConstantSpacing };
typedef void (*CGPatternDrawPatternCallback)(void *_Nullable info, CGContextRef c);
typedef void (*CGPatternReleaseInfoCallback)(void *_Nullable info);
struct CGPatternCallbacks { unsigned int version; CGPatternDrawPatternCallback _Nullable drawPattern; CGPatternReleaseInfoCallback _Nullable releaseInfo; };
typedef struct CGPatternCallbacks CGPatternCallbacks;
CG_EXTERN unsigned long CGPatternGetTypeID(void);
/// The spacing is always exact, whatever the tiling asks for.
/// NULL: colors made of a pattern can't be created here.
CG_EXTERN CGPatternRef _Nullable CGColorGetPattern(CGColorRef _Nullable c);
CG_EXTERN CGPatternRef _Nullable CGPatternCreate(void *_Nullable info, CGRect bounds, CGAffineTransform matrix, CGFloat xStep, CGFloat yStep, CGPatternTiling tiling, bool isColored,
                                                 const CGPatternCallbacks *callbacks);
CG_EXTERN CGPatternRef _Nullable CGPatternRetain(CGPatternRef _Nullable p);
CG_EXTERN void CGPatternRelease(CGPatternRef _Nullable p);
CG_EXTERN CGColorSpaceRef _Nullable CGColorSpaceCreatePattern(CGColorSpaceRef _Nullable base);
CG_EXTERN CGColorSpaceRef _Nullable CGColorSpaceGetBaseColorSpace(CGColorSpaceRef _Nullable s);
CG_EXTERN void CGContextSetFillColorSpace(CGContextRef c, CGColorSpaceRef _Nullable s);
CG_EXTERN void CGContextSetStrokeColorSpace(CGContextRef c, CGColorSpaceRef _Nullable s);
CG_EXTERN void CGContextSetFillColor(CGContextRef c, const CGFloat *_Nullable components);
CG_EXTERN void CGContextSetStrokeColor(CGContextRef c, const CGFloat *_Nullable components);
CG_EXTERN void CGContextSetFillPattern(CGContextRef c, CGPatternRef p, const CGFloat *components);
CG_EXTERN void CGContextSetStrokePattern(CGContextRef c, CGPatternRef p, const CGFloat *components);
CG_EXTERN void CGContextSetPatternPhase(CGContextRef c, CGSize phase);

typedef struct SIM_BRIDGED CGLayer *CGLayerRef;
CG_EXTERN unsigned long CGLayerGetTypeID(void);
CG_EXTERN CGLayerRef _Nullable CGLayerCreateWithContext(CGContextRef c, CGSize size, NSDictionary *_Nullable auxiliaryInfo);
CG_EXTERN CGLayerRef _Nullable CGLayerRetain(CGLayerRef _Nullable l);
CG_EXTERN void CGLayerRelease(CGLayerRef _Nullable l);
CG_EXTERN CGSize CGLayerGetSize(CGLayerRef l);
CG_EXTERN CGContextRef _Nullable CGLayerGetContext(CGLayerRef l);
CG_EXTERN void CGContextDrawLayerInRect(CGContextRef c, CGRect r, CGLayerRef l);
CG_EXTERN void CGContextDrawLayerAtPoint(CGContextRef c, CGPoint p, CGLayerRef l);
#pragma clang arc_cf_code_audited end
NS_ASSUME_NONNULL_END
