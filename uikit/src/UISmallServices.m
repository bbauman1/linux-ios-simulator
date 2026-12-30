#import "UIKitPrivate.h"
#import <objc/runtime.h>

#pragma mark Spring loading
@interface SIMSpringContext : NSObject <UISpringLoadedInteractionContext> { @public CGPoint at; }
@property(nonatomic) UISpringLoadedInteractionEffectState state;
@property(nonatomic) UIView *targetView;
@property(nonatomic) id targetItem;
@end
@implementation SIMSpringContext
- (CGPoint)locationInView:(UIView *)v { return v ? [v convertPoint:at fromView:nil] : at; }
@end

// How long an item is held before it opens. From memory of iOS.
static const NSTimeInterval kPossible = 0.2, kActivating = 0.8, kActivated = 1.2;

@implementation UISpringLoadedInteraction { __weak UIView *_view; void (^_handler)(UISpringLoadedInteraction *, id<UISpringLoadedInteractionContext>); SIMSpringContext *_context; NSTimeInterval _since; }
- (instancetype)initWithActivationHandler:(void (^)(UISpringLoadedInteraction *, id<UISpringLoadedInteractionContext>))h { return [self initWithInteractionBehavior:nil interactionEffect:nil activationHandler:h]; }
- (instancetype)initWithInteractionBehavior:(id<UISpringLoadedInteractionBehavior>)b interactionEffect:(id<UISpringLoadedInteractionEffect>)e activationHandler:(void (^)(UISpringLoadedInteraction *, id<UISpringLoadedInteractionContext>))h {
  if ((self = [super init])) { _interactionBehavior = b; _interactionEffect = e; _handler = [h copy]; }
  return self;
}
- (UIView *)view { return _view; }
- (void)willMoveToView:(UIView *)v { [self simLeave]; }
- (void)didMoveToView:(UIView *)v { _view = v; }
- (void)simChange:(UISpringLoadedInteractionEffectState)s {
  if (_context.state == s) return;
  _context.state = s;
  if (_interactionEffect) { [_interactionEffect interaction:self didChangeWithContext:_context]; return; }
  UIView *v = _context.targetView;
  if (s == UISpringLoadedInteractionEffectStateActivating)
    [UIView animateWithDuration:0.1 delay:0 options:UIViewAnimationOptionAutoreverse | UIViewAnimationOptionAllowUserInteraction animations:^{ v.alpha = 0.4; } completion:^(BOOL f) { v.alpha = 1; }];
}
- (BOOL)simHeldAt:(CGPoint)p time:(NSTimeInterval)now {
  if (!_context) { _context = [SIMSpringContext new]; _context.targetView = _view; _since = now; }
  _context->at = p;
  if (_interactionBehavior && ![_interactionBehavior shouldAllowInteraction:self withContext:_context]) { [self simChange:UISpringLoadedInteractionEffectStateInactive]; _since = now; return NO; }
  if (_context.state == UISpringLoadedInteractionEffectStateActivated) return YES;
  NSTimeInterval t = now - _since;
  if (t < kPossible) return YES;
  [self simChange:t < kActivating ? UISpringLoadedInteractionEffectStatePossible : t < kActivated ? UISpringLoadedInteractionEffectStateActivating : UISpringLoadedInteractionEffectStateActivated];
  if (_context.state == UISpringLoadedInteractionEffectStateActivated) _handler(self, _context);
  return YES;
}
- (void)simLeave {
  if (!_context) return;
  [self simChange:UISpringLoadedInteractionEffectStateInactive];
  _context = nil;
  if ([_interactionBehavior respondsToSelector:@selector(interactionDidFinish:)]) [_interactionBehavior interactionDidFinish:self];
}
@end
@implementation UIButton (UISpringLoading)
- (BOOL)isSpringLoaded { return objc_getAssociatedObject(self, @selector(isSpringLoaded)) != nil; }
- (void)setSpringLoaded:(BOOL)s {
  if (s == self.springLoaded) return;
  UISpringLoadedInteraction *i = objc_getAssociatedObject(self, @selector(isSpringLoaded));
  if (i) [self removeInteraction:i];
  i = s ? [[UISpringLoadedInteraction alloc] initWithActivationHandler:^(UISpringLoadedInteraction *x, id<UISpringLoadedInteractionContext> c) {
    UIButton *b = (UIButton *)x.view;
    if (b.enabled) { [b sendActionsForControlEvents:UIControlEventTouchUpInside]; [b sendActionsForControlEvents:UIControlEventPrimaryActionTriggered]; }
  }] : nil;
  if (i) [self addInteraction:i];
  objc_setAssociatedObject(self, @selector(isSpringLoaded), i, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
@end

#pragma mark Sharing
UIActivityItemsConfigurationMetadataKey const UIActivityItemsConfigurationMetadataKeyTitle = @"title", UIActivityItemsConfigurationMetadataKeyMessageBody = @"messageBody";
UIActivityItemsConfigurationPreviewIntent const UIActivityItemsConfigurationPreviewIntentFullSize = @"fullSize", UIActivityItemsConfigurationPreviewIntentThumbnail = @"thumbnail";
UIActivityItemsConfigurationInteraction const UIActivityItemsConfigurationInteractionShare = @"share", UIActivityItemsConfigurationInteractionCopy = @"copy";
@implementation UIActivityItemsConfiguration
- (instancetype)initWithSimItems:(NSArray *)i {
  if ((self = [super init])) { _simItems = [i copy]; _supportedInteractions = @[ UIActivityItemsConfigurationInteractionShare, UIActivityItemsConfigurationInteractionCopy ]; }
  return self;
}
@end
@implementation UIResponder (UIActivityItemsConfiguration)
- (UIActivityItemsConfiguration *)activityItemsConfiguration { return objc_getAssociatedObject(self, @selector(activityItemsConfiguration)); }
- (void)setActivityItemsConfiguration:(UIActivityItemsConfiguration *)c { objc_setAssociatedObject(self, @selector(activityItemsConfiguration), c, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
@implementation UIActivityViewController (UIActivityItemsConfiguration)
- (instancetype)initWithActivityItemsConfiguration:(UIActivityItemsConfiguration *)c {
  if ((self = [self initWithActivityItems:c.simItems applicationActivities:c.applicationActivitiesProvider ? c.applicationActivitiesProvider() : nil]))
    self.title = c.metadataProvider ? c.metadataProvider(UIActivityItemsConfigurationMetadataKeyTitle) : nil;
  return self;
}
@end

#pragma mark Screenshots
@implementation UIScreenshotService
- (instancetype)initWithScene:(UIWindowScene *)s { if ((self = [super init])) _windowScene = s; return self; }
@end
@implementation UIWindowScene (UIScreenshotService)
- (UIScreenshotService *)screenshotService {
  UIScreenshotService *s = objc_getAssociatedObject(self, @selector(screenshotService));
  if (!s) objc_setAssociatedObject(self, @selector(screenshotService), s = [[UIScreenshotService alloc] initWithScene:self], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  return s;
}
@end

#pragma mark Ads
@implementation UIEventAttribution
- (instancetype)initWithSourceIdentifier:(uint8_t)i destinationURL:(NSURL *)u sourceDescription:(NSString *)d purchaser:(NSString *)p {
  if ((self = [super init])) { _sourceIdentifier = i; _destinationURL = [u copy]; _sourceDescription = [d copy]; _purchaser = [p copy]; }
  return self;
}
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UIEventAttribution (SIMSwift)
- (instancetype)initWithSimSource:(NSInteger)i destinationURL:(NSURL *)u sourceDescription:(NSString *)d purchaser:(NSString *)p { return [self initWithSourceIdentifier:(uint8_t)i destinationURL:u sourceDescription:d purchaser:p]; }
- (NSInteger)simSource { return _sourceIdentifier; }
@end
@implementation UIEventAttributionView
- (instancetype)initWithFrame:(CGRect)f { if ((self = [super initWithFrame:f])) self.userInteractionEnabled = NO; return self; }
@end

#pragma mark Screen
@implementation UIScreenMode
- (instancetype)initWithScreen:(UIScreen *)s { if ((self = [super init])) { _size = s.nativeBounds.size; _pixelAspectRatio = 1; } return self; }
@end
@implementation UIScreen (UIScreenMode)
- (UIScreenMode *)preferredMode { static UIScreenMode *m; if (!m) m = [[UIScreenMode alloc] initWithScreen:self]; return m; }
- (UIScreenMode *)currentMode { return self.preferredMode; }
- (void)setCurrentMode:(UIScreenMode *)m {}
- (NSArray *)availableModes { return @[ self.preferredMode ]; }
@end

#pragma mark Hinges
@implementation UIHinge
- (id)copyWithZone:(NSZone *)zone { return self; }
@end
@implementation UIHingeInteractionUpdate
@end
@implementation UIHingeInteraction {
  void (^_handler)(UIHingeInteraction *, UIHingeInteractionUpdate *);
}
@synthesize view = _view;
- (instancetype)initWithUpdateHandler:(void (^)(UIHingeInteraction *, UIHingeInteractionUpdate *))updateHandler {
  if ((self = [super init])) { _handler = [updateHandler copy]; _enabled = YES; }
  return self;
}
- (void)willMoveToView:(UIView *)view { _view = view; }
- (void)didMoveToView:(UIView *)view { _view = view; }
@end
