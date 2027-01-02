#import "SIMMenu.h"

@implementation UIPreviewParameters
- (instancetype)init { if ((self = [super init])) _backgroundColor = UIColor.clearColor; return self; }  // iOS uses the background behind
- (instancetype)initWithTextLineRects:(NSArray<NSValue *> *)r {
  if ((self = [self init])) {
    UIBezierPath *p = [UIBezierPath bezierPath];
    for (NSValue *v in r) [p appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectInset(v.CGRectValue, -4, -2) cornerRadius:4]];
    self.visiblePath = p;
  }
  return self;
}
- (void)setBackgroundColor:(UIColor *)c { _backgroundColor = [c copy] ?: UIColor.clearColor; }
- (id)copyWithZone:(NSZone *)z {
  UIPreviewParameters *p = [UIPreviewParameters new];
  p.visiblePath = _visiblePath; p.shadowPath = _shadowPath; p.backgroundColor = _backgroundColor;
  return p;
}
@end
@implementation UIPreviewTarget
- (instancetype)initWithContainer:(UIView *)v center:(CGPoint)c { return [self initWithContainer:v center:c transform:CGAffineTransformIdentity]; }
- (instancetype)initWithContainer:(UIView *)v center:(CGPoint)c transform:(CGAffineTransform)t { if ((self = [super init])) { _container = v; _center = c; _transform = t; } return self; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UITargetedPreview
- (instancetype)initWithView:(UIView *)v parameters:(UIPreviewParameters *)p target:(UIPreviewTarget *)t {
  if ((self = [super init])) { _view = v; _parameters = [p copy]; _target = t; }
  return self;
}
- (instancetype)initWithView:(UIView *)v parameters:(UIPreviewParameters *)p {
  UIView *in = v.superview;
  if (!in) [NSException raise:NSInvalidArgumentException format:@"A UITargetedPreview without a target needs a view that is in a window"];
  return [self initWithView:v parameters:p target:[[UIPreviewTarget alloc] initWithContainer:in center:v.center]];
}
- (instancetype)initWithView:(UIView *)v { return [self initWithView:v parameters:[UIPreviewParameters new]]; }
- (UITargetedPreview *)retargetedPreviewWithTarget:(UIPreviewTarget *)t { return [[UITargetedPreview alloc] initWithView:_view parameters:_parameters target:t]; }
- (CGSize)size { return _view.bounds.size; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end

@interface UIContextMenuConfiguration ()
@property(nonatomic, copy) UIContextMenuContentPreviewProvider simPreview;
@property(nonatomic, copy) UIContextMenuActionProvider simActions;
@end
@implementation UIContextMenuConfiguration
+ (instancetype)configurationWithIdentifier:(id<NSCopying>)n previewProvider:(UIContextMenuContentPreviewProvider)p actionProvider:(UIContextMenuActionProvider)a {
  UIContextMenuConfiguration *c = [self new];
  if (n) c->_identifier = [(id)n copy];
  c.simPreview = p; c.simActions = a;
  return c;
}
- (UIMenu *)simMenu { return _simActions ? _simActions(@[]) : nil; }
- (instancetype)init { if ((self = [super init])) _identifier = NSUUID.UUID; return self; }
@end

// Runs what a delegate adds along with the menu's own animation.
@interface SIMMenuAnimator : NSObject <UIContextMenuInteractionCommitAnimating> { @public NSMutableArray *_animations, *_completions; }
@end
@implementation SIMMenuAnimator
@synthesize preferredCommitStyle = _preferredCommitStyle, previewViewController = _previewViewController;
- (instancetype)initWithPreview:(UIViewController *)c { if ((self = [super init])) { _animations = [NSMutableArray new]; _completions = [NSMutableArray new]; _previewViewController = c; } return self; }
- (void)addAnimations:(void (^)(void))a { [_animations addObject:[a copy]]; }
- (void)addCompletion:(void (^)(void))c { [_completions addObject:[c copy]]; }
- (void)run {
  NSArray *a = _animations, *c = _completions;
  [UIView animateWithDuration:0.25 animations:^{ for (void (^x)(void) in a) x(); } completion:^(BOOL f) { for (void (^x)(void) in c) x(); }];
}
@end

// Tells when a press has lasted long enough for the view to start growing.
@interface SIMMenuPress : UILongPressGestureRecognizer
@property(nonatomic, copy) BOOL (^early)(void);
@property(nonatomic, copy) void (^simFailed)(void);
@end
@implementation SIMMenuPress { NSTimeInterval _down; BOOL _told; }
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e { _down = self.simNow; _told = NO; [super touchesBegan:t withEvent:e]; }
- (void)simTick:(NSTimeInterval)now {
  if (!_told && self.state == UIGestureRecognizerStatePossible && self.numberOfTouches && now - _down >= 0.12) {
    _told = YES;
    if (!_early()) { self.state = UIGestureRecognizerStateFailed; return; }
  }
  [super simTick:now];
}
- (void)setState:(UIGestureRecognizerState)s { [super setState:s]; if (s == UIGestureRecognizerStateFailed && self.simFailed) self.simFailed(); }
@end

@interface UIContextMenuInteraction () <UIGestureRecognizerDelegate>
@end
@implementation UIContextMenuInteraction {
  __weak UIView *_view;
  SIMMenuPress *_press;
  UIContextMenuConfiguration *_config;
  UITargetedPreview *_preview;
  UIViewController *_content;
  _UIContextMenuContainerView *_menu;
  CGPoint _at;
  BOOL _growing;
}
static const CGFloat kPressLift = 1.055;  // measured at the end of the press on iOS 18.0
- (instancetype)initWithDelegate:(id<UIContextMenuInteractionDelegate>)d { if ((self = [super init])) _delegate = d; return self; }
- (UIView *)view { return _view; }
- (void)simStandFor:(UIView *)v { _view = v; }
- (void)willMoveToView:(UIView *)v { if (_press) { [_view removeGestureRecognizer:_press]; _press = nil; } }
- (void)didMoveToView:(UIView *)v {
  _view = v;
  if (!v) return;
  __weak UIContextMenuInteraction *me = self;
  _press = [[SIMMenuPress alloc] initWithTarget:self action:@selector(simPressed:)];
  _press.early = ^{ return [me simPrepare]; };
  _press.simFailed = ^{ [me simGiveUp]; };
  [v addGestureRecognizer:_press];
}
- (UIContextMenuInteractionAppearance)menuAppearance { return _menu ? UIContextMenuInteractionAppearanceRich : UIContextMenuInteractionAppearanceUnknown; }
- (CGPoint)locationInView:(UIView *)v { return [_view.window convertPoint:_at toView:v]; }
- (void)dismissMenu { [_menu closeWith:nil]; }
- (void)updateVisibleMenuWithBlock:(UIMenu * (NS_NOESCAPE ^)(UIMenu *))b { if (_menu.menu) _menu.menu = b(_menu.menu); }
// Asks for the menu and starts to lift the view.
- (BOOL)simPrepare {
  id<UIContextMenuInteractionDelegate> d = _delegate;
  if (_menu || !_view.window) return NO;
  _at = [_press locationInView:nil];
  _config = [d contextMenuInteraction:self configurationForMenuAtLocation:[_press locationInView:_view]];
  if (!_config) return NO;
  _preview = nil;
  if ([d respondsToSelector:@selector(contextMenuInteraction:configuration:highlightPreviewForItemWithIdentifier:)]) _preview = [d contextMenuInteraction:self configuration:_config highlightPreviewForItemWithIdentifier:_config.identifier];
  if (!_preview && [d respondsToSelector:@selector(contextMenuInteraction:previewForHighlightingMenuWithConfiguration:)]) _preview = [d contextMenuInteraction:self previewForHighlightingMenuWithConfiguration:_config];
  if (!_preview.view.window) _preview = [[UITargetedPreview alloc] initWithView:_view];
  _growing = YES;
  UIView *v = _preview.view;
  [UIView animateWithDuration:0.42 delay:0 options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionAllowUserInteraction animations:^{ v.transform = CGAffineTransformMakeScale(kPressLift, kPressLift); } completion:nil];
  return YES;
}
- (void)simOpened:(_UIContextMenuContainerView *)menu { [self simOpened:menu configuration:nil]; }
- (void)simOpened:(_UIContextMenuContainerView *)menu configuration:(UIContextMenuConfiguration *)own {
  if (!menu) return;
  UIMenu *m = menu.menu;
  _menu = menu;
  _config = own ?: [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^UIMenu *(NSArray *a) { return m; }];
  id<UIContextMenuInteractionDelegate> d = _delegate;
  if (![d respondsToSelector:@selector(contextMenuInteraction:willDisplayMenuForConfiguration:animator:)]) return;
  SIMMenuAnimator *a = [[SIMMenuAnimator alloc] initWithPreview:nil];
  [d contextMenuInteraction:self willDisplayMenuForConfiguration:_config animator:a];
  [a run];
}
- (void)simClosed {
  if (!_menu) return;
  UIContextMenuConfiguration *c = _config;
  _menu = nil; _config = nil;
  id<UIContextMenuInteractionDelegate> d = _delegate;
  if (![d respondsToSelector:@selector(contextMenuInteraction:willEndForConfiguration:animator:)]) return;
  SIMMenuAnimator *a = [[SIMMenuAnimator alloc] initWithPreview:nil];
  [d contextMenuInteraction:self willEndForConfiguration:c animator:a];
  [a run];
}
- (void)simGiveUp {
  if (!_growing) return;
  _growing = NO;
  UIView *v = _preview.view;
  [UIView animateWithDuration:0.2 animations:^{ v.transform = CGAffineTransformIdentity; }];
  _config = nil; _preview = nil;
}
- (void)simPressed:(UIGestureRecognizer *)g {
  CGPoint p = [g locationInView:nil];
  if (g.state == UIGestureRecognizerStateBegan) [self simOpen];
  else if (g.state == UIGestureRecognizerStateChanged) [_menu trackTo:p ended:NO];
  else if (g.state == UIGestureRecognizerStateEnded) [_menu trackTo:p ended:YES];
}
- (void)simOpen {
  if (!_config && ![self simPrepare]) return;
  UIContextMenuConfiguration *config = _config;
  UITargetedPreview *preview = _preview;
  UIView *v = preview.view;
  _growing = NO;
  UIMenu *menu = config.simActions ? config.simActions(@[]) : nil;
  _content = config.simPreview ? config.simPreview() : nil;
  if (!menu && !_content) { _growing = YES; [self simGiveUp]; return; }
  [UIView performWithoutAnimation:^{ v.transform = CGAffineTransformIdentity; }];
  id<UIContextMenuInteractionDelegate> d = _delegate;
  _UIContextMenuContainerView *c = _menu = [[_UIContextMenuContainerView alloc] initWithFrame:v.window.bounds];
  if (menu) c.menu = menu;
  c.nearestFirst = config.preferredMenuElementOrder == UIContextMenuConfigurationElementOrderPriority;
  __weak UIContextMenuInteraction *me = self;
  c.chosen = ^(UIAction *a) { [a simPerformFrom:me.view]; };
  __block SIMMenuAnimator *ending = nil;
  c.closing = ^(UIAction *a) {
    UIContextMenuInteraction *i = me;
    if (!i) return;
    ending = [[SIMMenuAnimator alloc] initWithPreview:i->_content];
    if ([d respondsToSelector:@selector(contextMenuInteraction:willEndForConfiguration:animator:)]) [d contextMenuInteraction:i willEndForConfiguration:config animator:ending];
    [ending run];
    i->_menu = nil; i->_config = nil; i->_preview = nil; i->_content = nil;
  };
  c.previewTapped = ^{
    UIContextMenuInteraction *i = me;
    _UIContextMenuContainerView *open = i->_menu;
    if ([d respondsToSelector:@selector(contextMenuInteraction:willPerformPreviewActionForMenuWithConfiguration:animator:)]) {
      SIMMenuAnimator *a = [[SIMMenuAnimator alloc] initWithPreview:i->_content];
      [d contextMenuInteraction:i willPerformPreviewActionForMenuWithConfiguration:config animator:a];
      [a run];
    }
    [open closeWith:nil];
  };
  if ([d respondsToSelector:@selector(contextMenuInteraction:willDisplayMenuForConfiguration:animator:)]) {
    SIMMenuAnimator *a = [[SIMMenuAnimator alloc] initWithPreview:_content];
    [d contextMenuInteraction:self willDisplayMenuForConfiguration:config animator:a];
    [a run];
  }
  [c openWithPreview:preview content:_content.view lift:kPressLift];
}
@end
