#import "UIKitPrivate.h"
#import <objc/runtime.h>

const CGFloat UIViewNoIntrinsicMetric = -1;
static BOOL gAnimationsEnabled = YES;

@implementation UIView {
  NSMutableArray<UIView *> *_subviews;
  __weak UIView *_superview;
  __weak UIWindow *_window;
  NSMutableArray<UIGestureRecognizer *> *_recognizers;
  UIColor *_tint;
  UIUserInterfaceStyle _style;  // in effect when last checked
}
+ (Class)layerClass { return [CALayer class]; }
- (instancetype)init { return [self initWithFrame:CGRectZero]; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super init])) {
    _layer = [[[self class] layerClass] new];
    _layer.delegate = self;
    _layer.contentsScale = UIScreen.mainScreen.scale;
    _subviews = [NSMutableArray new];
    _style = SIMSystemStyle();
    _userInteractionEnabled = YES;
    _autoresizesSubviews = YES;
    _opaque = YES;
    _layoutMargins = UIEdgeInsetsMake(8, 8, 8, 8);
    self.frame = f;
    if ([self simDraws]) [_layer setNeedsDisplay];
  }
  return self;
}
- (void)dealloc {
  _layer.delegate = nil;
  [_layer removeFromSuperlayer];
}
- (NSString *)description {
  return [NSString stringWithFormat:@"<%@: %p; frame = %@>", NSStringFromClass([self class]), self, NSStringFromCGRect(self.frame)];
}

#pragma mark Geometry
- (CGRect)frame { return _layer.frame; }
- (void)setFrame:(CGRect)f { [self simResize:^{ self->_layer.frame = f; }]; }
- (CGRect)bounds { return _layer.bounds; }
- (void)setBounds:(CGRect)b { [self simResize:^{ self->_layer.bounds = b; }]; }
- (CGPoint)center { return _layer.position; }
- (void)setCenter:(CGPoint)c { _layer.position = c; }
- (CGAffineTransform)transform { return _layer.affineTransform; }
- (void)setTransform:(CGAffineTransform)t { _layer.affineTransform = t; }
- (void)simResize:(void (NS_NOESCAPE ^)(void))change {
  CGSize old = _layer.bounds.size;
  change();
  CGSize now = _layer.bounds.size;
  SIMLayoutState *s = _simLayoutIfLoaded;
  if (s && (!_superview || (s->_translates && s->_used))) [self simMarkLayoutDirty];
  if (CGSizeEqualToSize(old, now)) return;
  if (_autoresizesSubviews) for (UIView *v in [_subviews copy]) [v simAutoresizeFrom:old to:now];
  if (_contentMode == UIViewContentModeRedraw || self.simRedrawsOnResize) [self setNeedsDisplay];
  [self setNeedsLayout];
}
// Shares the change among the flexible parts, in proportion to their size.
static void Autoresize(CGFloat *pos, CGFloat *len, CGFloat old, CGFloat now, BOOL flexBefore, BOOL flexLen, BOOL flexAfter) {
  CGFloat before = *pos, after = old - *pos - *len, delta = now - old;
  int n = flexBefore + flexLen + flexAfter;
  if (!n) return;
  CGFloat total = (flexBefore ? before : 0) + (flexLen ? *len : 0) + (flexAfter ? after : 0);
  CGFloat b = total > 0 ? before / total : 1.0 / n, l = total > 0 ? *len / total : 1.0 / n;
  if (flexBefore) *pos += delta * b;
  if (flexLen) *len = MAX(0, *len + delta * l);
}
- (void)simAutoresizeFrom:(CGSize)old to:(CGSize)now {
  UIViewAutoresizing m = _autoresizingMask;
  if (m == UIViewAutoresizingNone) return;
  CGRect f = self.frame;
  Autoresize(&f.origin.x, &f.size.width, old.width, now.width, (m & UIViewAutoresizingFlexibleLeftMargin) != 0,
             (m & UIViewAutoresizingFlexibleWidth) != 0, (m & UIViewAutoresizingFlexibleRightMargin) != 0);
  Autoresize(&f.origin.y, &f.size.height, old.height, now.height, (m & UIViewAutoresizingFlexibleTopMargin) != 0,
             (m & UIViewAutoresizingFlexibleHeight) != 0, (m & UIViewAutoresizingFlexibleBottomMargin) != 0);
  self.frame = f;
}
- (UIEdgeInsets)safeAreaInsets {
  UIWindow *w = self.window;
  if (!w) return UIEdgeInsetsZero;
  UIEdgeInsets s = SIMScreenSafeArea();
  if ((UIView *)w != self) {
    CGRect f = [self convertRect:self.bounds toView:w], b = w.bounds;
    s.top = MAX(0, s.top - CGRectGetMinY(f));
    s.left = MAX(0, s.left - CGRectGetMinX(f));
    s.bottom = MAX(0, s.bottom - (CGRectGetMaxY(b) - CGRectGetMaxY(f)));
    s.right = MAX(0, s.right - (CGRectGetMaxX(b) - CGRectGetMaxX(f)));
  }
  UIEdgeInsets a = self.simViewController.additionalSafeAreaInsets;
  return UIEdgeInsetsMake(s.top + a.top, s.left + a.left, s.bottom + a.bottom, s.right + a.right);
}
- (void)setLayoutMargins:(UIEdgeInsets)m { _layoutMargins = m; if (_simLayoutIfLoaded) [self simMarkLayoutDirty]; }
- (void)safeAreaInsetsDidChange {}
- (CGSize)sizeThatFits:(CGSize)s { return self.bounds.size; }
- (void)sizeToFit { CGRect b = self.bounds; b.size = [self sizeThatFits:b.size]; self.bounds = b; }
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, UIViewNoIntrinsicMetric); }
- (void)invalidateIntrinsicContentSize {
  if (_simLayoutIfLoaded) [self simMarkLayoutDirty];
  [self.superview setNeedsLayout];
}

#pragma mark Hierarchy
- (UIView *)superview { return _superview; }
- (NSArray *)subviews { return [_subviews copy]; }
- (UIWindow *)window { return _window; }
- (void)simInsert:(UIView *)v at:(NSUInteger)i {
  NSParameterAssert(v);
  if ([self isDescendantOfView:v]) [NSException raise:NSInvalidArgumentException format:@"Can't add %@ as a subview of its own descendant or itself", v];
  UIView *old = v->_superview;
  UIWindow *w = _window, *oldWindow = v->_window;
  if (old == self) {  // reordering sends no move callbacks
    NSUInteger from = [_subviews indexOfObjectIdenticalTo:v];
    if (from < i) i--;
    [_subviews removeObjectAtIndex:from];
    i = MIN(i, _subviews.count);
    [_subviews insertObject:v atIndex:i];
    [self simPlaceLayer:v at:i];
    return;
  }
  [v willMoveToSuperview:self];
  if (oldWindow != w) [v simWillMoveToWindow:w];
  if (old) {
    [v simDropOutsideConstraints];
    [old willRemoveSubview:v];
    [old->_subviews removeObjectIdenticalTo:v];
    [old setNeedsLayout];
  }
  i = MIN(i, _subviews.count);
  [_subviews insertObject:v atIndex:i];
  v->_superview = self;
  [self simPlaceLayer:v at:i];
  [v simUpdateTraits];
  if (oldWindow != w) [v simSetWindow:w];
  [v didMoveToSuperview];
  [self didAddSubview:v];
  if ([self simSubtreeUsesLayout:v]) [self simMarkLayoutDirty];
  [self setNeedsLayout];
}
- (BOOL)simSubtreeUsesLayout:(UIView *)v {
  if (v->_simLayoutIfLoaded) return YES;
  for (UIView *c in v->_subviews) if ([self simSubtreeUsesLayout:c]) return YES;
  return NO;
}
// The layer may hold sublayers that aren't views, so go by neighbours.
- (void)simPlaceLayer:(UIView *)v at:(NSUInteger)i {
  if (i > 0) [_layer insertSublayer:v.layer above:_subviews[i - 1].layer];
  else if (_subviews.count > 1) [_layer insertSublayer:v.layer below:_subviews[1].layer];
  else [_layer addSublayer:v.layer];
}
- (void)addSubview:(UIView *)v { [self simInsert:v at:_subviews.count]; }
- (void)insertSubview:(UIView *)v atIndex:(NSInteger)i { [self simInsert:v at:(NSUInteger)MAX(0, i)]; }
- (void)insertSubview:(UIView *)v belowSubview:(UIView *)s {
  NSUInteger i = [_subviews indexOfObjectIdenticalTo:s];
  [self simInsert:v at:i == NSNotFound ? _subviews.count : i];
}
- (void)insertSubview:(UIView *)v aboveSubview:(UIView *)s {
  NSUInteger i = [_subviews indexOfObjectIdenticalTo:s];
  [self simInsert:v at:i == NSNotFound ? _subviews.count : i + 1];
}
- (void)exchangeSubviewAtIndex:(NSInteger)i withSubviewAtIndex:(NSInteger)j {
  if (i == j) return;
  NSInteger lo = MIN(i, j), hi = MAX(i, j);
  UIView *a = _subviews[lo], *b = _subviews[hi];
  [self simInsert:b at:lo];
  [self simInsert:a at:hi + 1];
}
- (void)bringSubviewToFront:(UIView *)v { if (v.superview == self) [self simInsert:v at:_subviews.count]; }
- (void)sendSubviewToBack:(UIView *)v { if (v.superview == self) [self simInsert:v at:0]; }
- (void)removeFromSuperview {
  UIView *parent = _superview;
  if (!parent) return;
  UIView *me = self;  // the parent may hold the last reference
  UIWindow *w = _window;
  [me willMoveToSuperview:nil];
  [me simDropOutsideConstraints];
  if (w) [me simWillMoveToWindow:nil];
  [parent willRemoveSubview:me];
  [parent->_subviews removeObjectIdenticalTo:me];
  me->_superview = nil;
  [me->_layer removeFromSuperlayer];
  if (w) [me simSetWindow:nil];
  [me didMoveToSuperview];
  [parent setNeedsLayout];
}
- (void)simWillMoveToWindow:(UIWindow *)w {
  UIViewController *vc = self.simViewController;
  if (w) [vc viewWillAppear:NO]; else [vc viewWillDisappear:NO];
  [self willMoveToWindow:w];
  for (UIView *v in [_subviews copy]) [v simWillMoveToWindow:w];
}
- (void)simSetWindow:(UIWindow *)w {
  _window = w;
  if (!w && self.isFirstResponder) [self resignFirstResponder];
  [self didMoveToWindow];
  for (UIView *v in [_subviews copy]) [v simSetWindow:w];
  UIViewController *vc = self.simViewController;
  if (!vc) return;
  SIMAfterLayout(^{ if (w) [vc viewDidAppear:NO]; else [vc viewDidDisappear:NO]; });
}
- (BOOL)isDescendantOfView:(UIView *)v {
  for (UIView *p = self; p; p = p->_superview) if (p == v) return YES;
  return NO;
}
- (UIView *)viewWithTag:(NSInteger)tag {
  if (_tag == tag) return self;
  for (UIView *v in _subviews) { UIView *hit = [v viewWithTag:tag]; if (hit) return hit; }
  return nil;
}
- (void)didAddSubview:(UIView *)v {}
- (void)willRemoveSubview:(UIView *)v {}
- (void)willMoveToSuperview:(UIView *)v {}
- (void)didMoveToSuperview {}
- (void)willMoveToWindow:(UIWindow *)w {}
- (void)didMoveToWindow {}
- (UIResponder *)nextResponder { return (UIResponder *)self.simViewController ?: _superview; }

#pragma mark Hit testing and conversion
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e {
  if (!_userInteractionEnabled || self.hidden || self.alpha < 0.01 || ![self pointInside:p withEvent:e]) return nil;
  for (UIView *v in [_subviews reverseObjectEnumerator]) {
    UIView *hit = [v hitTest:[v convertPoint:p fromView:self] withEvent:e];
    if (hit) return hit;
  }
  return self;
}
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)e { return CGRectContainsPoint(self.bounds, p); }
// nil means the window, when there is one.
- (CGPoint)convertPoint:(CGPoint)p toView:(UIView *)v { return [_layer convertPoint:p toLayer:v ? v->_layer : _window.layer]; }
- (CGPoint)convertPoint:(CGPoint)p fromView:(UIView *)v { return [_layer convertPoint:p fromLayer:v ? v->_layer : _window.layer]; }
- (CGRect)convertRect:(CGRect)r toView:(UIView *)v { return [_layer convertRect:r toLayer:v ? v->_layer : _window.layer]; }
- (CGRect)convertRect:(CGRect)r fromView:(UIView *)v { return [_layer convertRect:r fromLayer:v ? v->_layer : _window.layer]; }

#pragma mark Layout and drawing
- (void)setNeedsLayout { [_layer setNeedsLayout]; }
// Layout can dirty more layout (a constraint changed in viewDidLayoutSubviews),
// so repeat until it settles, within reason.
- (void)layoutIfNeeded {
  for (int i = 0; i < 10; i++) {
    [self simSolveIfNeeded];
    NSUInteger before = SIMLayoutStamp;
    [_layer layoutIfNeeded];
    if (SIMLayoutStamp == before) break;
  }
}
- (void)layoutSubviews { [self simApplySolvedFrames]; }
- (void)layoutSublayersOfLayer:(CALayer *)l {
  if (l != _layer) return;
  UIViewController *vc = self.simViewController;
  [self.traitCollection performAsCurrentTraitCollection:^{
    [vc viewWillLayoutSubviews];
    [self simSolveIfNeeded];
    [self layoutSubviews];
    [vc viewDidLayoutSubviews];
  }];
}
- (BOOL)simDraws { return [self methodForSelector:@selector(drawRect:)] != [UIView instanceMethodForSelector:@selector(drawRect:)]; }
- (BOOL)simRedrawsOnResize { return NO; }
- (void)drawRect:(CGRect)r {}
- (void)setNeedsDisplay { if ([self simDraws]) [_layer setNeedsDisplay]; }
- (void)setNeedsDisplayInRect:(CGRect)r { [self setNeedsDisplay]; }
- (void)drawLayer:(CALayer *)l inContext:(CGContextRef)c {
  if (l != _layer) return;
  UIGraphicsPushContext(c);
  [self.traitCollection performAsCurrentTraitCollection:^{ [self drawRect:self.bounds]; }];
  UIGraphicsPopContext();
}
- (BOOL)clipsToBounds { return _layer.masksToBounds; }
- (void)setClipsToBounds:(BOOL)c { _layer.masksToBounds = c; }
- (void)setBackgroundColor:(UIColor *)c { _backgroundColor = c; _layer.backgroundColor = [c resolvedColorWithTraitCollection:self.traitCollection].CGColor; }
- (CGFloat)alpha { return _layer.opacity; }
- (void)setAlpha:(CGFloat)a { _layer.opacity = MAX(0, MIN(1, a)); }
- (BOOL)isHidden { return _layer.hidden; }
- (void)setHidden:(BOOL)h {
  if (h == _layer.hidden) return;
  _layer.hidden = h;
  if ([_superview isKindOfClass:[UIStackView class]]) [(UIStackView *)_superview simSubviewHiddenChanged];
}
- (UIColor *)tintColor { return _tint ?: _superview.tintColor ?: UIColor.systemBlueColor; }
- (void)setTintColor:(UIColor *)c { _tint = c; [self simTintChanged]; }
- (void)simTintChanged {
  [self tintColorDidChange];
  for (UIView *v in _subviews) if (!v->_tint) [v simTintChanged];
}
- (void)tintColorDidChange {}
- (NSString *)simAccessibilityRole { return @"view"; }

#pragma mark Traits
- (UITraitCollection *)traitCollection {
  for (UIView *v = self; v; v = v->_superview) {
    UIUserInterfaceStyle s = v->_overrideUserInterfaceStyle ?: v.simViewController.overrideUserInterfaceStyle;
    if (s) return [UITraitCollection traitCollectionWithUserInterfaceStyle:s];
  }
  return [UITraitCollection traitCollectionWithUserInterfaceStyle:SIMSystemStyle()];
}
- (void)setOverrideUserInterfaceStyle:(UIUserInterfaceStyle)s { _overrideUserInterfaceStyle = s; [self simUpdateTraits]; }
- (void)simUpdateTraits {
  UITraitCollection *now = self.traitCollection, *old = [UITraitCollection traitCollectionWithUserInterfaceStyle:_style];
  if (now == old) return;
  _style = now.userInterfaceStyle;
  [now performAsCurrentTraitCollection:^{
    self->_layer.backgroundColor = self->_backgroundColor.CGColor;
    [self setNeedsDisplay];
    [self.simViewController traitCollectionDidChange:old];
    [self traitCollectionDidChange:old];
    for (UIView *v in [self->_subviews copy]) [v simUpdateTraits];
  }];
}
- (void)traitCollectionDidChange:(UITraitCollection *)old {}

#pragma mark Gestures
- (NSArray *)gestureRecognizers { return _recognizers.count ? [_recognizers copy] : nil; }
- (void)setGestureRecognizers:(NSArray *)gs {
  for (UIGestureRecognizer *g in [_recognizers copy]) [self removeGestureRecognizer:g];
  for (UIGestureRecognizer *g in gs) [self addGestureRecognizer:g];
}
- (void)addGestureRecognizer:(UIGestureRecognizer *)g {
  [g.view removeGestureRecognizer:g];
  if (!_recognizers) _recognizers = [NSMutableArray new];
  [_recognizers addObject:g];
  g.view = self;
}
- (void)removeGestureRecognizer:(UIGestureRecognizer *)g {
  if (g.view != self) return;
  g.view = nil;
  [_recognizers removeObjectIdenticalTo:g];
}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g { return YES; }

#pragma mark Animation
+ (BOOL)areAnimationsEnabled { return gAnimationsEnabled; }
+ (void)setAnimationsEnabled:(BOOL)e { gAnimationsEnabled = e; }
+ (void)performWithoutAnimation:(void (NS_NOESCAPE ^)(void))actions {
  [SIMAnimationState push:nil];
  @try { actions(); } @finally { [SIMAnimationState pop]; }
}
+ (void)animateWithDuration:(NSTimeInterval)d animations:(void (^)(void))a { [self animateWithDuration:d animations:a completion:nil]; }
+ (void)animateWithDuration:(NSTimeInterval)d animations:(void (^)(void))a completion:(void (^)(BOOL))c {
  [self animateWithDuration:d delay:0 options:0 animations:a completion:c];
}
+ (void)animateWithDuration:(NSTimeInterval)d delay:(NSTimeInterval)delay options:(UIViewAnimationOptions)o animations:(void (^)(void))a completion:(void (^)(BOOL))c {
  static const double curves[4][4] = {{0.42, 0, 0.58, 1}, {0.42, 0, 1, 1}, {0, 0, 0.58, 1}, {0, 0, 1, 1}};
  SIMAnimationState *s = [SIMAnimationState new];
  const double *k = curves[(o >> 16) & 3];
  s.c1x = k[0]; s.c1y = k[1]; s.c2x = k[2]; s.c2y = k[3];
  [self simAnimate:s duration:d delay:delay options:o animations:a completion:c];
}
+ (void)animateWithDuration:(NSTimeInterval)d delay:(NSTimeInterval)delay usingSpringWithDamping:(CGFloat)ratio initialSpringVelocity:(CGFloat)v options:(UIViewAnimationOptions)o animations:(void (^)(void))a completion:(void (^)(BOOL))c {
  SIMAnimationState *s = [SIMAnimationState new];
  if (d > 0) {
    // Pick the stiffness that brings the spring's envelope to 0.1% in `d` seconds.
    ratio = MAX(0.01, MIN(1, ratio));
    double w = (ratio < 1 ? log(1000) : 9.2334) / (ratio * d);
    s.spring = YES;
    s.stiffness = w * w;
    s.damping = 2 * ratio * w;
    s.initialVelocity = v;
  }
  [self simAnimate:s duration:d delay:delay options:o animations:a completion:c];
}
+ (void)simAnimate:(SIMAnimationState *)s duration:(NSTimeInterval)d delay:(NSTimeInterval)delay options:(UIViewAnimationOptions)o animations:(void (^)(void))a completion:(void (^)(BOOL))c {
  s.duration = gAnimationsEnabled ? MAX(0, d) : 0;
  s.delay = gAnimationsEnabled ? MAX(0, delay) : 0;
  s.repeats = (o & UIViewAnimationOptionRepeat) != 0;
  s.autoreverses = (o & UIViewAnimationOptionAutoreverse) != 0;
  s.completion = c;
  [s retainPending];
  [SIMAnimationState push:s];
  @try { a(); } @finally { [SIMAnimationState pop]; }
  // Completion never runs inside this call, even when nothing animated.
  SIMAfterLayout(^{ [s releasePendingFinished:YES]; });
}
@end

#pragma mark Accessibility

@implementation NSObject (UIAccessibility)
#define ASSOCIATED(type, get, set) \
  - (type)get { return objc_getAssociatedObject(self, @selector(get)); } \
  - (void)set:(type)v { objc_setAssociatedObject(self, @selector(get), v, OBJC_ASSOCIATION_COPY_NONATOMIC); }
ASSOCIATED(NSString *, accessibilityLabel, setAccessibilityLabel)
ASSOCIATED(NSString *, accessibilityValue, setAccessibilityValue)
ASSOCIATED(NSString *, accessibilityHint, setAccessibilityHint)
ASSOCIATED(NSString *, accessibilityIdentifier, setAccessibilityIdentifier)
- (BOOL)isAccessibilityElement { return [objc_getAssociatedObject(self, @selector(isAccessibilityElement)) boolValue]; }
- (void)setIsAccessibilityElement:(BOOL)v { objc_setAssociatedObject(self, @selector(isAccessibilityElement), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
