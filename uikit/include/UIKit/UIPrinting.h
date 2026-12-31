#pragma once
// Printing. There is no printer, so the panel never opens. Page renderers and formatters do lay out and draw their pages,
// which is how apps make PDF files of HTML, text and views.
#import <UIKit/UIGeometry.h>
#import <UIKit/UIView.h>
NS_ASSUME_NONNULL_BEGIN
@class UIPrintPageRenderer, UIPrintInteractionController, UIPrintPaper, UIViewController;
UIKIT_EXTERN NSErrorDomain const UIPrintErrorDomain;
typedef NS_ENUM(NSInteger, UIPrintErrorCode) {
  UIPrintingNotAvailableError NS_SWIFT_NAME(printingNotAvailableError) = 1, UIPrintNoContentError NS_SWIFT_NAME(printNoContentError),
  UIPrintUnknownImageFormatError NS_SWIFT_NAME(printUnknownImageFormatError), UIPrintJobFailedError NS_SWIFT_NAME(printJobFailedError),
};
typedef NS_ENUM(NSInteger, UIPrintInfoOutputType) { UIPrintInfoOutputGeneral, UIPrintInfoOutputPhoto, UIPrintInfoOutputGrayscale, UIPrintInfoOutputPhotoGrayscale };
typedef NS_ENUM(NSInteger, UIPrintInfoOrientation) { UIPrintInfoOrientationPortrait, UIPrintInfoOrientationLandscape };
typedef NS_ENUM(NSInteger, UIPrintInfoDuplex) { UIPrintInfoDuplexNone, UIPrintInfoDuplexLongEdge, UIPrintInfoDuplexShortEdge };
@interface UIPrintInfo : NSObject <NSCopying>
+ (UIPrintInfo *)printInfo NS_SWIFT_NAME(printInfo());
+ (UIPrintInfo *)printInfoWithDictionary:(nullable NSDictionary *)dictionary;
@property(nonatomic, readonly) NSDictionary *dictionaryRepresentation;
@property(nonatomic, copy) NSString *jobName;
@property(nullable, nonatomic, copy) NSString *printerID;
@property(nonatomic) UIPrintInfoOutputType outputType;
@property(nonatomic) UIPrintInfoOrientation orientation;
@property(nonatomic) UIPrintInfoDuplex duplex;
@end

/// Lays its content out over the pages of a UIPrintPageRenderer. Without one it has no pages.
@interface UIPrintFormatter : NSObject <NSCopying>
@property(nullable, nonatomic, readonly, weak) UIPrintPageRenderer *printPageRenderer;
- (void)removeFromPrintPageRenderer;
/// The top inset counts on the first page only; those of perPageContentInsets count on each page.
@property(nonatomic) UIEdgeInsets contentInsets, perPageContentInsets;
/// 0 means no limit.
@property(nonatomic) CGFloat maximumContentHeight, maximumContentWidth;
@property(nonatomic) NSInteger startPage;
@property(nonatomic, readonly) NSInteger pageCount;
- (CGRect)rectForPageAtIndex:(NSInteger)pageIndex;
- (void)drawInRect:(CGRect)rect forPageAtIndex:(NSInteger)pageIndex;
@end
@interface UISimpleTextPrintFormatter : UIPrintFormatter
- (instancetype)initWithText:(NSString *)text;
- (instancetype)initWithAttributedText:(NSAttributedString *)attributedText;
@property(nullable, nonatomic, copy) NSString *text;
@property(nullable, nonatomic, copy) NSAttributedString *attributedText;
@property(nullable, nonatomic, strong) UIFont *font;
@property(nullable, nonatomic, strong) UIColor *color;
@property(nonatomic) NSTextAlignment textAlignment;
@end
/// Understands the HTML and CSS that NSAttributedString reads.
@interface UIMarkupTextPrintFormatter : UIPrintFormatter
- (instancetype)initWithMarkupText:(NSString *)markupText;
@property(nullable, nonatomic, copy) NSString *markupText;
@end
/// A view cut into pages: the whole text of a text view, all the content of a scroll view. Made smaller if it is too wide.
@interface UIViewPrintFormatter : UIPrintFormatter
@property(nonatomic, readonly) UIView *view;
@end
@interface UIView (UIPrintFormatter)
- (UIViewPrintFormatter *)viewPrintFormatter;
- (void)drawRect:(CGRect)rect forViewPrintFormatter:(UIViewPrintFormatter *)formatter;
@end

/// Subclasses override the draw methods, numberOfPages, and often paperRect and printableRect.
@interface UIPrintPageRenderer : NSObject
@property(nonatomic) CGFloat headerHeight, footerHeight;
/// Empty until something sets them, with setValue:forKey: or by overriding.
@property(nonatomic, readonly) CGRect paperRect, printableRect;
@property(nonatomic, readonly) NSInteger numberOfPages;
/// What setValue:forKey: does with paperRect and printableRect, for the Swift side, whose NSObject has no such method.
- (void)simSetRect:(CGRect)rect forKey:(NSString *)key;
@property(nullable, atomic, copy) NSArray<UIPrintFormatter *> *printFormatters;
- (nullable NSArray<UIPrintFormatter *> *)printFormattersForPageAtIndex:(NSInteger)pageIndex;
- (void)addPrintFormatter:(UIPrintFormatter *)formatter startingAtPageAtIndex:(NSInteger)pageIndex;
- (void)prepareForDrawingPages:(NSRange)range;
- (void)drawPageAtIndex:(NSInteger)pageIndex inRect:(CGRect)printableRect;
- (void)drawPrintFormatter:(UIPrintFormatter *)printFormatter forPageAtIndex:(NSInteger)pageIndex;
- (void)drawHeaderForPageAtIndex:(NSInteger)pageIndex inRect:(CGRect)headerRect;
- (void)drawContentForPageAtIndex:(NSInteger)pageIndex inRect:(CGRect)contentRect;
- (void)drawFooterForPageAtIndex:(NSInteger)pageIndex inRect:(CGRect)footerRect;
@end

@interface UIPrintPaper : NSObject
+ (UIPrintPaper *)bestPaperForPageSize:(CGSize)contentSize withPapersFromArray:(NSArray<UIPrintPaper *> *)paperList;
@property(nonatomic, readonly) CGSize paperSize;
@property(nonatomic, readonly) CGRect printableRect;
@end
@protocol UIPrintInteractionControllerDelegate <NSObject>
@optional
- (nullable UIViewController *)printInteractionControllerParentViewController:(UIPrintInteractionController *)printInteractionController;
- (UIPrintPaper *)printInteractionController:(UIPrintInteractionController *)printInteractionController choosePaper:(NSArray<UIPrintPaper *> *)paperList;
- (void)printInteractionControllerWillPresentPrinterOptions:(UIPrintInteractionController *)printInteractionController;
- (void)printInteractionControllerDidPresentPrinterOptions:(UIPrintInteractionController *)printInteractionController;
- (void)printInteractionControllerWillDismissPrinterOptions:(UIPrintInteractionController *)printInteractionController;
- (void)printInteractionControllerDidDismissPrinterOptions:(UIPrintInteractionController *)printInteractionController;
- (void)printInteractionControllerWillStartJob:(UIPrintInteractionController *)printInteractionController;
- (void)printInteractionControllerDidFinishJob:(UIPrintInteractionController *)printInteractionController;
@end
typedef void (^UIPrintInteractionCompletionHandler)(UIPrintInteractionController *printInteractionController, BOOL completed, NSError *_Nullable error);
/// There is no printer: the panel shows the first page, and its Print button writes a PDF file, whose place is in the log.
@interface UIPrintInteractionController : NSObject
@property(class, nonatomic, readonly, getter=isPrintingAvailable) BOOL printingAvailable;
@property(class, nonatomic, readonly) UIPrintInteractionController *sharedPrintController NS_SWIFT_NAME(shared);
+ (BOOL)canPrintURL:(NSURL *)url;
+ (BOOL)canPrintData:(NSData *)data;
@property(nullable, nonatomic, weak) id<UIPrintInteractionControllerDelegate> delegate;
@property(nullable, nonatomic, strong) UIPrintInfo *printInfo;
@property(nullable, nonatomic, strong) UIPrintFormatter *printFormatter;
@property(nullable, nonatomic, strong) UIPrintPageRenderer *printPageRenderer;
@property(nullable, nonatomic, readonly) UIPrintPaper *printPaper;
@property(nullable, nonatomic, copy) id printingItem;
@property(nullable, nonatomic, copy) NSArray *printingItems;
@property(nonatomic) BOOL showsNumberOfCopies, showsPaperSelectionForLoadedPapers, showsPaperOrientation;
- (BOOL)presentAnimated:(BOOL)animated completionHandler:(nullable UIPrintInteractionCompletionHandler)completion;
- (BOOL)presentFromRect:(CGRect)rect inView:(UIView *)view animated:(BOOL)animated completionHandler:(nullable UIPrintInteractionCompletionHandler)completion;
- (void)dismissAnimated:(BOOL)animated;
@end
NS_ASSUME_NONNULL_END
