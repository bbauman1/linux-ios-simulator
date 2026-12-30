#pragma once
#import <UIKit/UIGeometry.h>
NS_ASSUME_NONNULL_BEGIN
// PDF files. Each page holds one picture of what was drawn, three pixels to a point, so text in it can't be
// selected or searched. Links and named destinations work.
UIKIT_EXTERN BOOL UIGraphicsBeginPDFContextToFile(NSString *path, CGRect bounds, NSDictionary *_Nullable documentInfo);
/// The data gets the file when the context ends.
UIKIT_EXTERN void UIGraphicsBeginPDFContextToData(NSMutableData *data, CGRect bounds, NSDictionary *_Nullable documentInfo);
UIKIT_EXTERN void UIGraphicsEndPDFContext(void);
UIKIT_EXTERN void UIGraphicsBeginPDFPage(void);
UIKIT_EXTERN void UIGraphicsBeginPDFPageWithInfo(CGRect bounds, NSDictionary *_Nullable pageInfo);
UIKIT_EXTERN CGRect UIGraphicsGetPDFContextBounds(void);
UIKIT_EXTERN void UIGraphicsSetPDFContextURLForRect(NSURL *url, CGRect rect);
UIKIT_EXTERN void UIGraphicsAddPDFContextDestinationAtPoint(NSString *name, CGPoint point);
UIKIT_EXTERN void UIGraphicsSetPDFContextDestinationForRect(NSString *name, CGRect rect);

@interface UIGraphicsPDFRendererFormat : NSObject <NSCopying>
+ (instancetype)defaultFormat;
+ (instancetype)preferredFormat;
/// Title, Author, Subject, Keywords and Creator are written; passwords and permissions are not.
@property(nonatomic, copy) NSDictionary<NSString *, id> *documentInfo;
@property(nonatomic, readonly) CGRect bounds;
@end
@interface UIGraphicsPDFRendererContext : NSObject
/// Of the current page.
@property(nonatomic, readonly) CGContextRef CGContext;
@property(nonatomic, readonly) UIGraphicsPDFRendererFormat *format;
@property(nonatomic, readonly) CGRect pdfContextBounds;
- (void)beginPage;
- (void)beginPageWithBounds:(CGRect)bounds pageInfo:(NSDictionary<NSString *, id> *)pageInfo;
- (void)setURL:(NSURL *)url forRect:(CGRect)rect;
- (void)addDestinationWithName:(NSString *)name atPoint:(CGPoint)point;
- (void)setDestinationWithName:(NSString *)name forRect:(CGRect)rect;
- (void)fillRect:(CGRect)rect;
- (void)strokeRect:(CGRect)rect;
- (void)clipToRect:(CGRect)rect;
@end
@interface UIGraphicsPDFRenderer : NSObject
- (instancetype)initWithBounds:(CGRect)bounds;
- (instancetype)initWithBounds:(CGRect)bounds format:(UIGraphicsPDFRendererFormat *)format;
@property(nonatomic, readonly) UIGraphicsPDFRendererFormat *format;
- (BOOL)writePDFToURL:(NSURL *)url withActions:(void (NS_NOESCAPE ^)(UIGraphicsPDFRendererContext *rendererContext))actions error:(NSError *_Nullable *_Nullable)error;
- (NSData *)PDFDataWithActions:(void (NS_NOESCAPE ^)(UIGraphicsPDFRendererContext *rendererContext))actions;
@end
NS_ASSUME_NONNULL_END
