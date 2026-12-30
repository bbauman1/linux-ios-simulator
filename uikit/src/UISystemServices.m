#import <objc/runtime.h>
#import "UIKitPrivate.h"

#pragma mark Data sets
@implementation NSDataAsset
- (instancetype)initWithName:(NSString *)n { return [self initWithName:n bundle:NSBundle.mainBundle]; }
- (instancetype)initWithName:(NSString *)n bundle:(NSBundle *)b {
  if (!(self = [super init])) return nil;
  NSDictionary *all = SIMAssets(b), *v = SIMPickAsset(all[@"data"][n], UIScreen.mainScreen.traitCollection, UIScreen.mainScreen.scale);
  NSData *d = v[@"file"] ? [NSData dataWithContentsOfFile:[all[@"root"] stringByAppendingPathComponent:v[@"file"]]] : nil;
  if (!d) return nil;
  _name = [n copy]; _data = d; _typeIdentifier = [v[@"type"] ?: @"public.data" copy];
  return self;
}
- (id)copyWithZone:(NSZone *)z { return self; }
@end

#pragma mark Status bar
@implementation UIStatusBarManager { @package __weak UIWindowScene *_scene; }
// The page that decides: the one in front, then the child it points to.
- (UIViewController *)simPage:(SEL)child {
  UIWindow *w = _scene.keyWindow ?: _scene.windows.firstObject;
  UIViewController *c = w.rootViewController;
  while (c.presentedViewController && !c.presentedViewController.isBeingDismissed && (c.presentedViewController.modalPresentationStyle == UIModalPresentationFullScreen || c.presentedViewController.modalPresentationStyle == UIModalPresentationOverFullScreen)) c = c.presentedViewController;
  for (UIViewController *n; c && (n = ((id (*)(id, SEL))[c methodForSelector:child])(c, child)) && n != c;) c = n;
  return c;
}
- (UIStatusBarStyle)statusBarStyle { return [self simPage:@selector(childViewControllerForStatusBarStyle)].preferredStatusBarStyle; }
- (BOOL)isStatusBarHidden { return [self simPage:@selector(childViewControllerForStatusBarHidden)].prefersStatusBarHidden; }
- (CGRect)statusBarFrame { return self.isStatusBarHidden ? CGRectZero : CGRectMake(0, 0, UIScreen.mainScreen.bounds.size.width, SIMScreenSafeArea().top); }
@end
@implementation UIWindowScene (UIStatusBarManager)
- (UIStatusBarManager *)statusBarManager {
  UIStatusBarManager *m = objc_getAssociatedObject(self, @selector(statusBarManager));
  if (!m) { m = [UIStatusBarManager new]; m->_scene = self; objc_setAssociatedObject(self, @selector(statusBarManager), m, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
  return m;
}
@end

#pragma mark Update link
@implementation UIUpdateInfo { @package NSTimeInterval _at; }
- (NSTimeInterval)modelTime { return _at; }
- (NSTimeInterval)completionDeadlineTime { return _at + 1 / 60.0; }
- (NSTimeInterval)estimatedPresentationTime { return _at + 1 / 60.0; }
- (BOOL)isImmediatePresentationExpected { return NO; }
- (BOOL)isLowLatencyEventDispatchConfirmed { return NO; }
- (BOOL)isPerformingLowLatencyPhases { return NO; }
@end
// The clock keeps what it calls, so it holds this instead of the link.
@interface SIMUpdateTick : NSObject <SIMFrameClient>
@property(nonatomic, weak) UIUpdateLink *link;
@end
@interface UIUpdateLink ()
- (BOOL)simRun:(NSTimeInterval)now;
@end
@implementation SIMUpdateTick
- (BOOL)simFrameAtTime:(NSTimeInterval)now { return [_link simRun:now]; }
- (BOOL)simNeverSettles { return YES; }
@end
@implementation UIUpdateLink { __weak UIView *_view; __weak UIWindowScene *_scene; BOOL _forView; NSMutableArray *_actions; SIMUpdateTick *_tick; }
+ (instancetype)updateLinkForWindowScene:(UIWindowScene *)s { UIUpdateLink *l = [self new]; l->_scene = s; return l; }
+ (instancetype)updateLinkForView:(UIView *)v { UIUpdateLink *l = [self new]; l->_view = v; l->_forView = YES; return l; }
+ (instancetype)updateLinkForView:(UIView *)v actionHandler:(void (^)(UIUpdateLink *, UIUpdateInfo *))h { UIUpdateLink *l = [self updateLinkForView:v]; [l addActionWithHandler:h]; return l; }
- (instancetype)init { if ((self = [super init])) _actions = [NSMutableArray new]; return self; }
- (void)addActionWithHandler:(void (^)(UIUpdateLink *, UIUpdateInfo *))h { [_actions addObject:[h copy]]; }
- (void)addActionWithTarget:(id)t selector:(SEL)s {
  __weak id target = t;
  [self addActionWithHandler:^(UIUpdateLink *l, UIUpdateInfo *i) { id x = target; if (x) SIMPerform(x, s, l, (id)i); }];
}
- (void)setEnabled:(BOOL)e {
  if (e == _enabled) return;
  _enabled = e;
  if (!e) { _tick.link = nil; _tick = nil; return; }
  _tick = [SIMUpdateTick new];
  _tick.link = self;
  SIMAddFrameClient(_tick);
}
- (BOOL)simRun:(NSTimeInterval)now {
  if (!_enabled) return NO;
  if (_forView ? !_view.window : !_scene) return YES;
  UIUpdateInfo *i = [UIUpdateInfo new];
  i->_at = now;
  _currentUpdateInfo = i;
  for (void (^a)(UIUpdateLink *, UIUpdateInfo *) in [_actions copy]) if (_enabled) a(self, i);
  _currentUpdateInfo = nil;
  return _enabled;
}
@end

#pragma mark Image reader
@implementation UIImageReaderConfiguration
- (id)copyWithZone:(NSZone *)z {
  UIImageReaderConfiguration *c = [UIImageReaderConfiguration new];
  c.prefersHighDynamicRange = _prefersHighDynamicRange; c.preparesImagesForDisplay = _preparesImagesForDisplay;
  c.preparedThumbnailSize = _preparedThumbnailSize; c.pixelsPerInch = _pixelsPerInch;
  return c;
}
@end
@implementation UIImageReader
+ (UIImageReader *)defaultReader { static UIImageReader *r; static dispatch_once_t o; dispatch_once(&o, ^{ r = [self readerWithConfiguration:[UIImageReaderConfiguration new]]; }); return r; }
+ (instancetype)readerWithConfiguration:(UIImageReaderConfiguration *)c { UIImageReader *r = [self new]; r->_configuration = [c copy]; return r; }
- (UIImage *)imageWithContentsOfFileURL:(NSURL *)u { NSData *d = [NSData dataWithContentsOfURL:u]; return d ? [self imageWithData:d] : nil; }
- (UIImage *)imageWithData:(NSData *)d {
  UIImage *i = [UIImage imageWithData:d];
  CGSize s = _configuration.preparedThumbnailSize;
  return s.width > 0 && s.height > 0 ? [i imageByPreparingThumbnailOfSize:s] : i;
}
- (void)imageWithContentsOfFileURL:(NSURL *)u completion:(void (^)(UIImage *))done {
  dispatch_async(dispatch_get_global_queue(0, 0), ^{ done([self imageWithContentsOfFileURL:u]); });
}
- (void)imageWithData:(NSData *)d completion:(void (^)(UIImage *))done {
  dispatch_async(dispatch_get_global_queue(0, 0), ^{ done([self imageWithData:d]); });
}
@end

#pragma mark Paste
@implementation UITextInputPasswordRules
+ (BOOL)supportsSecureCoding { return YES; }
+ (instancetype)passwordRulesWithDescriptor:(NSString *)d { UITextInputPasswordRules *r = [self new]; r->_passwordRulesDescriptor = [d copy]; return r; }
- (id)copyWithZone:(NSZone *)z { return self; }
- (void)encodeWithCoder:(NSCoder *)c { [c encodeObject:_passwordRulesDescriptor forKey:@"descriptor"]; }
- (instancetype)initWithCoder:(NSCoder *)c { return [UITextInputPasswordRules passwordRulesWithDescriptor:[c decodeObjectForKey:@"descriptor"] ?: @""]; }
@end
@implementation UIDictationPhrase
@end
@implementation UIConversationContext
@end
@implementation UIPasteConfiguration
- (instancetype)init { return [self initWithAcceptableTypeIdentifiers:@[]]; }
- (instancetype)initWithAcceptableTypeIdentifiers:(NSArray *)a { if ((self = [super init])) _acceptableTypeIdentifiers = [a copy]; return self; }
- (void)addAcceptableTypeIdentifiers:(NSArray *)a { _acceptableTypeIdentifiers = [_acceptableTypeIdentifiers arrayByAddingObjectsFromArray:a]; }
- (id)copyWithZone:(NSZone *)z { return [[UIPasteConfiguration alloc] initWithAcceptableTypeIdentifiers:_acceptableTypeIdentifiers]; }
@end
@implementation UIResponder (UIPasteConfigurationSupporting)
- (UIPasteConfiguration *)pasteConfiguration { return objc_getAssociatedObject(self, @selector(pasteConfiguration)); }
- (void)setPasteConfiguration:(UIPasteConfiguration *)c { objc_setAssociatedObject(self, @selector(pasteConfiguration), c, OBJC_ASSOCIATION_COPY_NONATOMIC); }
@end

#pragma mark Input controllers
@interface SIMDocumentProxy : NSObject <UITextDocumentProxy>
@end
@implementation SIMDocumentProxy
static UIResponder<UITextInput> *Typing(void) { id r = UIApplication.sharedApplication.simFirstResponder; return [r conformsToProtocol:@protocol(UITextInput)] ? r : nil; }
static id<UIKeyInput> Keys(void) { id r = UIApplication.sharedApplication.simFirstResponder; return [r conformsToProtocol:@protocol(UIKeyInput)] ? r : nil; }
- (BOOL)hasText { return Keys().hasText; }
- (void)insertText:(NSString *)t { [Keys() insertText:t]; }
- (void)deleteBackward { [Keys() deleteBackward]; }
- (NSString *)simFrom:(UITextPosition *)a to:(UITextPosition *)b {
  UITextRange *r = a && b ? [Typing() textRangeFromPosition:a toPosition:b] : nil;
  NSString *s = r ? [Typing() textInRange:r] : nil;
  return s.length ? s : nil;
}
- (NSString *)documentContextBeforeInput { UIResponder<UITextInput> *t = Typing(); return [self simFrom:t.beginningOfDocument to:t.selectedTextRange.start]; }
- (NSString *)documentContextAfterInput { UIResponder<UITextInput> *t = Typing(); return [self simFrom:t.selectedTextRange.end to:t.endOfDocument]; }
- (NSString *)selectedText { UITextRange *r = Typing().selectedTextRange; NSString *s = r ? [Typing() textInRange:r] : nil; return s.length ? s : nil; }
- (void)adjustTextPositionByCharacterOffset:(NSInteger)o {
  UIResponder<UITextInput> *t = Typing();
  if (!t.selectedTextRange) return;
  UITextPosition *p = [t positionFromPosition:t.selectedTextRange.end offset:o] ?: (o < 0 ? t.beginningOfDocument : t.endOfDocument);
  t.selectedTextRange = [t textRangeFromPosition:p toPosition:p];
}
// The kind of field, as the field says it.
- (NSMethodSignature *)methodSignatureForSelector:(SEL)s { return [super methodSignatureForSelector:s] ?: [(id)Keys() methodSignatureForSelector:s]; }
- (BOOL)respondsToSelector:(SEL)s { return [super respondsToSelector:s] || [(id)Keys() respondsToSelector:s]; }
- (void)forwardInvocation:(NSInvocation *)i { [i invokeWithTarget:Keys()]; }
@end
@implementation UILexiconEntry
- (instancetype)init { if ((self = [super init])) { _documentText = @""; _userInput = @""; } return self; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UILexicon
- (instancetype)init { if ((self = [super init])) _entries = @[]; return self; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UIInputViewController { SIMDocumentProxy *_proxy; }
- (void)requestSupplementaryLexiconWithCompletion:(void (^)(UILexicon *))done { dispatch_async(dispatch_get_main_queue(), ^{ done([UILexicon new]); }); }
- (void)loadView { self.view = [[UIInputView alloc] initWithFrame:CGRectZero inputViewStyle:UIInputViewStyleKeyboard]; }
- (UIInputView *)inputView { UIView *v = self.view; return [v isKindOfClass:UIInputView.class] ? (UIInputView *)v : nil; }
- (void)setInputView:(UIInputView *)v { self.view = v; }
- (id<UITextDocumentProxy>)textDocumentProxy { return _proxy = _proxy ?: [SIMDocumentProxy new]; }
- (BOOL)hasFullAccess { return YES; }
- (BOOL)needsInputModeSwitchKey { return NO; }
- (void)dismissKeyboard { [UIApplication.sharedApplication.simFirstResponder resignFirstResponder]; }
- (void)advanceToNextInputMode {}
@end
@implementation UIResponder (UIInputViewController)
- (UIInputViewController *)inputViewController { return nil; }
- (UIInputViewController *)inputAccessoryViewController { return nil; }
@end

#pragma mark Printing
@implementation UIPrintInfo
+ (UIPrintInfo *)printInfo { return [self new]; }
- (instancetype)init { if ((self = [super init])) _jobName = @""; return self; }
- (id)copyWithZone:(NSZone *)z { UIPrintInfo *i = [UIPrintInfo new]; i.jobName = _jobName; i.printerID = _printerID; i.outputType = _outputType; i.orientation = _orientation; i.duplex = _duplex; return i; }
@end
@implementation UIPrintFormatter
- (id)copyWithZone:(NSZone *)z { UIPrintFormatter *f = [self.class new]; f.perPageContentInsets = _perPageContentInsets; f.maximumContentHeight = _maximumContentHeight; f.maximumContentWidth = _maximumContentWidth; f.startPage = _startPage; return f; }
@end
@implementation UIMarkupTextPrintFormatter
- (instancetype)initWithMarkupText:(NSString *)t { if ((self = [super init])) _markupText = [t copy]; return self; }
- (id)copyWithZone:(NSZone *)z { UIMarkupTextPrintFormatter *f = [super copyWithZone:z]; f.markupText = _markupText; return f; }
@end
@implementation UISimpleTextPrintFormatter
- (instancetype)initWithText:(NSString *)t { if ((self = [super init])) _text = [t copy]; return self; }
- (instancetype)initWithAttributedText:(NSAttributedString *)t { if ((self = [super init])) _attributedText = [t copy]; return self; }
- (id)copyWithZone:(NSZone *)z { UISimpleTextPrintFormatter *f = [super copyWithZone:z]; f.text = _text; f.attributedText = _attributedText; return f; }
@end
@implementation UIPrintInteractionController
+ (BOOL)isPrintingAvailable { return NO; }
+ (UIPrintInteractionController *)sharedPrintController { static UIPrintInteractionController *c; static dispatch_once_t o; dispatch_once(&o, ^{ c = [self new]; }); return c; }
+ (BOOL)canPrintURL:(NSURL *)u { return NO; }
+ (BOOL)canPrintData:(NSData *)d { return NO; }
- (BOOL)presentAnimated:(BOOL)a completionHandler:(UIPrintInteractionCompletionHandler)c { return NO; }
- (BOOL)presentFromRect:(CGRect)r inView:(UIView *)v animated:(BOOL)a completionHandler:(UIPrintInteractionCompletionHandler)c { return NO; }
- (void)dismissAnimated:(BOOL)a {}
@end

#pragma mark Words
@implementation UIReferenceLibraryViewController
+ (BOOL)dictionaryHasDefinitionForTerm:(NSString *)t { return NO; }
- (instancetype)initWithTerm:(NSString *)t { if ((self = [super initWithNibName:nil bundle:nil])) self.title = t; return self; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  UILabel *l = [UILabel new];
  l.text = @"No definition found.";
  l.textColor = UIColor.secondaryLabelColor;
  l.textAlignment = NSTextAlignmentCenter;
  l.frame = self.view.bounds;
  l.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [self.view addSubview:l];
}
@end
@implementation UITextChecker
static NSMutableSet *Learned(void) { static NSMutableSet *s; static dispatch_once_t o; dispatch_once(&o, ^{ s = [NSMutableSet new]; }); return s; }
- (NSRange)rangeOfMisspelledWordInString:(NSString *)s range:(NSRange)r startingAt:(NSInteger)a wrap:(BOOL)w language:(NSString *)l { return NSMakeRange(NSNotFound, 0); }
- (NSArray *)guessesForWordRange:(NSRange)r inString:(NSString *)s language:(NSString *)l { return nil; }
- (NSArray *)completionsForPartialWordRange:(NSRange)r inString:(NSString *)s language:(NSString *)l { return nil; }
- (void)ignoreWord:(NSString *)w { _ignoredWords = [_ignoredWords ?: @[] arrayByAddingObject:w]; }
+ (void)learnWord:(NSString *)w { [Learned() addObject:w]; }
+ (BOOL)hasLearnedWord:(NSString *)w { return [Learned() containsObject:w]; }
+ (void)unlearnWord:(NSString *)w { [Learned() removeObject:w]; }
+ (NSArray *)availableLanguages { return @[]; }
@end

#pragma mark Pencil and large content
@implementation UIPencilInteraction
@synthesize view = _view;
+ (UIPencilPreferredAction)preferredTapAction { return UIPencilPreferredActionSwitchEraser; }
+ (UIPencilPreferredAction)preferredSqueezeAction { return UIPencilPreferredActionShowContextualPalette; }
+ (BOOL)prefersPencilOnlyDrawing { return NO; }
+ (BOOL)prefersHoverToolPreview { return NO; }
- (instancetype)init { if ((self = [super init])) _enabled = YES; return self; }
- (instancetype)initWithDelegate:(id<UIPencilInteractionDelegate>)d { if ((self = [self init])) _delegate = d; return self; }
- (void)willMoveToView:(UIView *)v {}
- (void)didMoveToView:(UIView *)v { _view = v; }
@end
NSNotificationName const UILargeContentViewerInteractionEnabledStatusDidChangeNotification = @"UILargeContentViewerInteractionEnabledStatusDidChangeNotification";
@implementation UILargeContentViewerInteraction
@synthesize view = _view, gestureRecognizerForExclusionRelationship = _exclusion;
- (UIGestureRecognizer *)gestureRecognizerForExclusionRelationship { return _exclusion ?: (_exclusion = [UIGestureRecognizer new]); }
+ (BOOL)isEnabled { return NO; }
- (void)willMoveToView:(UIView *)v {}
- (void)didMoveToView:(UIView *)v { _view = v; }
@end
#define KEPT(type, get, set, box, unbox) \
  - (type)get { return [objc_getAssociatedObject(self, @selector(get)) unbox]; } \
  - (void)set:(type)v { objc_setAssociatedObject(self, @selector(get), box, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@implementation UIView (UILargeContentViewer)
KEPT(BOOL, showsLargeContentViewer, setShowsLargeContentViewer, @(v), boolValue)
KEPT(BOOL, scalesLargeContentImage, setScalesLargeContentImage, @(v), boolValue)
KEPT(NSString *, largeContentTitle, setLargeContentTitle, [v copy], self)
KEPT(UIImage *, largeContentImage, setLargeContentImage, v, self)
KEPT(UIEdgeInsets, largeContentImageInsets, setLargeContentImageInsets, [NSValue valueWithUIEdgeInsets:v], UIEdgeInsetsValue)
@end
