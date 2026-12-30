#pragma once
// Parts of UIKit that reach the system around the app. Where nothing on Linux can answer, they give
// the answer a device gives when the service is missing, so apps take their other path.
#import <UIKit/UIView.h>
#import <UIKit/UIViewController.h>
#import <UIKit/UIControl.h>
#import <UIKit/UIButton.h>
#import <UIKit/UIImage.h>
#import <UIKit/UIInputView.h>
#import <UIKit/UIScene.h>
NS_ASSUME_NONNULL_BEGIN

/// The files of a data set in the asset catalog.
@interface NSDataAsset : NSObject <NSCopying>
- (nullable instancetype)initWithName:(NSString *)name;
- (nullable instancetype)initWithName:(NSString *)name bundle:(NSBundle *)bundle;
@property(nonatomic, readonly, copy) NSString *name;
@property(nonatomic, readonly, copy) NSData *data;
@property(nonatomic, readonly, copy) NSString *typeIdentifier;
@end

@interface UIStatusBarManager : NSObject
/// What the page in front asks for.
@property(nonatomic, readonly) UIStatusBarStyle statusBarStyle;
@property(nonatomic, readonly, getter=isStatusBarHidden) BOOL statusBarHidden;
@property(nonatomic, readonly) CGRect statusBarFrame;
@end
@interface UIWindowScene (UIStatusBarManager)
@property(nullable, nonatomic, readonly) UIStatusBarManager *statusBarManager;
@end

/// Runs its actions once a frame while enabled, for a view on screen or for a scene.
@class UIUpdateLink;
@interface UIUpdateInfo : NSObject
@property(nonatomic, readonly) NSTimeInterval modelTime, completionDeadlineTime, estimatedPresentationTime;
@property(nonatomic, readonly, getter=isImmediatePresentationExpected) BOOL immediatePresentationExpected;
@property(nonatomic, readonly, getter=isLowLatencyEventDispatchConfirmed) BOOL lowLatencyEventDispatchConfirmed;
@property(nonatomic, readonly, getter=isPerformingLowLatencyPhases) BOOL performingLowLatencyPhases;
@end
@interface UIUpdateLink : NSObject
+ (instancetype)updateLinkForWindowScene:(UIWindowScene *)windowScene NS_SWIFT_NAME(init(windowScene:));
+ (instancetype)updateLinkForView:(UIView *)view NS_SWIFT_NAME(init(view:));
+ (instancetype)updateLinkForView:(UIView *)view actionHandler:(void (^)(UIUpdateLink *updateLink, UIUpdateInfo *updateInfo))handler NS_SWIFT_NAME(init(view:actionHandler:));
- (void)addActionWithHandler:(void (^)(UIUpdateLink *updateLink, UIUpdateInfo *updateInfo))handler NS_SWIFT_NAME(addAction(handler:));
- (void)addActionWithTarget:(id)target selector:(SEL)selector NS_SWIFT_NAME(addAction(target:selector:));
@property(nonatomic, getter=isEnabled) BOOL enabled;
/// Without it, actions run only on frames that something else asked for. Here they run on each frame either way.
@property(nonatomic) BOOL requiresContinuousUpdates;
@property(nonatomic) BOOL wantsLowLatencyEventDispatch, wantsImmediatePresentation;
@property(nullable, nonatomic, readonly) UIUpdateInfo *currentUpdateInfo;
@end

@interface UIImageReaderConfiguration : NSObject <NSCopying>
@property(nonatomic) BOOL prefersHighDynamicRange, preparesImagesForDisplay;
@property(nonatomic) CGSize preparedThumbnailSize;
@property(nonatomic) CGFloat pixelsPerInch;
@end
@interface UIImageReader : NSObject
@property(class, nonatomic, readonly) UIImageReader *defaultReader;
+ (instancetype)readerWithConfiguration:(UIImageReaderConfiguration *)configuration NS_SWIFT_NAME(init(configuration:));
@property(nonatomic, readonly, copy) UIImageReaderConfiguration *configuration;
- (nullable UIImage *)imageWithContentsOfFileURL:(NSURL *)url;
- (nullable UIImage *)imageWithData:(NSData *)data;
- (void)imageWithContentsOfFileURL:(NSURL *)url completion:(void (^)(UIImage *_Nullable image))completion;
- (void)imageWithData:(NSData *)data completion:(void (^)(UIImage *_Nullable image))completion;
@end

/// Which kinds of thing an app takes when pasting.
@interface UIPasteConfiguration : NSObject <NSCopying>
@property(nonatomic, copy) NSArray<NSString *> *acceptableTypeIdentifiers;
- (instancetype)initWithAcceptableTypeIdentifiers:(NSArray<NSString *> *)acceptableTypeIdentifiers;
- (void)addAcceptableTypeIdentifiers:(NSArray<NSString *> *)acceptableTypeIdentifiers;
@end
@protocol UIPasteConfigurationSupporting <NSObject>
@property(nullable, nonatomic, copy) UIPasteConfiguration *pasteConfiguration;
@optional
- (void)pasteItemProviders:(NSArray *)itemProviders;
- (BOOL)canPasteItemProviders:(NSArray *)itemProviders;
@end
@interface UIResponder (UIPasteConfigurationSupporting)
@property(nullable, nonatomic, copy) UIPasteConfiguration *pasteConfiguration;
@end

/// What a text view of an app's own is asked when something is pasted. Our text views paste plain and styled text themselves and don't ask yet.
@protocol UITextPasteDelegate, UITextPasteItem;
@protocol UITextPasteConfigurationSupporting <UIPasteConfigurationSupporting>
@property(nullable, nonatomic, weak) id<UITextPasteDelegate> pasteDelegate;
@end
@protocol UITextPasteItem <NSObject>
@property(nonatomic, readonly) id itemProvider NS_SWIFT_NAME(simProvider);
@property(nullable, nonatomic, readonly) id localObject;
@property(nonatomic, readonly) NSDictionary<NSAttributedStringKey, id> *defaultAttributes;
- (void)setStringResult:(NSString *)string;
- (void)setAttributedStringResult:(NSAttributedString *)string;
- (void)setAttachmentResult:(NSTextAttachment *)textAttachment;
- (void)setNoResult;
- (void)setDefaultResult;
@end
@protocol UITextPasteDelegate <NSObject>
@optional
- (void)textPasteConfigurationSupporting:(id<UITextPasteConfigurationSupporting>)supporting transformPasteItem:(id<UITextPasteItem>)item;
@end

/// There is no dictation, so no phrases arrive.
@interface UIDictationPhrase : NSObject
@property(nonatomic, readonly) NSString *text;
@property(nullable, nonatomic, readonly) NSArray<NSString *> *alternativeInterpretations;
@end

/// An input controller's view takes the keyboard's place.
@protocol UITextDocumentProxy <UIKeyInput>
@property(nullable, nonatomic, readonly) NSString *documentContextBeforeInput, *documentContextAfterInput, *selectedText;
- (void)adjustTextPositionByCharacterOffset:(NSInteger)offset;
@end
/// The user's text replacements. There are none here.
@interface UILexiconEntry : NSObject <NSCopying>
@property(nonatomic, readonly) NSString *documentText, *userInput;
@end
@interface UILexicon : NSObject <NSCopying>
@property(nonatomic, readonly) NSArray<UILexiconEntry *> *entries;
@end
@interface UIInputViewController : UIViewController
@property(nullable, nonatomic, strong) UIInputView *inputView;
/// Reads and edits what is being typed in.
@property(nonatomic, readonly) id<UITextDocumentProxy> textDocumentProxy;
@property(nullable, nonatomic, copy) NSString *primaryLanguage;
@property(nonatomic) BOOL hasDictationKey;
@property(nonatomic, readonly) BOOL hasFullAccess, needsInputModeSwitchKey;
- (void)requestSupplementaryLexiconWithCompletion:(void (^)(UILexicon *lexicon))completionHandler;
- (void)dismissKeyboard;
/// There is only one keyboard to go to.
- (void)advanceToNextInputMode;
@end
@interface UIResponder (UIInputViewController)
@property(nullable, nonatomic, readonly, strong) UIInputViewController *inputViewController, *inputAccessoryViewController;
@end

typedef NS_ENUM(NSInteger, UIPrintInfoOutputType) { UIPrintInfoOutputGeneral, UIPrintInfoOutputPhoto, UIPrintInfoOutputGrayscale, UIPrintInfoOutputPhotoGrayscale };
typedef NS_ENUM(NSInteger, UIPrintInfoOrientation) { UIPrintInfoOrientationPortrait, UIPrintInfoOrientationLandscape };
typedef NS_ENUM(NSInteger, UIPrintInfoDuplex) { UIPrintInfoDuplexNone, UIPrintInfoDuplexLongEdge, UIPrintInfoDuplexShortEdge };
@interface UIPrintInfo : NSObject <NSCopying>
+ (UIPrintInfo *)printInfo;
@property(nonatomic, copy) NSString *jobName;
@property(nullable, nonatomic, copy) NSString *printerID;
@property(nonatomic) UIPrintInfoOutputType outputType;
@property(nonatomic) UIPrintInfoOrientation orientation;
@property(nonatomic) UIPrintInfoDuplex duplex;
@end
@interface UIPrintFormatter : NSObject <NSCopying>
@property(nonatomic) UIEdgeInsets perPageContentInsets;
@property(nonatomic) CGFloat maximumContentHeight, maximumContentWidth;
@property(nonatomic) NSInteger startPage;
@end
/// Kept for the app: nothing prints.
@interface UIMarkupTextPrintFormatter : UIPrintFormatter
- (instancetype)initWithMarkupText:(NSString *)markupText;
@property(nullable, nonatomic, copy) NSString *markupText;
@end
@interface UISimpleTextPrintFormatter : UIPrintFormatter
- (instancetype)initWithText:(NSString *)text;
- (instancetype)initWithAttributedText:(NSAttributedString *)attributedText;
@property(nullable, nonatomic, copy) NSString *text;
@property(nullable, nonatomic, copy) NSAttributedString *attributedText;
@end
@class UIPrintInteractionController;
typedef void (^UIPrintInteractionCompletionHandler)(UIPrintInteractionController *printInteractionController, BOOL completed, NSError *_Nullable error);
/// There is no printer: printing isn't available and showing the panel returns NO.
@interface UIPrintInteractionController : NSObject
@property(class, nonatomic, readonly, getter=isPrintingAvailable) BOOL printingAvailable;
@property(class, nonatomic, readonly) UIPrintInteractionController *sharedPrintController;
+ (BOOL)canPrintURL:(NSURL *)url;
+ (BOOL)canPrintData:(NSData *)data;
@property(nullable, nonatomic, strong) UIPrintInfo *printInfo;
@property(nullable, nonatomic, strong) UIPrintFormatter *printFormatter;
@property(nullable, nonatomic, copy) id printingItem;
@property(nullable, nonatomic, copy) NSArray *printingItems;
@property(nonatomic) BOOL showsNumberOfCopies, showsPaperSelectionForLoadedPapers;
- (BOOL)presentAnimated:(BOOL)animated completionHandler:(nullable UIPrintInteractionCompletionHandler)completion;
- (BOOL)presentFromRect:(CGRect)rect inView:(UIView *)view animated:(BOOL)animated completionHandler:(nullable UIPrintInteractionCompletionHandler)completion;
- (void)dismissAnimated:(BOOL)animated;
@end

/// There is no dictionary, so no term has a definition.
@interface UIReferenceLibraryViewController : UIViewController
+ (BOOL)dictionaryHasDefinitionForTerm:(NSString *)term;
- (instancetype)initWithTerm:(NSString *)term;
@end

/// There is no word list, so no word is misspelled and nothing is suggested. Learned words are kept while the app runs.
@interface UITextChecker : NSObject
- (NSRange)rangeOfMisspelledWordInString:(NSString *)stringToCheck range:(NSRange)range startingAt:(NSInteger)startingOffset wrap:(BOOL)wrapFlag language:(NSString *)language;
- (nullable NSArray<NSString *> *)guessesForWordRange:(NSRange)range inString:(NSString *)string language:(NSString *)language;
- (nullable NSArray<NSString *> *)completionsForPartialWordRange:(NSRange)range inString:(NSString *)string language:(NSString *)language;
@property(nullable, nonatomic, strong) NSArray<NSString *> *ignoredWords;
- (void)ignoreWord:(NSString *)wordToIgnore;
+ (void)learnWord:(NSString *)word;
+ (BOOL)hasLearnedWord:(NSString *)word;
+ (void)unlearnWord:(NSString *)word;
@property(class, nonatomic, readonly) NSArray<NSString *> *availableLanguages;
@end

/// There is no pencil, so the delegate is never called.
typedef NS_ENUM(NSInteger, UIPencilPreferredAction) { UIPencilPreferredActionIgnore, UIPencilPreferredActionSwitchEraser, UIPencilPreferredActionSwitchPrevious, UIPencilPreferredActionShowColorPalette, UIPencilPreferredActionShowInkAttributes, UIPencilPreferredActionShowContextualPalette, UIPencilPreferredActionRunSystemShortcut };
@class UIPencilInteraction;
@protocol UIPencilInteractionDelegate <NSObject>
@optional
- (void)pencilInteractionDidTap:(UIPencilInteraction *)interaction;
@end
@interface UIPencilInteraction : NSObject <UIInteraction>
@property(class, nonatomic, readonly) UIPencilPreferredAction preferredTapAction, preferredSqueezeAction;
@property(class, nonatomic, readonly) BOOL prefersPencilOnlyDrawing, prefersHoverToolPreview;
- (instancetype)init;
- (instancetype)initWithDelegate:(id<UIPencilInteractionDelegate>)delegate;
@property(nullable, nonatomic, weak) id<UIPencilInteractionDelegate> delegate;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@end

/// Bars show a large copy of a held item at the biggest text sizes. The settings are kept, but nothing is shown.
@protocol UILargeContentViewerItem <NSObject>
@property(nonatomic, readonly) BOOL showsLargeContentViewer, scalesLargeContentImage;
@property(nullable, nonatomic, readonly, copy) NSString *largeContentTitle;
@property(nullable, nonatomic, readonly, strong) UIImage *largeContentImage;
@property(nonatomic, readonly) UIEdgeInsets largeContentImageInsets;
@end
@interface UIView (UILargeContentViewer) <UILargeContentViewerItem>
@property(nonatomic) BOOL showsLargeContentViewer, scalesLargeContentImage;
@property(nullable, nonatomic, copy) NSString *largeContentTitle;
@property(nullable, nonatomic, strong) UIImage *largeContentImage;
@property(nonatomic) UIEdgeInsets largeContentImageInsets;
@end
@interface UILargeContentViewerInteraction : NSObject <UIInteraction>
@property(class, nonatomic, readonly, getter=isEnabled) BOOL enabled;
/// Never begins, because the viewer never opens.
@property(nonatomic, readonly, strong) UIGestureRecognizer *gestureRecognizerForExclusionRelationship;
@end
UIKIT_EXTERN NSNotificationName const UILargeContentViewerInteractionEnabledStatusDidChangeNotification NS_SWIFT_NAME(UILargeContentViewerInteraction.enabledStatusDidChangeNotification);
NS_ASSUME_NONNULL_END
