#pragma once
#import <UIKit/UIGeometry.h>
#import <UIKit/UIFont.h>
#import <UIKit/UITraitCollection.h>
NS_ASSUME_NONNULL_BEGIN
@class UIColor, UITraitCollection, UIImageAsset;
typedef NS_ENUM(NSInteger, UIImageRenderingMode) { UIImageRenderingModeAutomatic, UIImageRenderingModeAlwaysOriginal, UIImageRenderingModeAlwaysTemplate };
typedef NS_ENUM(NSInteger, UIImageResizingMode) { UIImageResizingModeTile, UIImageResizingModeStretch };
typedef NS_ENUM(NSInteger, UIImageOrientation) {
  UIImageOrientationUp, UIImageOrientationDown, UIImageOrientationLeft, UIImageOrientationRight,
  UIImageOrientationUpMirrored, UIImageOrientationDownMirrored, UIImageOrientationLeftMirrored, UIImageOrientationRightMirrored,
};
typedef NS_ENUM(NSInteger, UIImageSymbolWeight) {
  UIImageSymbolWeightUnspecified, UIImageSymbolWeightUltraLight, UIImageSymbolWeightThin, UIImageSymbolWeightLight, UIImageSymbolWeightRegular,
  UIImageSymbolWeightMedium, UIImageSymbolWeightSemibold, UIImageSymbolWeightBold, UIImageSymbolWeightHeavy, UIImageSymbolWeightBlack,
};
typedef NS_ENUM(NSInteger, UIImageSymbolScale) {
  UIImageSymbolScaleDefault = -1, UIImageSymbolScaleUnspecified = 0, UIImageSymbolScaleSmall, UIImageSymbolScaleMedium, UIImageSymbolScaleLarge,
};
@interface UIImageConfiguration : NSObject <NSCopying>
@end
@interface UIImageSymbolConfiguration : UIImageConfiguration
+ (instancetype)configurationWithPointSize:(CGFloat)size;
+ (instancetype)configurationWithPointSize:(CGFloat)size weight:(UIImageSymbolWeight)weight;
+ (instancetype)configurationWithPointSize:(CGFloat)size weight:(UIImageSymbolWeight)weight scale:(UIImageSymbolScale)scale;
+ (instancetype)configurationWithWeight:(UIImageSymbolWeight)weight;
+ (instancetype)configurationWithScale:(UIImageSymbolScale)scale;
+ (instancetype)configurationWithTextStyle:(UIFontTextStyle)style;
+ (instancetype)configurationWithTextStyle:(UIFontTextStyle)style scale:(UIImageSymbolScale)scale;
@property(class, nonatomic, readonly) UIImageSymbolConfiguration *unspecifiedConfiguration NS_SWIFT_NAME(unspecified);
+ (instancetype)configurationWithFont:(UIFont *)font;
+ (instancetype)configurationWithFont:(UIFont *)font scale:(UIImageSymbolScale)scale;
/// Colours for the layers of a symbol, front first. Most symbols here have one layer.
+ (instancetype)configurationWithHierarchicalColor:(UIColor *)color;
+ (instancetype)configurationWithPaletteColors:(NSArray<UIColor *> *)colors;
/// Drawn in the tint colour like any other symbol: the open artwork has no colours of its own.
+ (instancetype)configurationPreferringMulticolor NS_SWIFT_NAME(preferringMulticolor());
+ (instancetype)configurationPreferringMonochrome NS_SWIFT_NAME(preferringMonochrome());
/// Values set in `other` win.
- (instancetype)configurationByApplyingConfiguration:(nullable UIImageConfiguration *)other;
@end
@interface UIImage : NSObject <NSCopying>
/// From the app's asset catalog, else a file in the bundle.
+ (nullable UIImage *)imageNamed:(NSString *)name;
+ (nullable UIImage *)imageNamed:(NSString *)name inBundle:(nullable NSBundle *)bundle withConfiguration:(nullable UIImageConfiguration *)configuration;
+ (nullable UIImage *)imageNamed:(NSString *)name inBundle:(nullable NSBundle *)bundle variableValue:(double)value withConfiguration:(nullable UIImageConfiguration *)configuration;
+ (nullable UIImage *)imageNamed:(NSString *)name inBundle:(nullable NSBundle *)bundle compatibleWithTraitCollection:(nullable UITraitCollection *)traits;
/// Open artwork under SF Symbols names. A name without artwork gives a dashed box and a log line, not nil.
+ (nullable UIImage *)systemImageNamed:(NSString *)name;
+ (nullable UIImage *)systemImageNamed:(NSString *)name withConfiguration:(nullable UIImageConfiguration *)configuration;
+ (nullable UIImage *)systemImageNamed:(NSString *)name compatibleWithTraitCollection:(nullable UITraitCollection *)traits;
/// The value has no effect: every part of the symbol is drawn.
+ (nullable UIImage *)systemImageNamed:(NSString *)name variableValue:(double)value withConfiguration:(nullable UIImageConfiguration *)configuration;
- (nullable UIImage *)imageByApplyingSymbolConfiguration:(UIImageSymbolConfiguration *)configuration;
- (UIImage *)imageWithConfiguration:(UIImageConfiguration *)configuration;
@property(nonatomic, readonly, getter=isSymbolImage) BOOL symbolImage;
@property(nullable, copy, readonly) UIImageSymbolConfiguration *symbolConfiguration;
/// Pictures that the system has ready
@property(class, nonatomic, readonly) UIImage *addImage NS_SWIFT_NAME(add), *removeImage NS_SWIFT_NAME(remove), *actionsImage NS_SWIFT_NAME(actions),
    *checkmarkImage NS_SWIFT_NAME(checkmark), *strokedCheckmarkImage NS_SWIFT_NAME(strokedCheckmark);
/// NO: pictures are drawn in the standard range here.
@property(nonatomic, readonly) BOOL isHighDynamicRange;
@property(nullable, nonatomic, readonly) __kindof UIImageConfiguration *configuration;
/// Symbols only; 0 otherwise.
@property(nonatomic, readonly) CGFloat baselineOffsetFromBottom;
/// A picture that moves in an image view. A duration of 0 means 30 pictures a second.
+ (nullable UIImage *)animatedImageWithImages:(NSArray<UIImage *> *)images duration:(NSTimeInterval)duration;
/// Pictures with the names name0, name1 and so on.
+ (nullable UIImage *)animatedImageNamed:(NSString *)name duration:(NSTimeInterval)duration;
@property(nullable, nonatomic, readonly) NSArray<UIImage *> *images;
@property(nonatomic, readonly) NSTimeInterval duration;
+ (nullable UIImage *)imageWithContentsOfFile:(NSString *)path;
+ (nullable UIImage *)imageWithData:(NSData *)data;
+ (nullable UIImage *)imageWithData:(NSData *)data scale:(CGFloat)scale;
+ (UIImage *)imageWithCGImage:(CGImageRef)image;
/// CGImage has the pixels as they were stored; size, drawing and image files that are written follow imageOrientation.
+ (UIImage *)imageWithCGImage:(CGImageRef)image scale:(CGFloat)scale orientation:(UIImageOrientation)orientation;
- (nullable instancetype)initWithContentsOfFile:(NSString *)path;
- (nullable instancetype)initWithData:(NSData *)data;
- (nullable instancetype)initWithData:(NSData *)data scale:(CGFloat)scale;
- (instancetype)initWithCGImage:(CGImageRef)image;
- (instancetype)initWithCGImage:(CGImageRef)image scale:(CGFloat)scale orientation:(UIImageOrientation)orientation;
@property(nonatomic, readonly) UIImageOrientation imageOrientation;
@property(nonatomic, readonly) CGSize size;
@property(nonatomic, readonly) CGFloat scale;
@property(nullable, nonatomic, readonly) CGImageRef CGImage;
@property(nonatomic, readonly) UIImageRenderingMode renderingMode;
@property(nonatomic, readonly) UIEdgeInsets capInsets;
@property(nonatomic, readonly) UIImageResizingMode resizingMode;
- (UIImage *)imageWithRenderingMode:(UIImageRenderingMode)mode;
/// Repeats the part between the caps.
/// The old way to stretch the single column and row after the caps.
- (UIImage *)stretchableImageWithLeftCapWidth:(NSInteger)leftCapWidth topCapHeight:(NSInteger)topCapHeight;
@property(nonatomic, readonly) NSInteger leftCapWidth, topCapHeight;
- (UIImage *)resizableImageWithCapInsets:(UIEdgeInsets)insets;
- (UIImage *)resizableImageWithCapInsets:(UIEdgeInsets)insets resizingMode:(UIImageResizingMode)mode;
/// Pictures for light and dark mode under one name. Image views follow the mode.
@property(nullable, nonatomic, readonly) UIImageAsset *imageAsset;
- (UIImage *)imageWithHorizontallyFlippedOrientation;
/// Kept, but views are always laid out from left to right here, so nothing is flipped.
- (UIImage *)imageFlippedForRightToLeftLayoutDirection;
@property(nonatomic, readonly) BOOL flipsForRightToLeftLayoutDirection;
- (UIImage *)imageWithBaselineOffsetFromBottom:(CGFloat)offset;
- (UIImage *)imageWithoutBaseline;
@property(nonatomic, readonly) BOOL hasBaseline;
/// Kept for the app to read; layout uses the whole image.
- (UIImage *)imageWithAlignmentRectInsets:(UIEdgeInsets)insets;
@property(nonatomic, readonly) UIEdgeInsets alignmentRectInsets;
/// Images are decoded when they are made, so preparing one is quick. Handlers run on a background queue.
- (nullable UIImage *)imageByPreparingForDisplay;
- (void)prepareForDisplayWithCompletionHandler:(void (^)(UIImage *_Nullable image))handler;
- (nullable UIImage *)imageByPreparingThumbnailOfSize:(CGSize)size;
- (void)prepareThumbnailOfSize:(CGSize)size completionHandler:(void (^)(UIImage *_Nullable image))handler;
- (UIImage *)imageWithTintColor:(UIColor *)color;
- (UIImage *)imageWithTintColor:(UIColor *)color renderingMode:(UIImageRenderingMode)mode;
- (void)drawInRect:(CGRect)rect;
- (void)drawInRect:(CGRect)rect blendMode:(CGBlendMode)mode alpha:(CGFloat)alpha;
- (void)drawAtPoint:(CGPoint)point;
- (void)drawAtPoint:(CGPoint)point blendMode:(CGBlendMode)mode alpha:(CGFloat)alpha;
@end
@interface UIImageAsset : NSObject
- (UIImage *)imageWithTraitCollection:(UITraitCollection *)traits;
/// Only the light or dark style is looked at.
- (void)registerImage:(UIImage *)image withTraitCollection:(UITraitCollection *)traits;
- (void)unregisterImageWithTraitCollection:(UITraitCollection *)traits NS_SWIFT_NAME(unregister(imageWith:));
@end
/// There is no photo library: the picture becomes a PNG file in the app's own Photos folder. The selector takes
/// the image, an NSError and the context, as in image:didFinishSavingWithError:contextInfo:.
UIKIT_EXTERN void UIImageWriteToSavedPhotosAlbum(UIImage *image, id _Nullable completionTarget, SEL _Nullable completionSelector, void *_Nullable contextInfo);
UIKIT_EXTERN NSData *_Nullable UIImagePNGRepresentation(UIImage *image);
UIKIT_EXTERN NSData *_Nullable UIImageJPEGRepresentation(UIImage *image, CGFloat quality);
UIKIT_EXTERN NSData *_Nullable UIImageHEICRepresentation(UIImage *image);
UIKIT_EXTERN void UIGraphicsBeginImageContext(CGSize size);
UIKIT_EXTERN void UIGraphicsBeginImageContextWithOptions(CGSize size, BOOL opaque, CGFloat scale);
UIKIT_EXTERN UIImage *_Nullable UIGraphicsGetImageFromCurrentImageContext(void);
UIKIT_EXTERN void UIGraphicsEndImageContext(void);
UIKIT_EXTERN void UIRectFill(CGRect rect);

/// What the renderers of images and PDF files have in common.
@interface UIGraphicsRendererFormat : NSObject <NSCopying>
+ (instancetype)defaultFormat;
+ (instancetype)preferredFormat;
/// The renderer's area, while it draws.
@property(nonatomic, readonly) CGRect bounds;
@end
@interface UIGraphicsRendererContext : NSObject
@property(nonatomic, readonly) CGContextRef CGContext;
@property(nonatomic, readonly) __kindof UIGraphicsRendererFormat *format;
- (void)fillRect:(CGRect)rect;
- (void)fillRect:(CGRect)rect blendMode:(CGBlendMode)blendMode;
- (void)strokeRect:(CGRect)rect;
- (void)strokeRect:(CGRect)rect blendMode:(CGBlendMode)blendMode;
- (void)clipToRect:(CGRect)rect;
@end
@interface UIGraphicsRenderer : NSObject
- (instancetype)initWithBounds:(CGRect)bounds;
@property(nonatomic, readonly) __kindof UIGraphicsRendererFormat *format;
@property(nonatomic, readonly) BOOL allowsImageOutput;
@end
@interface UIGraphicsImageRendererFormat : UIGraphicsRendererFormat
// Again, so that Swift knows them as formats of images
+ (instancetype)defaultFormat;
+ (instancetype)preferredFormat;
@property(nonatomic) CGFloat scale;
@property(nonatomic) BOOL opaque;
@end
@interface UIGraphicsImageRendererContext : UIGraphicsRendererContext
@property(nonatomic, readonly) UIImage *currentImage;
@end
@interface UIGraphicsImageRenderer : UIGraphicsRenderer
- (instancetype)initWithSize:(CGSize)size;
- (instancetype)initWithSize:(CGSize)size format:(UIGraphicsImageRendererFormat *)format;
- (instancetype)initWithBounds:(CGRect)bounds format:(UIGraphicsImageRendererFormat *)format;
- (BOOL)runDrawingActions:(void (NS_NOESCAPE ^)(UIGraphicsImageRendererContext *context))drawingActions completionActions:(nullable void (NS_NOESCAPE ^)(UIGraphicsImageRendererContext *context))completionActions error:(NSError *_Nullable *_Nullable)error;
- (UIImage *)imageWithActions:(void (NS_NOESCAPE ^)(UIGraphicsImageRendererContext *context))actions;
- (NSData *)PNGDataWithActions:(void (NS_NOESCAPE ^)(UIGraphicsImageRendererContext *context))actions;
- (NSData *)JPEGDataWithCompressionQuality:(CGFloat)compressionQuality actions:(void (NS_NOESCAPE ^)(UIGraphicsImageRendererContext *context))actions;
@end
typedef NS_ENUM(NSInteger, UIGraphicsImageRendererFormatRange) { UIGraphicsImageRendererFormatRangeUnspecified = -1, UIGraphicsImageRendererFormatRangeAutomatic, UIGraphicsImageRendererFormatRangeExtended, UIGraphicsImageRendererFormatRangeStandard };
@interface UIGraphicsImageRendererFormat (UIImageRange)
/// Kept, but not followed: images are always 8 bits of sRGB.
@property(nonatomic) UIGraphicsImageRendererFormatRange preferredRange;
+ (instancetype)formatForTraitCollection:(UITraitCollection *)traitCollection;
@property(nonatomic, readonly) BOOL supportsHighDynamicRange;  // always NO
@end
@interface UIImage (UIImageRendererFormat)
@property(nonatomic, readonly) UIGraphicsImageRendererFormat *imageRendererFormat;
@end
@interface UIImage (UIImageCoding) <NSSecureCoding>
@end
#ifndef __swift__  // Swift has these in its own way or doesn't need them.
@class CIImage;
typedef void (^UIGraphicsImageDrawingActions)(UIGraphicsImageRendererContext *context);
@interface UIGraphicsImageRendererFormat (UIImageOlderNames)
@property(nonatomic) BOOL prefersExtendedRange;
@end
@interface UIImage (UIImageForObjectiveC)
/// Always nil: every image has its pixels.
@property(nullable, nonatomic, readonly) CIImage *CIImage;
@end
@interface UIImage (UIImageFromCoreImage)
/// In objc-frameworks/, with Core Image. Drawn at once, unlike Apple's, which waits until the image is shown.
+ (nullable UIImage *)imageWithCIImage:(CIImage *)image;
+ (nullable UIImage *)imageWithCIImage:(CIImage *)image scale:(CGFloat)scale orientation:(UIImageOrientation)orientation;
- (nullable instancetype)initWithCIImage:(CIImage *)image;
- (nullable instancetype)initWithCIImage:(CIImage *)image scale:(CGFloat)scale orientation:(UIImageOrientation)orientation;
@end
#endif
NS_ASSUME_NONNULL_END
