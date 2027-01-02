#import <objc/runtime.h>
#import "UIKitPrivate.h"
#import "SIMTransition.h"
#import "UIZoomTransition.h"

static UIColor *Pair(UIColor *l, UIColor *d) { return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? d : l; }]; }
static BOOL Glass(void) { return SIMSystemVersion() >= 26; }
@protocol SIMInk
- (CGRect)simInk;
@end
BOOL SIMHasSource(UIPopoverPresentationController *p) { return p.sourceItem || p.barButtonItem || p.sourceView; }
static BOOL Is(UIViewController *vc, Class c) { return [vc isKindOfClass:c]; }

UITransitionContextViewControllerKey const UITransitionContextFromViewControllerKey = @"UITransitionContextFromViewController", UITransitionContextToViewControllerKey = @"UITransitionContextToViewController";
UITransitionContextViewKey const UITransitionContextFromViewKey = @"UITransitionContextFromView", UITransitionContextToViewKey = @"UITransitionContextToView";
UISheetPresentationControllerDetentIdentifier const UISheetPresentationControllerDetentIdentifierMedium = @"com.apple.UIKit.medium", UISheetPresentationControllerDetentIdentifierLarge = @"com.apple.UIKit.large";
CGFloat const UISheetPresentationControllerDetentInactive = -1, UISheetPresentationControllerAutomaticDimension = CGFLOAT_MAX;

#pragma mark Coordinator
@implementation SIMTransitionCoordinator { UIView *_container; UIViewController *_from, *_to; NSMutableArray *_alongside, *_after, *_changes; BOOL _ran; }
@synthesize initiallyInteractive = _initiallyInteractive, interactive = _interactive, cancelled = _cancelled;
static SIMTransitionCoordinator *gCoordinator;
+ (SIMTransitionCoordinator *)current { return gCoordinator; }
+ (instancetype)beginIn:(UIView *)container from:(UIViewController *)from to:(UIViewController *)to animated:(BOOL)a duration:(NSTimeInterval)d {
  SIMTransitionCoordinator *c = [self new];
  c->_container = container; c->_from = from; c->_to = to; c->_animated = a; c->_transitionDuration = a ? d : 0;
  c->_presentationStyle = UIModalPresentationNone;
  c->_targetTransform = CGAffineTransformIdentity;
  c->_alongside = [NSMutableArray new]; c->_after = [NSMutableArray new];
  return gCoordinator = c;
}
- (BOOL)concerns:(UIViewController *)vc {
  for (UIViewController *v = vc; v; v = v.parentViewController) if (v == _from || v == _to || v == _from.navigationController || v == _to.navigationController) return YES;
  return NO;
}
- (void)run { _ran = YES; for (void (^b)(id) in [_alongside copy]) b(self); [_alongside removeAllObjects]; }
- (void)end { if (gCoordinator == self) gCoordinator = nil; NSArray *all = [_after copy]; [_after removeAllObjects]; for (void (^b)(id) in all) b(self); }
- (BOOL)animateAlongsideTransition:(void (^)(id<UIViewControllerTransitionCoordinatorContext>))animation completion:(void (^)(id<UIViewControllerTransitionCoordinatorContext>))completion {
  if (completion) [_after addObject:[completion copy]];
  if (animation && !_ran) [_alongside addObject:[animation copy]];
  return !animation || !_ran;
}
- (BOOL)animateAlongsideTransitionInView:(UIView *)view animation:(void (^)(id<UIViewControllerTransitionCoordinatorContext>))animation completion:(void (^)(id<UIViewControllerTransitionCoordinatorContext>))completion {
  return [self animateAlongsideTransition:animation completion:completion];
}
- (void)notifyWhenInteractionChangesUsingBlock:(void (^)(id<UIViewControllerTransitionCoordinatorContext>))h { if (!_changes) _changes = [NSMutableArray new]; [_changes addObject:[h copy]]; }
- (void)notifyWhenInteractionEndsUsingBlock:(void (^)(id<UIViewControllerTransitionCoordinatorContext>))h { [self notifyWhenInteractionChangesUsingBlock:h]; }
- (UIViewAnimationCurve)completionCurve { return UIViewAnimationCurveEaseInOut; }
- (CGFloat)completionVelocity { return 1; }
- (BOOL)isInterruptible { return NO; }
- (void)simInteractionStarted { _initiallyInteractive = _interactive = YES; }
- (void)simInteractionEnded:(BOOL)cancelled { _interactive = NO; _cancelled = cancelled; for (void (^b)(id) in [_changes copy]) b(self); }
- (UIView *)containerView { return _container; }
- (UIViewController *)viewControllerForKey:(NSString *)k { return [k isEqual:UITransitionContextFromViewControllerKey] ? _from : [k isEqual:UITransitionContextToViewControllerKey] ? _to : nil; }
- (UIView *)viewForKey:(NSString *)k { return [k isEqual:UITransitionContextFromViewKey] ? _from.view : [k isEqual:UITransitionContextToViewKey] ? _to.view : nil; }
@end

#pragma mark Views
@interface SIMStage : UITransitionView
@property(nonatomic, weak) UIPresentationController *controller;
@property(nonatomic, copy) BOOL (^passes)(CGPoint, UIView *);  // let this touch through to the screen behind
@property(nonatomic, copy) dispatch_block_t turned;
@property(nonatomic) BOOL blocks;  // open, and what is behind can't be used
@end
@implementation SIMStage {
  CGSize _was;
}
- (BOOL)simBlocksBehind { return _blocks; }
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e {
  UIView *v = [super hitTest:p withEvent:e];
  return _passes && _passes(p, v) ? nil : v;
}
- (void)layoutSubviews {
  // The device was turned.
  if (!CGSizeEqualToSize(self.bounds.size, _was) && _was.width && _turned) _turned();
  _was = self.bounds.size;
  [_controller containerViewWillLayoutSubviews];
  [super layoutSubviews];
  [_controller containerViewDidLayoutSubviews];
}
@end
@interface UIDimmingView : UIView
@property(nonatomic, copy) dispatch_block_t tapped;
@end
@implementation UIDimmingView
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e {}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e { if (_tapped) _tapped(); }
@end
// Measured on iOS 18.0: 36 by 5 points, 5 below the sheet's top edge.
@interface _UIGrabber : UIControl
@end
@implementation _UIGrabber
- (instancetype)init {
  if ((self = [super initWithFrame:CGRectMake(0, 0, 76, 25)])) {
    // On iOS 27.2, 60 by 4.5 points, its middle 8 below the edge.
    UIView *bar = [[UIView alloc] initWithFrame:Glass() ? CGRectMake(8, 10.75, 60, 4.5) : CGRectMake(20, 9.67, 36, 5)];
    bar.backgroundColor = Pair([UIColor colorWithRed:199 / 255.0 green:199 / 255.0 blue:200 / 255.0 alpha:1], [UIColor colorWithRed:98 / 255.0 green:98 / 255.0 blue:103 / 255.0 alpha:1]);
    if (Glass()) bar.backgroundColor = Pair([UIColor colorWithRed:196 / 255.0 green:196 / 255.0 blue:199 / 255.0 alpha:1], [UIColor colorWithRed:235 / 255.0 green:235 / 255.0 blue:245 / 255.0 alpha:0.43]);
    bar.layer.cornerRadius = bar.frame.size.height / 2;
    bar.userInteractionEnabled = NO;
    [self addSubview:bar];
  }
  return self;
}
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)simAccessibilityRole { return @"button"; }
- (NSString *)accessibilityLabel { return @"Sheet Grabber"; }
- (NSArray *)simAccessibilityChildren { return @[]; }
@end

// The bubble. Measured on iOS 18.0: corners of 13 points and an arrow 13 points high.
static const CGFloat kArrow = 13;
static const CGFloat kGlassPage = 936;  // the width of a page on iOS 27.2, in a window that is wider
// What a navigation controller adds to the size that an app asked for.
static CGFloat SIMBarsAround(UIViewController *v) {
  if (![v isKindOfClass:[UINavigationController class]] || ((UINavigationController *)v).navigationBarHidden || (Glass() && !SIMIsPad())) return 0;
  return Glass() ? 74 : 56;
}
static CGFloat Bubble(void) { return Glass() ? 34 : 13; }
@implementation UIPopoverBackgroundView
+ (UIEdgeInsets)contentViewInsets { [NSException raise:NSInternalInconsistencyException format:@"%@ must implement +contentViewInsets", self]; return UIEdgeInsetsZero; }
+ (CGFloat)arrowHeight { [NSException raise:NSInternalInconsistencyException format:@"%@ must implement +arrowHeight", self]; return 0; }
+ (CGFloat)arrowBase { [NSException raise:NSInternalInconsistencyException format:@"%@ must implement +arrowBase", self]; return 0; }
+ (BOOL)wantsDefaultContentAppearance { return YES; }
@end

@interface _UIPopoverView : UIView
@property(nonatomic) UIPopoverArrowDirection arrow;
@property(nonatomic) CGFloat tip;  // where the arrow points, along its edge
@property(nonatomic) UIColor *fill;
@property(nonatomic) UIView *content;
@property(nonatomic) UIPopoverBackgroundView *custom;  // the app draws the bubble
@end
@implementation _UIPopoverView { SIMGlassView *_glass; SIMPanelShadow *_wide; UIView *_shadow, *_plate, *_nook, *_tip45; CAShapeLayer *_hole, *_clip; }
- (instancetype)init {
  if ((self = [super initWithFrame:CGRectZero])) {
    _shadow = [UIView new];
    _shadow.userInteractionEnabled = NO;
    _shadow.layer.shadowOpacity = 0.21; _shadow.layer.shadowRadius = 70; _shadow.layer.shadowOffset = CGSizeZero;
    _hole = [CAShapeLayer new]; _hole.fillRule = kCAFillRuleEvenOdd;
    _shadow.layer.mask = _hole;
    _plate = [UIView new];
    _plate.userInteractionEnabled = NO;
    _plate.layer.cornerRadius = Bubble(); _plate.layer.cornerCurve = kCACornerCurveContinuous;
    _plate.clipsToBounds = YES;
    // A masked layer sees no backdrop, so the arrow is a turned square that sticks out of the edge.
    _nook = [UIView new];
    _nook.userInteractionEnabled = NO; _nook.clipsToBounds = YES;
    _tip45 = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 27.6 / M_SQRT2, 27.6 / M_SQRT2)];
    _tip45.transform = CGAffineTransformMakeRotation(M_PI_4);
    _tip45.layer.cornerRadius = 3; _tip45.clipsToBounds = YES;
    [_nook addSubview:_tip45];
    _clip = [CAShapeLayer new];
    if (Glass()) { [self addSubview:_glass = [[SIMGlassView alloc] initWithKind:SR_GLASS_FROSTED]]; _glass.radius = Bubble(); }
    if (SIMIsPad() && !Glass()) [self addSubview:_wide = [SIMPanelShadow new]]; else [self addSubview:_shadow];
    [self addSubview:_plate]; [self addSubview:_nook];
  }
  return self;
}
// An alert's red labels blend with the glass, which a mask would hide from them.
- (BOOL)clipsPlainly { return _glass && !_custom && [_content.simViewController isKindOfClass:UIAlertController.class]; }
- (void)setContent:(UIView *)c {
  _content = c;
  if (self.clipsPlainly) { c.clipsToBounds = YES; c.layer.cornerCurve = kCACornerCurveContinuous; }
  else if (!_custom) c.layer.mask = _clip;
  [self addSubview:c];
  [self simContentStyleChanged];
}
// The bubble is dark when its page asks for dark. From memory of iOS, not measured.
- (void)simContentStyleChanged {
  UIUserInterfaceStyle s = _content.simViewController.overrideUserInterfaceStyle ?: _content.overrideUserInterfaceStyle;
  if (s != self.overrideUserInterfaceStyle) self.overrideUserInterfaceStyle = s;
}
// A bubble with a colour of its own hides its glass.
- (void)setShownPart:(CGFloat)a { if (_glass && !_custom) { _glass.alpha = _content.alpha = a; _plate.alpha = _nook.alpha = a; } else self.alpha = a; }
- (void)simMaterial { if (_glass) { _glass.hidden = _fill != nil; _shadow.hidden = _plate.hidden = !_fill; } for (UIView *v in @[ _plate, _tip45 ]) { v.backgroundColor = _fill; if (!_glass) SIMSetMaterial(v.layer, SR_MATERIAL_REGULAR, self.traitCollection, !_fill); } }
- (void)didMoveToWindow { [super didMoveToWindow]; [self simMaterial]; }
- (void)traitCollectionDidChange:(UITraitCollection *)o { [super traitCollectionDidChange:o]; [self simMaterial]; }
- (void)setFill:(UIColor *)f { _fill = f; [self simMaterial]; }
- (void)setCustom:(UIPopoverBackgroundView *)v {
  if (v == _custom) return;
  [_custom removeFromSuperview];
  _custom = v;
  if (v) [self insertSubview:v atIndex:0];
  [_wide removeFromSuperview]; [_shadow removeFromSuperview]; [_plate removeFromSuperview]; [_nook removeFromSuperview]; [_glass removeFromSuperview];
  _content.layer.mask = nil;
}
- (UIEdgeInsets)room { return UIEdgeInsetsMake(_arrow == UIPopoverArrowDirectionUp ? kArrow : 0, _arrow == UIPopoverArrowDirectionLeft ? kArrow : 0, _arrow == UIPopoverArrowDirectionDown ? kArrow : 0, _arrow == UIPopoverArrowDirectionRight ? kArrow : 0); }
- (UIRectCorner)corners {
  if (_custom || Glass() || _arrow == UIPopoverArrowDirectionUnknown) return UIRectCornerAllCorners;
  BOOL up = _arrow == UIPopoverArrowDirectionUp, down = _arrow == UIPopoverArrowDirectionDown, left = _arrow == UIPopoverArrowDirectionLeft;
  CGRect b = UIEdgeInsetsInsetRect(self.bounds, self.room);
  CGFloat near = _tip - (up || down ? b.origin.x : b.origin.y), far = (up || down ? b.size.width : b.size.height) - near;
  UIRectCorner first = down ? UIRectCornerBottomLeft : up || left ? UIRectCornerTopLeft : UIRectCornerTopRight, last = up ? UIRectCornerTopRight : left ? UIRectCornerBottomLeft : UIRectCornerBottomRight;
  return UIRectCornerAllCorners & ~((near < Bubble() + 15.5 ? first : 0) | (far < Bubble() + 15.5 ? last : 0));
}
- (UIBezierPath *)outline:(CGFloat)overlap {
  CGRect b = UIEdgeInsetsInsetRect(self.bounds, self.room);
  CGFloat round = MIN(Bubble(), MIN(b.size.width, b.size.height) / 2);
  UIBezierPath *p = self.corners == UIRectCornerAllCorners ? [UIBezierPath bezierPathWithRoundedRect:b cornerRadius:round] : [UIBezierPath bezierPathWithRoundedRect:b byRoundingCorners:self.corners cornerRadii:CGSizeMake(round, round)];
  if (_arrow == UIPopoverArrowDirectionUnknown) return p;
  // Drawn pointing down from the origin, then turned and moved into place.
  UIBezierPath *a = [UIBezierPath bezierPath];
  [a moveToPoint:CGPointMake(-15.5, -overlap)];
  [a addLineToPoint:CGPointMake(-15.5, 0)];
  [a addCurveToPoint:CGPointMake(-11.5, 1.8) controlPoint1:CGPointMake(-13.6, 0) controlPoint2:CGPointMake(-12.7, 0.6)];
  [a addLineToPoint:CGPointMake(-2.3, 11.3)];
  [a addCurveToPoint:CGPointMake(2.3, 11.3) controlPoint1:CGPointMake(-0.9, 12.9) controlPoint2:CGPointMake(0.9, 12.9)];
  [a addLineToPoint:CGPointMake(11.5, 1.8)];
  [a addCurveToPoint:CGPointMake(15.5, 0) controlPoint1:CGPointMake(12.7, 0.6) controlPoint2:CGPointMake(13.6, 0)];
  [a addLineToPoint:CGPointMake(15.5, -overlap)];
  [a closePath];
  CGAffineTransform t = _arrow == UIPopoverArrowDirectionDown ? CGAffineTransformMakeTranslation(_tip, CGRectGetMaxY(b))
      : _arrow == UIPopoverArrowDirectionUp ? CGAffineTransformMake(-1, 0, 0, -1, _tip, CGRectGetMinY(b))
      : _arrow == UIPopoverArrowDirectionLeft ? CGAffineTransformMake(0, -1, -1, 0, CGRectGetMinX(b), _tip) : CGAffineTransformMake(0, 1, 1, 0, CGRectGetMaxX(b), _tip);
  [a applyTransform:t];
  [p appendPath:a];
  return p;
}
- (void)layoutSubviews {
  [super layoutSubviews];
  if (_custom) {
    CGFloat a = [_custom.class arrowHeight];
    UIEdgeInsets i = [_custom.class contentViewInsets];
    if (_arrow == UIPopoverArrowDirectionUp) i.top += a; else if (_arrow == UIPopoverArrowDirectionDown) i.bottom += a;
    else if (_arrow == UIPopoverArrowDirectionLeft) i.left += a; else i.right += a;
    _custom.frame = self.bounds;
    _custom.arrowDirection = _arrow;
    _custom.arrowOffset = _tip - (_arrow == UIPopoverArrowDirectionUp || _arrow == UIPopoverArrowDirectionDown ? self.bounds.size.width : self.bounds.size.height) / 2;
    _content.frame = UIEdgeInsetsInsetRect(self.bounds, i);
    return;
  }
  CGRect all = self.bounds, b = UIEdgeInsetsInsetRect(all, self.room);
  _shadow.frame = _content.frame = all;
  if (_glass) _content.frame = b;  // on iOS 27 the arrow is no room for contents
  _plate.frame = b;
  _plate.layer.maskedCorners = (CACornerMask)(self.corners & 15);  // the same bits
  _nook.hidden = _arrow == UIPopoverArrowDirectionUnknown || (_glass && !_fill);
  _glass.frame = b;
  [_glass pointTo:_arrow along:_tip - (_arrow == UIPopoverArrowDirectionUp || _arrow == UIPopoverArrowDirectionDown ? b.origin.x : b.origin.y) height:kArrow];
  if (_arrow == UIPopoverArrowDirectionDown || _arrow == UIPopoverArrowDirectionUp) {
    BOOL down = _arrow == UIPopoverArrowDirectionDown;
    _nook.frame = CGRectMake(_tip - 14, down ? CGRectGetMaxY(b) : 0, 28, kArrow);
    _tip45.center = CGPointMake(14, down ? 0 : kArrow);
  } else {
    BOOL right = _arrow == UIPopoverArrowDirectionRight;
    _nook.frame = CGRectMake(right ? CGRectGetMaxX(b) : 0, _tip - 14, kArrow, 28);
    _tip45.center = CGPointMake(right ? 0 : kArrow, 14);
  }
  UIBezierPath *shape = [self outline:0], *hole = [UIBezierPath bezierPathWithRect:CGRectInset(self.bounds, -400, -400)];
  if (self.clipsPlainly) _content.layer.cornerRadius = MIN(Bubble(), MIN(b.size.width, b.size.height) / 2);
  _clip.path = (_glass ? [UIBezierPath bezierPathWithRoundedRect:(CGRect){CGPointZero, b.size} cornerRadius:MIN(Bubble(), MIN(b.size.width, b.size.height) / 2)] : [self outline:0.5]).CGPath;
  _shadow.layer.shadowPath = shape.CGPath;
  [_wide around:shape in:self.bounds];
  [hole appendPath:shape];
  _hole.path = hole.CGPath;
}
@end

#pragma mark Detents
@interface SIMDetentContext : NSObject <UISheetPresentationControllerDetentResolutionContext>
@property(nonatomic) UITraitCollection *containerTraitCollection;
@property(nonatomic) CGFloat maximumDetentValue;
@end
@implementation SIMDetentContext
@end
@implementation UISheetPresentationControllerDetent { CGFloat (^_resolver)(id); }
+ (instancetype)customDetentWithIdentifier:(NSString *)i resolver:(CGFloat (^)(id<UISheetPresentationControllerDetentResolutionContext>))r {
  UISheetPresentationControllerDetent *d = [self new];
  d->_identifier = [i copy] ?: NSUUID.UUID.UUIDString; d->_resolver = [r copy];
  return d;
}
// Measured on iOS 18.0: 419 1/3 of 749 points.
+ (instancetype)mediumDetent { return [self customDetentWithIdentifier:UISheetPresentationControllerDetentIdentifierMedium resolver:^CGFloat(id<UISheetPresentationControllerDetentResolutionContext> c) { return c.maximumDetentValue * 0.56; }]; }
+ (instancetype)largeDetent { return [self customDetentWithIdentifier:UISheetPresentationControllerDetentIdentifierLarge resolver:^CGFloat(id<UISheetPresentationControllerDetentResolutionContext> c) { return c.maximumDetentValue; }]; }
- (CGFloat)resolvedValueInContext:(id<UISheetPresentationControllerDetentResolutionContext>)c { return _resolver(c); }
@end

#pragma mark One presentation
// The views it adds to the window, and what it did to the screen below.
@interface SIMPresentation : SIMTransitionContext <UIGestureRecognizerDelegate>
@property(nonatomic) UIViewController *shown;
@property(nonatomic, weak) UIViewController *below;
@property(nonatomic) UIPresentationController *controller;
@property(nonatomic) SIMStage *stage;
@property(nonatomic) UIView *card;
@property(nonatomic) SIMPanelShadow *shade;  // of a card in a wide window
@property(nonatomic) UIDimmingView *dim;
@property(nonatomic) UIModalPresentationStyle style;
@property(nonatomic) UIPanGestureRecognizer *pan;
@property(nonatomic) BOOL busy, leaving, changed;
@property(nonatomic, getter=isAnimated) BOOL animated;
@property(nonatomic) CGFloat height;  // of a sheet
@property(nonatomic, readonly) CGFloat lift;  // the part of it that the keyboard adds
@property(nonatomic) CGFloat covered;  // by a sheet over it
@property(nonatomic) UIView *cover;
@property(nonatomic) BOOL wide;        // a card in the middle of a wide window
@property(nonatomic) SIMGlassView *plate;     // the glass of a sheet on iOS 26 and later, and
@property(nonatomic) UIView *upper, *lower;    // what cuts its contents to the upper and the lower corners
@property(nonatomic) _UIGrabber *grabber;
@property(nonatomic) dispatch_block_t finish;
@property(nonatomic) dispatch_block_t next;  // a page that the app presents while this one leaves
@property(nonatomic) CGRect firstFrame, lastFrame;
@end
@interface UIPresentationController ()
@property(nonatomic, weak) SIMPresentation *simPresentation;
@property(nonatomic, readwrite) UIViewController *presentingViewController;
@property(nonatomic, weak) UIView *simPresentedView;
@end
@interface UISheetPresentationController ()
@property(nonatomic) BOOL simAnimating;
@end
@interface UIPopoverPresentationController ()
@property(nonatomic, readwrite) UIPopoverArrowDirection arrowDirection;
@end
@interface UIViewController (SIMPresenting)
@property(nonatomic) SIMPresentation *simPresentation;  // of what this controller presents
@property(nonatomic, weak) UIViewController *simPresenter;
@property(nonatomic) UIPresentationController *simController;
@end

@implementation SIMPresentation { NSMutableArray *_homes; CGFloat _lift; UIVisualEffectView *_back; }
- (void)simKeyboardChanged {
  if (self.popover) { if (_busy) _changed = YES; else [self placeBubble]; }
  else if (self.sheet && !_busy) [self settle];
}
// An animator may move the screen behind into its container. After a presentation that covers it, it goes back.
// Otherwise it stays there until the dismissal, as side menus that push the screen away need.
- (BOOL)keepsHomes { return _homes != nil; }
- (void)rememberHomes {
  if (_homes) return;
  _homes = [NSMutableArray new];
  for (UIView *v = _below.view; v.superview && _homes.count < 2; v = v.superview) [_homes addObject:@[ v, v.superview, @([v.superview.subviews indexOfObjectIdenticalTo:v]) ]];
}
- (void)goHome {
  for (NSArray *h in _homes) {
    UIView *v = h[0], *home = h[1];
    if (v.superview != home) { [home insertSubview:v atIndex:(NSInteger)MIN([h[2] unsignedIntegerValue], home.subviews.count)]; v.frame = home.bounds; }
  }
  _homes = nil;
}
- (UISheetPresentationController *)sheet {
  if (_style != UIModalPresentationPageSheet) return nil;
  return [_controller isKindOfClass:[UIPopoverPresentationController class]] ? ((UIPopoverPresentationController *)_controller).adaptiveSheetPresentationController
      : [_controller isKindOfClass:[UISheetPresentationController class]] ? (UISheetPresentationController *)_controller : nil;
}
- (BOOL)alert { return Is(_shown, [UIAlertController class]) && !self.popover; }
- (BOOL)popover { return _style == UIModalPresentationPopover; }
- (BOOL)covers { return _style == UIModalPresentationFullScreen || (_style == UIModalPresentationCustom && _controller.shouldRemovePresentersView); }
- (UIView *)behind { UIView *v = _below.view; return v.superview ?: v; }
- (UIView *)front { return _style == UIModalPresentationCustom ? _controller.presentedView ?: _shown.view : _card; }
// Measured on iOS 18.0: the sheet starts 10 points below the safe area, and the
// screen behind shrinks to the safe area's top with 16 points free at each side.
// iOS 27: a sheet over another one of full height starts 10 points below its top.
- (CGFloat)top { return _stage.window.safeAreaInsets.top + (SIMHasWindowButtons() ? 44 : Glass() && !self.under ? 0 : 10); }  // a narrow window's buttons stay in view
- (SIMPresentation *)under {
  if (!Glass() || _wide || !self.sheet) return nil;
  SIMPresentation *p = _below.simPresenter.simPresentation;
  return p.sheet && p.plate && !p.wide && p.height >= p.full - 0.5 ? p : nil;
}
// The lower one keeps its top, but gets 15 points narrower at each side and darker. `part` goes from 0 to 1.
- (void)setCovered:(CGFloat)part {
  if (part == _covered) return;
  _covered = part;
  if (!_cover) {
    _cover = [UIView new];
    _cover.userInteractionEnabled = NO;
    _cover.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return [UIColor colorWithWhite:0 alpha:t.userInterfaceStyle == UIUserInterfaceStyleDark ? 0.3 : 0.12]; }];
    _cover.alpha = 0;
  }
  if (_cover.superview != _upper) { [UIView performWithoutAnimation:^{ self->_cover.frame = self->_upper.bounds; [self->_upper addSubview:self->_cover]; }]; }
  _cover.alpha = part;
  self.height = _height;
}
- (CGFloat)full { return _wide ? self.cardSize.height : _stage.bounds.size.height - self.top; }
// Measured on an 11-inch iPad with iOS 18.0: a page has the shape of A4 paper, and a form, which is also what a sheet without a wish
// gets, has one size. Heights of a sheet's own make it a page. An app can ask for another size.
- (BOOL)page { return _shown.modalPresentationStyle == UIModalPresentationPageSheet; }
// iOS 27.2: a page as wide as the window is a phone's sheet. In a wider window it is a card in its middle, and with heights of its own it stands on the safe area.
- (BOOL)stands { if (!Glass() || !_wide) return NO; for (UISheetPresentationControllerDetent *d in self.sheet.detents) if (![d.identifier isEqual:UISheetPresentationControllerDetentIdentifierLarge]) return YES; return NO; }
- (CGSize)cardSize {
  CGSize all = _stage.bounds.size, z = _shown.preferredContentSize, most = CGSizeMake(all.width - 40, all.height - 90);
  if (z.height > 0) z.height += SIMBarsAround(_shown);
  if (Glass()) {
    if (z.width > 0 && z.height > 0) return CGSizeMake(MIN(z.width, all.width - 40), MIN(z.height, all.height - 40));
    CGFloat top = _stage.window.safeAreaInsets.top;
    if (self.page) return CGSizeMake(MIN(kGlassPage, all.width), all.height - top - (self.stands ? _stage.window.safeAreaInsets.bottom : top));
    return CGSizeMake(MIN(580, all.width - 40), self.stands ? all.height - top - _stage.window.safeAreaInsets.bottom : MIN(660, all.height - 40));
  }
  if (z.width <= 0 || z.height <= 0) z = self.page ? CGSizeMake(704, 995.5) : CGSizeMake(580, 640);
  return CGSizeMake(MIN(z.width, most.width), MIN(z.height, most.height));
}
- (void)wideHeight:(CGFloat)h low:(CGFloat)low {
  CGSize all = _stage.bounds.size;
  CGFloat w = self.cardSize.width, tall = MAX(h, low), px = 1 / UIScreen.mainScreen.scale,
      y = floor((all.height - self.full) / 2 / px) * px + self.full - tall /* a lower one keeps its bottom edge */, kb = SIMKeyboardHeight();
  if (kb > 0) y = MAX(MIN(y, floor((all.height - kb - tall) / 2 / px) * px), SIMSystemVersion() >= 26 ? 42 : 45);  // in the middle of what is left; where it doesn't fit, it goes on behind the keyboard
  if (self.stands && kb <= 0) y = all.height - _stage.window.safeAreaInsets.bottom - tall;
  CGFloat r = self.sheet.preferredCornerRadius;
  if (r == UISheetPresentationControllerAutomaticDimension) r = Glass() ? 34 : 10;
  _card.frame = CGRectMake(floor((all.width - w) / 2 / px) * px, y + MAX(0, low - h), w, tall);
  _card.layer.cornerRadius = r;
  [_shade around:[UIBezierPath bezierPathWithRoundedRect:_card.bounds cornerRadius:r] in:_card.frame];
  _shade.alpha = MAX(0, MIN(1, h / low));
  if (_plate) { _plate.radius = _plate.bottomRadius = _upper.layer.cornerRadius = _lower.layer.cornerRadius = r; [_plate layoutIfNeeded]; }
  _dim.alpha = [self bright] ? 0 : MAX(0, MIN(1, h / low));
}

#pragma mark Heights of a sheet
// Heights from the bottom of the screen, lowest first, as [height, identifier].
- (NSArray<NSArray *> *)stops {
  CGFloat safe = _wide ? 0 : _stage.window.safeAreaInsets.bottom, px = 1 / UIScreen.mainScreen.scale;
  SIMDetentContext *c = [SIMDetentContext new];
  c.containerTraitCollection = _stage.traitCollection; c.maximumDetentValue = self.full - safe;
  NSMutableArray *a = [NSMutableArray new];
  for (UISheetPresentationControllerDetent *d in self.sheet.detents) {
    CGFloat v = [d resolvedValueInContext:c];
    if (v < 0) continue;
    [a addObject:@[ @(floor(MIN(v, c.maximumDetentValue) / px + 1e-6) * px + safe), d.identifier ]];
  }
  if (!a.count) [a addObject:@[ @(self.full), UISheetPresentationControllerDetentIdentifierLarge ]];
  return [a sortedArrayUsingComparator:^NSComparisonResult(NSArray *x, NSArray *y) { return [x[0] compare:y[0]]; }];
}
- (CGFloat)heightOf:(NSString *)identifier in:(NSArray *)stops {
  for (NSArray *s in stops) if ([s[1] isEqual:identifier]) return [s[0] doubleValue];
  return -1;
}
- (CGFloat)rest { NSArray *s = self.stops; CGFloat h = [self heightOf:self.sheet.selectedDetentIdentifier in:s]; return h >= 0 ? h : [s[0][0] doubleValue]; }
- (BOOL)bright { return _style == UIModalPresentationPageSheet && [self heightOf:self.sheet.largestUndimmedDetentIdentifier in:self.stops] >= _height - _lift - 0.5; }
- (void)setHeight:(CGFloat)h {
  _height = h;
  CGFloat whole = h;
  h -= _lift;  // what the keyboard adds changes nothing behind
  NSArray *stops = self.stops;
  if (_wide) { [self wideHeight:h low:[stops[0][0] doubleValue]]; return; }
  CGFloat low = [stops[0][0] doubleValue], full = self.full, W = _stage.bounds.size.width, H = _stage.bounds.size.height;
  if (!_plate) _card.frame = CGRectMake(0, H - whole, W, MAX(whole, low));
  CGFloat r = self.sheet ? self.sheet.preferredCornerRadius : UISheetPresentationControllerAutomaticDimension;
  if (_plate) [self float:h low:low stops:stops radius:r == UISheetPresentationControllerAutomaticDimension ? 38 : r];
  else _card.layer.cornerRadius = r == UISheetPresentationControllerAutomaticDimension ? 10 : r;
  // Dimmed above the largest height that keeps the screen behind usable.
  CGFloat clear = [self heightOf:self.sheet.largestUndimmedDetentIdentifier in:stops], next = low, from = 0;
  if (clear >= 0) { next = clear; for (NSArray *s in stops) if ([s[0] doubleValue] > clear) { next = [s[0] doubleValue]; break; } from = clear; }
  _dim.alpha = self.under ? 0 : next > from ? MAX(0, MIN(1, (h - from) / (next - from))) : 0;
  // Only a full height sheet makes the screen behind shrink.
  CGFloat before = 0;
  BOOL reaches = NO;
  for (NSArray *s in stops) { CGFloat v = [s[0] doubleValue]; if (v >= full - 0.5) reaches = YES; else before = v; }
  [self shrink:reaches ? MAX(0, MIN(1, (h - before) / (full - before))) : 0];
}
// iOS 27.2 draws a sheet that is not at full height smaller, 8 points from the edges, its lower corners following the screen's.
- (void)float:(CGFloat)h low:(CGFloat)low stops:(NSArray *)stops radius:(CGFloat)r {
  CGFloat full = self.full, W = _stage.bounds.size.width, H = _stage.bounds.size.height, before = -1;
  for (NSArray *s in stops) if ([s[0] doubleValue] < full - 0.5) before = [s[0] doubleValue];
  BOOL reaches = [[stops lastObject][0] doubleValue] >= full - 0.5;
  CGFloat p = before < 0 ? 1 : !reaches ? 0 : MAX(0, MIN(1, (h - before) / (full - before))), k = 1 - 16 * (1 - p) / W, tall = MAX(h + _lift, low);
  _card.bounds = CGRectMake(0, 0, W, tall);
  _card.transform = CGAffineTransformMakeScale(k, k);
  _card.center = CGPointMake(W / 2, H - 8 * (1 - p) - k * (h + _lift) + k * tall / 2);
  if (_covered > 0) {
    CGFloat less = 1 - 30 * _covered / W;
    _card.transform = CGAffineTransformMakeScale(k * less, k * less);
    _card.center = CGPointMake(W / 2, _card.center.y - k * tall * (1 - less) / 2);
  }
  CGFloat bottom = p >= 1 ? 0 : (SIMIsPad() ? 28 : 54) / k * MIN(1, (1 - p) * 4);
  _plate.radius = r; _plate.bottomRadius = bottom;
  _upper.layer.cornerRadius = r; _lower.layer.cornerRadius = bottom;
  [_plate layoutIfNeeded];
  if (p < 1) _plate.hidden = NO;
  [self sheer:p < 1 ? 1 - p : 0 in:_shown];
}
// The system background gives way to the glass. Other colours stay.
- (void)sheer:(CGFloat)s in:(UIViewController *)vc {
  UIView *v = vc.viewIfLoaded;
  if (s == 0 || [v.backgroundColor isEqual:UIColor.systemBackgroundColor]) v.simSheer = s;
  for (UIViewController *c in vc.childViewControllers) [self sheer:s in:c];
}
// At full height nothing of the glass shows, so it need not be drawn.
- (void)rested { if (_plate && !_busy) _plate.hidden = !_wide && (_covered > 0 || CGAffineTransformIsIdentity(_card.transform)); }
- (void)updateBack {
  UIVisualEffect *effect = self.sheet.backgroundEffect;
  [_back removeFromSuperview];
  _back = effect ? [[UIVisualEffectView alloc] initWithEffect:effect] : nil;
  _plate.alpha = effect ? 0 : 1;
  // Lighter than plain glass, in light mode so much that nothing behind it shows.
  _lower.backgroundColor = effect ? nil : Pair(UIColor.whiteColor, [UIColor colorWithWhite:1 alpha:0.135]);
  _back.frame = _lower.bounds;
  _back.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  _back.userInteractionEnabled = NO;
  if (_back) [_lower insertSubview:_back atIndex:0];
}
- (void)updateGrabber {
  BOOL on = self.sheet.prefersGrabberVisible;
  if (on && !_grabber) {
    _grabber = [_UIGrabber new];
    [_grabber addTarget:self action:@selector(grab) forControlEvents:UIControlEventTouchUpInside];
    [_card addSubview:_grabber];
  } else if (!on) { [_grabber removeFromSuperview]; _grabber = nil; }
  _grabber.center = CGPointMake(_card.bounds.size.width / 2, 7.5);
}
- (void)grab {
  NSArray *stops = self.stops;
  if (stops.count < 2 || _busy) return;
  NSUInteger i = 0;
  while (i < stops.count && [stops[i][0] doubleValue] <= _height + 0.5) i++;
  [self settleOn:stops[i % stops.count]];
}
- (void)settleOn:(NSArray *)stop {
  UISheetPresentationController *c = self.sheet;
  BOOL changed = c.selectedDetentIdentifier ? ![c.selectedDetentIdentifier isEqual:stop[1]] : stop != self.stops[0] && ![stop[1] isEqual:self.stops[0][1]];
  c.simAnimating = YES;
  c.selectedDetentIdentifier = stop[1];
  c.simAnimating = NO;
  [self spring:^{ [self settle]; }];
  if (changed && [c.delegate respondsToSelector:@selector(sheetPresentationControllerDidChangeSelectedDetentIdentifier:)]) [c.delegate sheetPresentationControllerDidChangeSelectedDetentIdentifier:c];
}
- (void)spring:(dispatch_block_t)b { [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:1 initialSpringVelocity:0 options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionBeginFromCurrentState animations:b completion:^(BOOL f) { [self rested]; }]; }
// Moves to the chosen height and gives the screen behind its look for it.
- (void)settle {
  // A sheet that is less than full height goes up by the keyboard's, as far as there is room.
  CGFloat rest = self.rest;
  _lift = _wide ? 0 : MAX(0, MIN(self.full - rest, SIMKeyboardHeight()));
  self.height = rest + _lift;
  [self updateGrabber];
  [self lookBehind:YES];
  [_card layoutIfNeeded];
}
- (void)lookBehind:(BOOL)open {
  UIView *v = self.behind;
  BOOL large = open && self.sheet && !_wide && _height - _lift >= self.full - 0.5;
  if (_style == UIModalPresentationPageSheet && ![self stacked] && !Glass()) v.simElevated = large;
  _stage.blocks = open && ![self bright];
  BOOL dims = open && (self.alert || _dim) && ![self bright];
  v.tintAdjustmentMode = dims ? UIViewTintAdjustmentModeDimmed : UIViewTintAdjustmentModeAutomatic;
}

#pragma mark Placing
// Measured on Apple's simulator: springs without bounce, at an angular frequency of 18 for what comes from below, 22 for alerts and 22.5 for action sheets.
- (NSTimeInterval)simTime {
  if (self.alert) return 9.2334 / (((UIAlertController *)_shown).preferredStyle == UIAlertControllerStyleActionSheet ? 22.5 : 22);
  if (self.popover) return 0;
  return _style == UIModalPresentationPageSheet || _shown.modalTransitionStyle == UIModalTransitionStyleCoverVertical ? 9.2334 / 18 : 0;
}
- (void)place:(BOOL)open {
  CGRect b = _stage.bounds;
  if (self.alert) {
    BOOL bottom = ((UIAlertController *)_shown).preferredStyle == UIAlertControllerStyleActionSheet && !Glass();
    _card.frame = b;
    _shown.view.bounds = _card.bounds; _shown.view.center = CGPointMake(b.size.width / 2, b.size.height / 2);  // the window can get another size
    _card.alpha = open || bottom ? 1 : 0;
    CGFloat top = b.size.height, large = Glass() ? 1.15 : self.leaving ? 1 : 1.2;  // on iOS 18 an alert only fades when it goes
    if (bottom && !open) {
      if (!self.leaving) [_shown.view layoutIfNeeded];
      for (UIView *v in _shown.view.subviews) if (!v.hidden) top = MIN(top, v.frame.origin.y);
    }
    _shown.view.transform = open ? CGAffineTransformIdentity : bottom ? CGAffineTransformMakeTranslation(0, b.size.height - top) : CGAffineTransformMakeScale(large, large);
  } else if (self.popover) {
    if (open) [self placeBubble];
    [(_UIPopoverView *)_card setShownPart:open ? 1 : 0];
    if (Glass()) {  // it grows out of its arrow
      _UIPopoverView *v = (id)_card;
      CGSize z = v.bounds.size;
      CGFloat x = v.tip - z.width / 2, y = z.height / 2;
      if (v.arrow == UIPopoverArrowDirectionUp || v.arrow == UIPopoverArrowDirectionUnknown) y = -y;
      else if (v.arrow == UIPopoverArrowDirectionLeft) { x = -z.width / 2; y = v.tip - z.height / 2; }
      else if (v.arrow == UIPopoverArrowDirectionRight) { x = z.width / 2; y = v.tip - z.height / 2; }
      v.transform = open ? CGAffineTransformIdentity : CGAffineTransformMake(0.1, 0, 0, 0.1, x * 0.9, y * 0.9);
    }
  } else if (_style == UIModalPresentationPageSheet) {
    if (open) self.height = self.rest;
    else if (_wide) { CGRect f = _card.frame; f.origin.y = b.size.height; _card.frame = f; _height = 0; }
    else if (_plate) { _card.center = CGPointMake(b.size.width / 2, b.size.height + 30 + _card.bounds.size.height / 2); _height = 0; [self shrink:0]; }
    else { _card.frame = CGRectOffset(CGRectMake(0, 0, _card.bounds.size.width, _card.bounds.size.height), 0, b.size.height); _height = 0; [self shrink:0]; }
  } else {
    UIView *f = self.front;
    CGRect r = _style == UIModalPresentationCustom ? _controller.frameOfPresentedViewInContainerView : b;
    if (_shown.modalTransitionStyle != UIModalTransitionStyleCoverVertical) f.alpha = open ? 1 : 0;
    else if (!open) r.origin.y = b.size.height;
    f.frame = r;
  }
  _dim.frame = b;
  if (_style != UIModalPresentationPageSheet || !open) _dim.alpha = open ? 1 : 0;
}
- (void)shrink:(CGFloat)f {
  UIView *v = self.behind;
  CGFloat w = _stage.bounds.size.width, h = _stage.bounds.size.height, k = 1 - f * 32 / w;
  self.under.covered = f;
  if ([self stacked] || Glass() || _wide) return;
  v.transform = f <= 0 ? CGAffineTransformIdentity : CGAffineTransformConcat(CGAffineTransformMakeScale(k, k), CGAffineTransformMakeTranslation(0, f * _stage.window.safeAreaInsets.top - h * (1 - k) / 2));
  v.layer.cornerRadius = f > 0 ? 10 : 0;
  v.clipsToBounds = f > 0;
}
- (BOOL)stacked { return _below.simPresenter != nil; }  // a sheet over a sheet leaves the lower one in place

- (void)placeBubble {
  UIPopoverPresentationController *c = (id)_controller;
  _UIPopoverView *v = (id)_card;
  UIWindow *w = _stage.window;
  id item = c.sourceItem ?: c.barButtonItem;
  UIView *source = [item isKindOfClass:[UIBarButtonItem class]] ? SIMViewOfBarItem(w, item) : [item isKindOfClass:[UIView class]] ? item : item ? SIMViewOfTab(item) : c.sourceView;
  CGRect from = source ? [source convertRect:item || CGRectIsNull(c.sourceRect) ? source.bounds : c.sourceRect toView:_stage] : CGRectMake(CGRectGetMidX(_stage.bounds), CGRectGetMidY(_stage.bounds), 0, 0);
  if (!Glass() && SIMIsPad() && [item isKindOfClass:[UIBarButtonItem class]] && [source respondsToSelector:@selector(simInk)]) from = [source convertRect:[(id<SIMInk>)source simInk] toView:_stage];
  UIEdgeInsets m = c.popoverLayoutMargins, s = w.safeAreaInsets;
  s.bottom = MAX(s.bottom, SIMKeyboardHeight());
  CGRect room = UIEdgeInsetsInsetRect(_stage.bounds, UIEdgeInsetsMake(MAX(m.top, s.top), MAX(m.left, s.left), MAX(m.bottom, s.bottom), MAX(m.right, s.right)));
  CGSize z = _shown.preferredContentSize;
  if (z.height > 0 && SIMIsPad()) z.height += SIMBarsAround(_shown);
  if (z.width <= 0 || z.height <= 0) z = CGSizeMake(z.width > 0 ? z.width : 320, z.height > 0 ? z.height : 480);
  Class own = c.popoverBackgroundViewClass;
  CGFloat point = own ? [own arrowHeight] : kArrow;
  if (own) {
    UIEdgeInsets i = [own contentViewInsets];
    z.width += i.left + i.right; z.height += i.top + i.bottom;
    if (![v.custom isKindOfClass:own]) v.custom = [[own alloc] initWithFrame:CGRectZero];
  }
  CGFloat space[4] = {CGRectGetMaxY(room) - CGRectGetMaxY(from), CGRectGetMinY(from) - CGRectGetMinY(room), CGRectGetMaxX(room) - CGRectGetMaxX(from), CGRectGetMinX(from) - CGRectGetMinX(room)};
  // On the roomier side above or below; beside only if neither takes it whole. In a wide window beside comes first, except for buttons in bars.
  UIPopoverArrowDirection ok = c.permittedArrowDirections & UIPopoverArrowDirectionAny ?: UIPopoverArrowDirectionAny;
  // On an iPad with iOS 27 it comes out of a bar button and covers it.
  if (Glass() && SIMIsPad() && !own && [item isKindOfClass:[UIBarButtonItem class]]) {
    CGRect all = CGRectInset(_stage.bounds, 10, 10);
    z = CGSizeMake(MIN(z.width, all.size.width), MIN(z.height, CGRectGetMaxY(all) - CGRectGetMinY(from)));
    v.arrow = c.arrowDirection = UIPopoverArrowDirectionUnknown;
    v.fill = c.backgroundColor;
    v.transform = CGAffineTransformIdentity;
    v.frame = CGRectMake(floor(MAX(CGRectGetMinX(all), MIN(CGRectGetMidX(from) - z.width / 2, CGRectGetMaxX(all) - z.width))), CGRectGetMinY(from), z.width, z.height);
    v.tip = CGRectGetMidX(from) - v.frame.origin.x;
    [v setNeedsLayout];
    [v layoutIfNeeded];
    return;
  }
  int side = -1, order[4] = {space[0] > space[1] ? 0 : 1, space[0] > space[1] ? 1 : 0, space[2] >= space[3] ? 2 : 3, space[2] >= space[3] ? 3 : 2};
  if (SIMIsPad()) {
    BOOL bar = [item isKindOfClass:[UIBarButtonItem class]];
    int beside = self->_stage.simRTL ? 3 : 2, wide[4] = {bar ? 0 : beside, 1, bar ? beside : 0, 5 - beside};
    memcpy(order, wide, sizeof order);
  }
  for (int i = 0; i < 4 && side < 0; i++) { int d = order[i]; if ((ok >> d & 1) && space[d] >= (d < 2 ? z.height : z.width) + point) side = d; }
  for (int i = 0; i < 4 && side < 0; i++) if (ok >> order[i] & 1) side = order[i];
  BOOL tall = side < 2;
  z.width = MIN(z.width, tall ? room.size.width : MAX(60, space[side] - point));
  z.height = MIN(z.height, tall ? MAX(60, space[side] - point) : room.size.height);
  CGPoint mid = CGPointMake(CGRectGetMidX(from), CGRectGetMidY(from));
  CGRect r;
  if (tall) r = CGRectMake(floor(MAX(CGRectGetMinX(room), MIN(mid.x - z.width / 2, CGRectGetMaxX(room) - z.width))), side == 0 ? CGRectGetMaxY(from) : CGRectGetMinY(from) - z.height - point, z.width, z.height + point);
  else r = CGRectMake(side == 2 ? CGRectGetMaxX(from) : CGRectGetMinX(from) - z.width - point, floor(MAX(CGRectGetMinY(room), MIN(mid.y - z.height / 2, CGRectGetMaxY(room) - z.height))), z.width + point, z.height);
  v.arrow = c.arrowDirection = 1 << side;
  // On an iPad with iOS 18 the arrow may reach into a corner, which is square then.
  CGFloat edge = 15.5 + (SIMIsPad() && !Glass() ? 0 : Bubble()), along = tall ? z.width : z.height;
  v.tip = MAX(MIN(edge, along / 2), MIN(ceil(tall ? mid.x - r.origin.x : mid.y - r.origin.y), MAX(along - edge, along / 2)));
  v.fill = c.backgroundColor;
  v.transform = CGAffineTransformIdentity;
  v.frame = r;
  if (!Glass()) _shown.view.simBarInsets = own ? UIEdgeInsetsZero : v.room;
  [v setNeedsLayout];
  [v layoutIfNeeded];
}

#pragma mark Leaving by hand
- (id<UIAdaptivePresentationControllerDelegate>)delegate { return _controller.delegate; }
- (BOOL)mayLeave { return !_shown.modalInPresentation && !([self.delegate respondsToSelector:@selector(presentationControllerShouldDismiss:)] && ![self.delegate presentationControllerShouldDismiss:_controller]); }
- (void)refused { if ([self.delegate respondsToSelector:@selector(presentationControllerDidAttemptToDismiss:)]) [self.delegate presentationControllerDidAttemptToDismiss:_controller]; }
- (void)leave {
  if (_busy) return;
  if (![self mayLeave]) { [self refused]; return; }
  id<UIAdaptivePresentationControllerDelegate> d = self.delegate;
  UIPresentationController *c = _controller;
  if ([d respondsToSelector:@selector(presentationControllerWillDismiss:)]) [d presentationControllerWillDismiss:c];
  [_below dismissViewControllerAnimated:YES completion:^{ if ([d respondsToSelector:@selector(presentationControllerDidDismiss:)]) [d presentationControllerDidDismiss:c]; }];
}
- (void)drag:(UIPanGestureRecognizer *)g {
  static CGFloat start;
  if (g.state == UIGestureRecognizerStateBegan) start = _height;
  NSArray<NSArray *> *stops = self.stops;
  CGFloat low = [stops.firstObject[0] doubleValue], high = [stops.lastObject[0] doubleValue], h = start - [g translationInView:nil].y, v = [g velocityInView:nil].y;
  if (h > high) h = high + 20 * (1 - 1 / ((h - high) * 0.55 / 20 + 1));  // it gives a little, then stops
  if (h < low && _shown.modalInPresentation) h = low - (low - h) / 5;
  if (g.state == UIGestureRecognizerStateBegan || g.state == UIGestureRecognizerStateChanged) { self.height = h; return; }
  if (g.state != UIGestureRecognizerStateEnded) { [self spring:^{ [self settle]; }]; return; }
  CGFloat aim = h - v * 0.15;
  if (h < low && (h < low / 2 || v > 700)) {
    if ([self mayLeave]) { [self leave]; return; }
    [self refused];
  }
  NSArray *best = stops[0];
  for (NSArray *s in stops) if (fabs([s[0] doubleValue] - aim) < fabs([best[0] doubleValue] - aim)) best = s;
  [self settleOn:best];
}
- (BOOL)wants:(CGPoint)v over:(UIView *)u {
  if (_busy || fabs(v.y) <= fabs(v.x)) return NO;
  BOOL up = v.y < 0;
  if (up && _height >= [self.stops.lastObject[0] doubleValue] - 0.5) return NO;
  // A scroll view inside goes first unless it is at its top.
  for (; u && u != _card; u = u.superview)
    if ([u isKindOfClass:[UIScrollView class]]) {
      UIScrollView *s = (id)u;
      if (s.contentOffset.y > -s.adjustedContentInset.top + 0.5 || (up && !self.sheet.prefersScrollingExpandsWhenScrolledToEdge)) return NO;
    }
  return YES;
}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g { return [self wants:[_pan velocityInView:nil] over:[_card hitTest:[_pan locationInView:_card] withEvent:nil]]; }

#pragma mark For custom animations
@synthesize animated = _animated;
- (UIView *)containerView { return _stage; }
- (UIModalPresentationStyle)presentationStyle { return _style; }
- (UIViewController *)viewControllerForKey:(NSString *)k {
  BOOL from = [k isEqual:UITransitionContextFromViewControllerKey];
  return !from && ![k isEqual:UITransitionContextToViewControllerKey] ? nil : from == _leaving ? _shown : _below;
}
// The screen behind is only the animator's to move when it goes away.
- (UIView *)viewForKey:(NSString *)k {
  BOOL from = [k isEqual:UITransitionContextFromViewKey];
  if (!from && ![k isEqual:UITransitionContextToViewKey]) return nil;
  return from == _leaving ? self.front : self.covers ? self.behind : nil;
}
- (CGRect)initialFrameForViewController:(UIViewController *)vc { return vc == _shown ? (_leaving ? self.front.frame : CGRectZero) : _stage.bounds; }
- (CGRect)finalFrameForViewController:(UIViewController *)vc { return vc == _shown ? (_leaving ? CGRectZero : _style == UIModalPresentationCustom ? _controller.frameOfPresentedViewInContainerView : _stage.bounds) : _stage.bounds; }
@end

#pragma mark Presentation controllers
@implementation UIPresentationController { SIM_SWIFT_HALF }
- (instancetype)initWithPresentedViewController:(UIViewController *)p presentingViewController:(UIViewController *)b {
  if ((self = [super init])) { _presentedViewController = p; _presentingViewController = b; }
  return self;
}
- (void)viewWillTransitionToSize:(CGSize)s withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)c {}
- (void)willTransitionToTraitCollection:(UITraitCollection *)t withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)c {}
- (CGSize)preferredContentSize { return _presentedViewController.preferredContentSize; }
- (void)preferredContentSizeDidChangeForChildContentContainer:(id<UIContentContainer>)c { [self.containerView setNeedsLayout]; }
- (CGSize)sizeForChildContentContainer:(id<UIContentContainer>)c withParentContainerSize:(CGSize)s { return s; }
- (void)systemLayoutFittingSizeDidChangeForChildContentContainer:(id<UIContentContainer>)c {}
- (UIModalPresentationStyle)presentationStyle { return _presentedViewController.modalPresentationStyle; }
- (UITraitOverrides *)traitOverrides { return self.presentedViewController.traitOverrides; }
- (void)setOverrideTraitCollection:(UITraitCollection *)t {
  _overrideTraitCollection = [t copy];
  [_presentingViewController ?: _presentedViewController setOverrideTraitCollection:t forChildViewController:_presentedViewController];
}
- (UIModalPresentationStyle)adaptivePresentationStyle { return [self adaptivePresentationStyleForTraitCollection:self.traitCollection]; }
- (UIModalPresentationStyle)adaptivePresentationStyleForTraitCollection:(UITraitCollection *)t { return UIModalPresentationNone; }
- (UIView *)containerView { return _simPresentation.stage; }
- (UITraitCollection *)traitCollection { return self.containerView.traitCollection ?: UITraitCollection.currentTraitCollection; }
- (void)traitCollectionDidChange:(UITraitCollection *)t {}
- (void)containerViewWillLayoutSubviews {}
- (void)containerViewDidLayoutSubviews {}
- (UIView *)presentedView { return _presentedViewController.view; }
- (CGRect)frameOfPresentedViewInContainerView {
  SIMPresentation *p = _simPresentation;
  if (p.style == UIModalPresentationCustom || !p.card) return p.stage.bounds;
  // Heights of a sheet may depend on its width, which is known before its first height is.
  if (p.sheet && CGRectIsEmpty(p.card.frame)) return CGRectMake(0, 0, p.wide ? p.cardSize.width : p.stage.bounds.size.width, p.full);
  return p.card.frame;
}
- (BOOL)shouldPresentInFullscreen { return YES; }
- (BOOL)shouldRemovePresentersView { return NO; }
- (void)presentationTransitionWillBegin {}
- (void)presentationTransitionDidEnd:(BOOL)f {}
- (void)dismissalTransitionWillBegin {}
- (void)dismissalTransitionDidEnd:(BOOL)f {}
@end
@implementation UISheetPresentationController
@dynamic delegate;
- (instancetype)initWithPresentedViewController:(UIViewController *)p presentingViewController:(UIViewController *)b {
  if ((self = [super initWithPresentedViewController:p presentingViewController:b])) {
    _detents = @[ [UISheetPresentationControllerDetent largeDetent] ];
    _preferredCornerRadius = UISheetPresentationControllerAutomaticDimension;
    _prefersScrollingExpandsWhenScrolledToEdge = YES;
  }
  return self;
}
- (void)simChanged {
  SIMPresentation *p = self.simPresentation;
  if (p.stage && p.busy) p.changed = YES;  // done once the sheet has arrived
  if (_simAnimating || !p.stage || p.busy) return;
  [p settle];
}
- (void)setDetents:(NSArray *)d { _detents = [d copy]; [self simChanged]; }
- (void)setSelectedDetentIdentifier:(NSString *)i { _selectedDetentIdentifier = [i copy]; [self simChanged]; }
- (void)setLargestUndimmedDetentIdentifier:(NSString *)i { _largestUndimmedDetentIdentifier = [i copy]; [self simChanged]; }
- (void)setPrefersGrabberVisible:(BOOL)v { _prefersGrabberVisible = v; [self simChanged]; }
- (void)setPreferredCornerRadius:(CGFloat)r { _preferredCornerRadius = r; [self simChanged]; }
- (void)invalidateDetents { [self simChanged]; }
- (void)setBackgroundEffect:(UIVisualEffect *)e { _backgroundEffect = [e copy]; SIMPresentation *p = self.simPresentation; if (p.plate) [p updateBack]; }
- (void)animateChanges:(void (NS_NOESCAPE ^)(void))changes {
  _simAnimating = YES;
  changes();
  _simAnimating = NO;
  SIMPresentation *p = self.simPresentation;
  if (p.stage && !p.busy) [p spring:^{ [self simChanged]; }];
}
@end
@implementation UIPopoverPresentationController
@dynamic delegate;
- (instancetype)initWithPresentedViewController:(UIViewController *)p presentingViewController:(UIViewController *)b {
  if ((self = [super initWithPresentedViewController:p presentingViewController:b])) {
    _permittedArrowDirections = UIPopoverArrowDirectionAny; _arrowDirection = UIPopoverArrowDirectionUnknown;
    _sourceRect = CGRectNull; _popoverLayoutMargins = UIEdgeInsetsMake(10, 10, 10, 10);
    _adaptiveSheetPresentationController = [[UISheetPresentationController alloc] initWithPresentedViewController:p presentingViewController:b];
  }
  return self;
}
- (UIModalPresentationStyle)adaptivePresentationStyleForTraitCollection:(UITraitCollection *)t { return UIModalPresentationFormSheet; }
@end

@implementation UIViewController (SIMPresenting)
- (SIMPresentation *)simPresentation { return objc_getAssociatedObject(self, @selector(simPresentation)); }
- (void)setSimPresentation:(SIMPresentation *)p { objc_setAssociatedObject(self, @selector(simPresentation), p, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
// Not retained: cleared when the presentation ends.
- (UIViewController *)simPresenter { return objc_getAssociatedObject(self, @selector(simPresenter)); }
- (void)setSimPresenter:(UIViewController *)p { objc_setAssociatedObject(self, @selector(simPresenter), p, OBJC_ASSOCIATION_ASSIGN); }
- (UIPresentationController *)simController { return objc_getAssociatedObject(self, @selector(simController)); }
- (void)setSimController:(UIPresentationController *)c { objc_setAssociatedObject(self, @selector(simController), c, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (UIViewController *)simRoot { UIViewController *r = self; while (r.parentViewController) r = r.parentViewController; return r; }
@end

@implementation UIViewController (UIPresentationController)
- (id<UIViewControllerTransitioningDelegate>)transitioningDelegate { return ((id (^)(void))objc_getAssociatedObject(self, @selector(transitioningDelegate)) ?: ^id { return nil; })(); }
- (void)setTransitioningDelegate:(id<UIViewControllerTransitioningDelegate>)d {
  __weak id weak = d;
  objc_setAssociatedObject(self, @selector(transitioningDelegate), d ? ^id { return weak; } : nil, OBJC_ASSOCIATION_COPY_NONATOMIC);
}
- (UIPresentationController *)presentationController {
  UIViewController *top = self.simRoot;
  if (top != self && top.simPresenter) return top.presentationController;
  UIModalPresentationStyle s = self.modalPresentationStyle;
  BOOL sheet = Is(self, [UIAlertController class]) && ((UIAlertController *)self).preferredStyle == UIAlertControllerStyleActionSheet;
  Class c = s == UIModalPresentationPopover || sheet ? [UIPopoverPresentationController class]
      : Is(self, [UIAlertController class]) ? [UIPresentationController class]
      : s == UIModalPresentationAutomatic || s == UIModalPresentationPageSheet || s == UIModalPresentationFormSheet ? [UISheetPresentationController class] : [UIPresentationController class];
  if (s == UIModalPresentationCustom && [self.simController isKindOfClass:c]) return self.simController;
  if ([self.simController class] == c || (self.simController && self.simPresenter)) return self.simController;
  UIPresentationController *p = nil;
  if (s == UIModalPresentationCustom && [self.transitioningDelegate respondsToSelector:@selector(presentationControllerForPresentedViewController:presentingViewController:sourceViewController:)])
    p = [self.transitioningDelegate presentationControllerForPresentedViewController:self presentingViewController:self.simPresenter sourceViewController:self.simPresenter ?: self];
  return self.simController = p ?: [[c alloc] initWithPresentedViewController:self presentingViewController:self.simPresenter];
}
- (UISheetPresentationController *)sheetPresentationController { UIPresentationController *c = self.presentationController; return [c isKindOfClass:[UISheetPresentationController class]] ? (id)c : nil; }
- (UIPopoverPresentationController *)popoverPresentationController { UIPresentationController *c = self.presentationController; return [c isKindOfClass:[UIPopoverPresentationController class]] ? (id)c : nil; }
- (id<UIViewControllerTransitionCoordinator>)transitionCoordinator { SIMTransitionCoordinator *c = SIMTransitionCoordinator.current; return [c concerns:self] ? c : nil; }
@end

static UIModalPresentationStyle Resolve(UIViewController *vc, UIPresentationController *c, UITraitCollection *t) {
  if (Is(vc, [UIAlertController class])) return ((UIAlertController *)vc).simInPopover ? UIModalPresentationPopover : UIModalPresentationOverFullScreen;
  UIModalPresentationStyle s = vc.modalPresentationStyle, a = UIModalPresentationNone;
  if (s == UIModalPresentationAutomatic && [SIMZoom zoomFor:vc]) return UIModalPresentationFullScreen;
  id<UIAdaptivePresentationControllerDelegate> d = c.delegate;
  BOOL wide = t.horizontalSizeClass == UIUserInterfaceSizeClassRegular && t.verticalSizeClass == UIUserInterfaceSizeClassRegular;  // nothing has to adapt
  if (s == UIModalPresentationPopover && !wide) a = UIModalPresentationPageSheet;
  if ((s != UIModalPresentationCustom || d) && !wide) {
    if ([d respondsToSelector:@selector(adaptivePresentationStyleForPresentationController:traitCollection:)]) a = [d adaptivePresentationStyleForPresentationController:c traitCollection:t];
    else if ([d respondsToSelector:@selector(adaptivePresentationStyleForPresentationController:)]) a = [d adaptivePresentationStyleForPresentationController:c];
  }
  if (a != UIModalPresentationNone) s = a;
  switch (s) {
    case UIModalPresentationFullScreen: case UIModalPresentationCurrentContext: return UIModalPresentationFullScreen;
    case UIModalPresentationOverFullScreen: case UIModalPresentationOverCurrentContext: return UIModalPresentationOverFullScreen;
    case UIModalPresentationCustom: case UIModalPresentationPopover: return s;
    default: return UIModalPresentationPageSheet;
  }
}

// Whether a sheet is a card in the middle of the window.
static BOOL IsCard(UIViewController *vc, UIModalPresentationStyle s, UIWindow *w) {
  return s == UIModalPresentationPageSheet && SIMIsPad() && !(Glass() && vc.modalPresentationStyle == UIModalPresentationPageSheet && vc.preferredContentSize.height <= 0 && w.bounds.size.width <= kGlassPage);
}
extern BOOL SIMAppearsQuietly;
/// Before the window gets another size: a page behind a sheet of iOS 18 is not shrunk while its frame changes.
void SIMUnshrink(UIViewController *below) { for (SIMPresentation *p = below.simPresentation; p; p = p.shown.simPresentation) if (p.sheet) [p shrink:0]; }
void SIMAdaptPresentations(UIViewController *below) {
  SIMPresentation *p = below.simPresentation;
  UIWindow *w = below.viewIfLoaded.window;
  if (!p || !w || p.busy) return;
  UIViewController *vc = p.controller.presentedViewController;
  UIModalPresentationStyle style = vc.modalPresentationStyle == UIModalPresentationCustom ? p.style : Resolve(vc, p.controller, w.traitCollection);
  if (style == p.style && IsCard(vc, style, w) == p.wide) { SIMAdaptPresentations(p.shown); return; }
  NSMutableArray<UIViewController *> *all = [NSMutableArray new];
  for (UIViewController *v = below; v.simPresentation; v = v.simPresentation.shown) [all addObject:v.simPresentation.controller.presentedViewController];
  SIMAppearsQuietly = YES;
  BOOL popover = p.popover;
  [below dismissViewControllerAnimated:NO completion:nil];
  if (popover) vc.view.alpha = 1;
  if (Is(vc, [UIAlertController class])) vc.view = nil;  // choices have another look in each form
  UIViewController *from = below;
  for (UIViewController *v in all) { [from presentViewController:v animated:NO completion:nil]; from = from.simPresentation.shown ?: v; }
  SIMAppearsQuietly = NO;
}

@implementation UIViewController (UIViewControllerPresentation)
- (UIViewController *)presentedViewController {
  for (UIViewController *v = self; v; v = v.parentViewController) if (v.simPresentation) return v.simPresentation.shown;
  return nil;
}
- (UIViewController *)presentingViewController { return self.simRoot.simPresenter; }
// iOS presents only when the app's own code has returned. Until then an app may still say where a popover points.
static __weak UIViewController *SIMWaited;
- (void)presentViewController:(UIViewController *)vc animated:(BOOL)a completion:(void (^)(void))done {
  UIViewController *root = self.simRoot;
  UIWindow *w = root.viewIfLoaded.window;
  SIMPresentation *old = root.simPresentation;
  if (w && old.leaving && !old.next) { old.next = ^{ [self presentViewController:vc animated:a completion:done]; }; return; }
  if (!w || old) {
    NSLog(@"Attempt to present %@ on %@ %@", vc, self, w ? @"which is already presenting something" : @"whose view is not in the window hierarchy");
    return;
  }
  if (vc.parentViewController || vc.simPresenter) [NSException raise:NSInvalidArgumentException format:@"Application tried to present modally a view controller that is already being presented or has a parent (%@)", vc];
  id<UIViewControllerTransitioningDelegate> t = vc.transitioningDelegate;
  UIPresentationController *c = nil;
  if (vc.modalPresentationStyle == UIModalPresentationCustom && [t respondsToSelector:@selector(presentationControllerForPresentedViewController:presentingViewController:sourceViewController:)] && !vc.simController)
    vc.simController = [t presentationControllerForPresentedViewController:vc presentingViewController:root sourceViewController:self];
  c = vc.presentationController;
  c.presentingViewController = root;
  if (Resolve(vc, c, w.traitCollection) != UIModalPresentationPopover) [w endEditingForPresentation];  // beside a popover the keyboard stays
  BOOL choices = Is(vc, [UIAlertController class]) && ((UIAlertController *)vc).preferredStyle == UIAlertControllerStyleActionSheet, asked = NO;
  if (SIMIsPad() && (choices || Resolve(vc, c, w.traitCollection) == UIModalPresentationPopover) && !SIMHasSource(vc.popoverPresentationController)) {
    if (SIMWaited != vc) {
      dispatch_async(dispatch_get_main_queue(), ^{ SIMWaited = vc; [self presentViewController:vc animated:a completion:done]; SIMWaited = nil; });
      return;
    }
    if ((asked = [c.delegate respondsToSelector:@selector(prepareForPopoverPresentation:)])) [(id)c.delegate prepareForPopoverPresentation:(id)c];
    // On an iPad this is a mistake that stops the app, so it must not go unnoticed here. On iOS 27 choices are in the middle instead.
    if (!SIMHasSource(vc.popoverPresentationController) && !(choices && Glass()))
      [NSException raise:NSGenericException format:@"%@ is presented as a popover, but nothing says where. On an iPad, set the sourceItem, the barButtonItem or the sourceView of its popoverPresentationController.", vc];
  }
  SIMPresentation *p = [SIMPresentation new];
  p.below = root; p.controller = c;
  p.style = Resolve(vc, c, w.traitCollection);
  BOOL alert = Is(vc, [UIAlertController class]) && p.style != UIModalPresentationPopover;
  p.wide = IsCard(vc, p.style, w);
  if (!alert && vc.modalPresentationStyle != UIModalPresentationCustom && p.style != UIModalPresentationPopover && [c.delegate respondsToSelector:@selector(presentationController:viewControllerForAdaptivePresentationStyle:)])
    vc = [c.delegate presentationController:c viewControllerForAdaptivePresentationStyle:p.style] ?: vc;
  p.shown = vc;
  if (p.popover) SIMFollowKeyboard(p);
  if (p.popover && !asked && [c.delegate respondsToSelector:@selector(prepareForPopoverPresentation:)]) [(id)c.delegate prepareForPopoverPresentation:(id)c];
  c.simPresentation = p;
  if (p.sheet != c) { p.sheet.simPresentation = p; p.sheet.presentingViewController = root; }
  BOOL adapted = !alert && vc.modalPresentationStyle == UIModalPresentationPopover && !p.popover;
  if (adapted && p.sheet && p.sheet != c && [c.delegate respondsToSelector:@selector(presentationController:prepareAdaptivePresentationController:)]) [c.delegate presentationController:c prepareAdaptivePresentationController:p.sheet];
  root.simPresentation = p;
  vc.simPresenter = root;
  UIViewAutoresizing fill = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  __weak SIMPresentation *weak = p;
  p.stage = [[SIMStage alloc] initWithFrame:w.bounds];
  p.stage.controller = c;
  p.stage.autoresizingMask = fill;
  BOOL sheet = p.style == UIModalPresentationPageSheet, custom = p.style == UIModalPresentationCustom;
  if (alert || sheet || p.popover) {
    p.dim = [UIDimmingView new];
    p.dim.autoresizingMask = fill;
    if (!p.popover) p.dim.backgroundColor = Pair([UIColor colorWithWhite:0 alpha:alert || Glass() || p.wide ? 0.2 : 0.12], [UIColor colorWithWhite:0 alpha:alert || Glass() || p.wide ? 0.48 : 0.28]);
    if (!alert) { p.dim.accessibilityIdentifier = @"PopoverDismissRegion"; p.dim.accessibilityLabel = @"dismiss popup"; }
    [p.stage addSubview:p.dim];
    __weak UIViewController *shown = vc;
    p.dim.tapped = Is(vc, [UIAlertController class]) ? ^{ [(UIAlertController *)shown simTappedOutside]; } : ^{ [weak leave]; };
    p.stage.passes = ^BOOL(CGPoint at, UIView *hit) {
      if (hit && hit != weak.dim && hit != weak.stage) return NO;
      if (weak.bright) return YES;
      if (weak.popover) for (UIView *v in ((UIPopoverPresentationController *)weak.controller).passthroughViews) if ([v pointInside:[v convertPoint:at fromView:weak.stage] withEvent:nil]) return YES;
      return NO;
    };
  }
  if (!custom) {
    p.card = alert ? [SIMPassThrough new] : p.popover ? [_UIPopoverView new] : [UIDropShadowView new];
    p.card.simElevated = sheet;
    if (p.wide && !p.stands) { [p.stage addSubview:p.shade = [SIMPanelShadow new]]; if (Glass()) [p.shade green]; else p.shade.strength = 0.63; }
    [p.stage addSubview:p.card];
  }
  if (sheet) {
    SIMFollowKeyboard(p);
    p.card.layer.cornerCurve = kCACornerCurveContinuous;
    if (!p.wide) p.card.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    if (p.wide && !p.page) [SIMOverridesOf(p.card, YES) simSetValue:@(UIUserInterfaceSizeClassCompact) forTrait:@"horizontalSizeClass"];
    // Only a card of iOS 27 without heights of its own is no glass.
    BOOL plate = Glass() && (!p.wide || p.stands);
    p.card.clipsToBounds = !plate;
    if (plate) {
      p.plate = [[SIMGlassView alloc] initWithKind:SR_GLASS_FROSTED];
      p.upper = [UIView new]; p.lower = [UIView new];
      for (UIView *v in @[ p.plate, p.upper, p.lower ]) { v.frame = p.card.bounds; v.autoresizingMask = fill; }
      for (UIView *v in @[ p.upper, p.lower ]) { v.clipsToBounds = YES; v.layer.cornerCurve = kCACornerCurveContinuous; }
      p.upper.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
      p.lower.layer.maskedCorners = kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
      [p.card addSubview:p.plate]; [p.card addSubview:p.upper]; [p.upper addSubview:p.lower];
      [p updateBack];
    }
    p.pan = [[UIPanGestureRecognizer alloc] initWithTarget:p action:@selector(drag:)];
    p.pan.delegate = p;
    [p.card addGestureRecognizer:p.pan];
    ((UIDropShadowView *)p.card).simWants = ^BOOL(UIScrollView *s, CGPoint v) { return [weak wants:v over:s]; };
  }
  BOOL covers = p.covers;
  a = a && UIView.areAnimationsEnabled;
  p.animated = a;
  id<UIViewControllerAnimatedTransitioning> animator = nil;
  if (a && !alert && !sheet && !p.popover && [t respondsToSelector:@selector(animationControllerForPresentedController:presentingController:sourceController:)])
    animator = [t animationControllerForPresentedController:vc presentingController:root sourceController:self];
  SIMZoom *zoom = animator || !a || alert || sheet || p.popover ? nil : [SIMZoom zoomFor:vc];
  animator = animator ?: zoom;
  NSTimeInterval time = animator ? [animator transitionDuration:p] : p.simTime ?: p.popover ? 0.25 : 0.4;
  SIMTransitionCoordinator *k = [SIMTransitionCoordinator beginIn:p.stage from:root to:vc animated:a duration:time];
  k.presentationStyle = p.style;
  if (!alert && [c.delegate respondsToSelector:@selector(presentationController:willPresentWithAdaptiveStyle:transitionCoordinator:)])
    [c.delegate presentationController:c willPresentWithAdaptiveStyle:adapted ? p.style : UIModalPresentationNone transitionCoordinator:a ? k : nil];
  [UIView performWithoutAnimation:^{
    [w addSubview:p.stage];
    vc.simInTransition = YES;
    if (covers) root.simInTransition = YES;
    if (sheet) { p.height = p.rest; [p shrink:0]; p.dim.alpha = 0; [p updateGrabber]; }
    else if (!p.popover) p.card.frame = p.stage.bounds;
    UIView *v = vc.view;
    if (p.popover) { [p placeBubble]; ((_UIPopoverView *)p.card).content = v; }
    // A page from a storyboard still has the size it was designed in, and presentation controllers such as BottomPopup's read the width from it.
    if (custom && vc.storyboard) v.frame = p.stage.bounds;
    v.frame = custom ? c.frameOfPresentedViewInContainerView : p.card.bounds;
    if (!alert && !custom) v.autoresizingMask = fill;
    if (covers) [root simBeginDisappear:a];
    vc.beingPresented = YES;
    [vc simBeginAppear:a];
    [c presentationTransitionWillBegin];
    if (!custom) { if (!p.popover) [p.lower ?: p.card insertSubview:v atIndex:0]; }
    else if (!animator) [p.stage addSubview:p.front];
    if (custom) p.front.frame = c.frameOfPresentedViewInContainerView;
    [p.stage layoutIfNeeded];
    // Only now the content has its size and its safe area, and heights that an app works out from them are right.
    if (sheet && fabs(p.rest - p.height) > 0.01) { p.height = p.rest; [p.stage layoutIfNeeded]; }
    if (!animator) [p place:NO];
  }];
  p.busy = YES;
  void (^show)(void) = ^{ if (!animator) [p place:YES]; [p lookBehind:YES]; [k run]; };
  void (^end)(BOOL) = ^(BOOL f) {
    if (!p.busy) return;
    if (covers || p.transitionWasCancelled) [p goHome];
    p.busy = NO;
    if (p.transitionWasCancelled) {
      vc.simInTransition = root.simInTransition = NO;
      [vc simBeginDisappear:a]; [vc simEndDisappear];
      if (covers) { [root simBeginAppear:a]; [root simEndAppear]; }
      [p lookBehind:NO];
      [c presentationTransitionDidEnd:NO];
      [p.stage removeFromSuperview];
      [vc.view removeFromSuperview];
      vc.simPresenter = nil; vc.simController = nil;
      c.simPresentation = nil; root.simPresentation = nil;
      if ([animator respondsToSelector:@selector(animationEnded:)]) [animator animationEnded:NO];
      [k end];
      if (done) done();
      return;
    }
    [p rested];
    p.stage.turned = ^{ if (!weak.leaving) [UIView performWithoutAnimation:^{ [weak place:YES]; [weak lookBehind:YES]; [weak rested]; }]; };
    vc.simInTransition = root.simInTransition = NO;
    if (covers) { [root simEndDisappear]; p.behind.hidden = YES; }
    [vc simEndAppear];
    if ([animator respondsToSelector:@selector(animationEnded:)]) [animator animationEnded:f];
    [c presentationTransitionDidEnd:YES];
    [k end];
    if (p.changed && p.sheet && fabs(p.rest - (p.height - p.lift)) > 0.01) [p spring:^{ [p settle]; }];
    if (p.changed && p.popover) [p placeBubble];
    p.changed = NO;
    if (done) done();
    SIMTurnIfNeeded();
    dispatch_block_t next = p.finish;
    p.finish = nil;
    if (next) next();
  };
  if (animator) {
    p.complete = end;
    p.simAnimator = animator; p.simCoordinator = k;
    p.simInteractor = [t respondsToSelector:@selector(interactionControllerForPresentation:)] ? [t interactionControllerForPresentation:animator] : nil;
    [p rememberHomes];
    [p simStart:time alongside:show];
  } else if (!a) [UIView performWithoutAnimation:^{ show(); end(YES); }];
  else if (p.simTime) [UIView animateWithDuration:time delay:0 usingSpringWithDamping:1 initialSpringVelocity:0 options:0 animations:show completion:end];
  else [UIView animateWithDuration:time animations:show completion:end];
}
- (void)presentModalViewController:(UIViewController *)c animated:(BOOL)a { [self presentViewController:c animated:a completion:nil]; }
- (void)dismissModalViewControllerAnimated:(BOOL)a { [self dismissViewControllerAnimated:a completion:nil]; }
- (void)dismissViewControllerAnimated:(BOOL)a completion:(void (^)(void))done {
  // Whoever presents something dismisses that; otherwise ask to be dismissed.
  UIViewController *root = self.simRoot;
  // Inside SwiftUI, a sheet that SwiftUI presented is what goes away
  if (!root.simPresentation)
    for (UIViewController *c = self; c; c = c.parentViewController) {
      BOOL (^outside)(void) = objc_getAssociatedObject(c, sel_registerName("simDismissOutside"));
      if (outside && outside()) { if (done) dispatch_async(dispatch_get_main_queue(), done); return; }
    }
  if (!root.simPresentation) root = root.simPresenter;
  SIMPresentation *p = root.simPresentation;
  if (!p) return;
  if (p.busy) { p.finish = ^{ [root dismissViewControllerAnimated:a completion:done]; }; return; }
  if (p.shown.simPresentation) [p.shown dismissViewControllerAnimated:NO completion:nil];
  UIViewController *vc = p.shown;
  UIPresentationController *c = p.controller;
  BOOL covers = p.covers, alert = p.alert;
  a = a && UIView.areAnimationsEnabled;
  p.busy = p.leaving = YES;
  p.animated = a;
  p.stage.userInteractionEnabled = NO;
  vc.simInTransition = YES;
  UIResponder *typing = UIApplication.sharedApplication.simFirstResponder;
  if (!p.popover || ([typing isKindOfClass:UIView.class] && [(UIView *)typing isDescendantOfView:vc.view])) [vc.view.window endEditingForPresentation];
  if (covers) { p.behind.hidden = NO; root.simInTransition = YES; }
  id<UIViewControllerTransitioningDelegate> t = vc.transitioningDelegate;
  id<UIViewControllerAnimatedTransitioning> animator = nil;
  if (a && !alert && p.style != UIModalPresentationPageSheet && !p.popover && [t respondsToSelector:@selector(animationControllerForDismissedController:)]) animator = [t animationControllerForDismissedController:vc];
  SIMZoom *zoom = animator || !a || alert || p.style == UIModalPresentationPageSheet || p.popover ? nil : [SIMZoom zoomFor:vc];
  animator = animator ?: zoom;
  NSTimeInterval time = animator ? [animator transitionDuration:p] : p.simTime ?: p.popover ? 0.2 : 0.35;
  SIMTransitionCoordinator *k = [SIMTransitionCoordinator beginIn:p.stage from:vc to:root animated:a duration:time];
  k.presentationStyle = p.style;
  vc.beingDismissed = YES;
  [vc simBeginDisappear:a];
  if (covers) [root simBeginAppear:a];
  [c dismissalTransitionWillBegin];
  void (^hide)(void) = ^{ if (!animator) [p place:NO]; [p lookBehind:NO]; [k run]; };
  BOOL kept = p.keepsHomes;
  void (^end)(BOOL) = ^(BOOL f) {
    if (!p.leaving) return;
    if (!kept || !p.transitionWasCancelled) [p goHome];
    p.leaving = NO;
    if (p.transitionWasCancelled) {
      p.busy = NO;
      p.stage.userInteractionEnabled = YES;
      vc.simInTransition = root.simInTransition = NO;
      if (covers) { [root simBeginDisappear:a]; [root simEndDisappear]; p.behind.hidden = YES; }
      [vc simBeginAppear:a]; [vc simEndAppear];
      [p lookBehind:YES];
      [c dismissalTransitionDidEnd:NO];
      if ([animator respondsToSelector:@selector(animationEnded:)]) [animator animationEnded:NO];
      [k end];
      if (done) done();
      return;
    }
    [c dismissalTransitionDidEnd:YES];
    root.simPresentation = nil; root.simInTransition = NO;  // what runs as the page's views leave, such as SwiftUI's onDisappear, may present the next page
    [p.stage removeFromSuperview];
    if (p.popover) {
      vc.view.layer.mask = nil; vc.view.simBarInsets = UIEdgeInsetsZero;
      if ([vc isKindOfClass:UIAlertController.class]) { vc.view.clipsToBounds = NO; vc.view.layer.cornerRadius = 0; }
    }
    [vc.view removeFromSuperview];
    vc.view.transform = CGAffineTransformIdentity;
    vc.view.alpha = p.alert || p.popover || vc.modalTransitionStyle == UIModalTransitionStyleCoverVertical ? vc.view.alpha : 1;
    vc.simPresenter = nil;
    if (vc.modalPresentationStyle == UIModalPresentationCustom) vc.simController = nil;
    c.simPresentation = nil;
    vc.simInTransition = NO;
    [vc simEndDisappear];
    if (covers) [root simEndAppear];
    if ([animator respondsToSelector:@selector(animationEnded:)]) [animator animationEnded:f];
    [k end];
    if (done) done();
    if (p.next) p.next();
    p.next = nil;
    SIMTurnIfNeeded();
  };
  if (animator) {
    [p simReset];
    p.complete = end;
    p.simAnimator = animator; p.simCoordinator = k;
    p.simInteractor = [t respondsToSelector:@selector(interactionControllerForDismissal:)] ? [t interactionControllerForDismissal:animator] : zoom.interactor;
    [p rememberHomes];
    [p simStart:time alongside:hide];
  } else if (a && p.simTime) [UIView animateWithDuration:time delay:0 usingSpringWithDamping:1 initialSpringVelocity:0 options:0 animations:hide completion:end];
  else if (a) [UIView animateWithDuration:time animations:hide completion:end];
  else [UIView performWithoutAnimation:^{ hide(); end(YES); }];
}
@end
