#import "UIKitPrivate.h"
#import "SIMTransition.h"
#import "SIMNib.h"
#import <objc/runtime.h>

const CGFloat UIViewNoIntrinsicMetric = -1;
static BOOL gAnimationsEnabled = YES;

// The view whose layout is being mirrored, and those of its subviews that the layout has placed.
static UIView *gMirrorOf;
static NSMutableSet<UIView *> *gMirror;
static void MirrorTouched(UIView *v) { if (v.superview == gMirrorOf) [gMirror addObject:v]; }
// Where a view's position goes when its frame is mirrored; the sum is that of the edges of the view around it.
static CGPoint Flipped(UIView *v, CGFloat sum) {
  CGPoint p = v.layer.position;
  return CGPointMake(sum - p.x + (2 * v.layer.anchorPoint.x - 1) * v.layer.bounds.size.width, p.y);
}

@implementation UIView {
  UIEdgeInsets _layoutMargins;
  NSHashTable<UIView *> *_mirrored;
  CGFloat _mirrorSum;
  NSMutableArray<UIView *> *_subviews;
  __weak UIView *_superview;
  BOOL _isMask;  // the mask of its superview, not one of its subviews
  __weak UIWindow *_window;
  NSMutableArray<UIGestureRecognizer *> *_recognizers;
  NSMutableArray<id<UIInteraction>> *_interactions;
  UIColor *_tint;
  UIViewTintAdjustmentMode _tintAdjustmentMode;
  UITraitCollection *_traits;  // in effect when last checked
  UIEdgeInsets _simSafeTold;  // the safe area that the view was last told of
  BOOL _simLaidOut;  // as a page on the screen
}
SIM_FOCUS(@[])
+ (Class)layerClass { return [CALayer class]; }
+ (BOOL)requiresConstraintBasedLayout { return NO; }
- (void)setOpaque:(BOOL)o { _opaque = o; _layer.opaque = o; }
- (instancetype)init { return [self initWithFrame:CGRectZero]; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super init])) {
    _layer = [[[self class] layerClass] new];
    _layer.delegate = self;
    _layer.simFollowsViews = YES;
    // Measured: views on a CAMetalLayer have a scale of 1, unless they have a drawRect:.
    _layer.contentsScale = [_layer respondsToSelector:@selector(simShowsDrawables)] && ![self simHasDrawRect] ? 1 : UIScreen.mainScreen.scale;
    _subviews = [NSMutableArray new];
    _traits = [UITraitCollection simStyle:SIMSystemStyle() elevated:NO];
    _userInteractionEnabled = YES;
    _autoresizesSubviews = YES;
    _opaque = YES;
    _layoutMargins = UIEdgeInsetsMake(8, 8, 8, 8);
    _insetsLayoutMarginsFromSafeArea = YES;
    _clearsContextBeforeDrawing = YES;
    self.frame = f;
    if ([self simDraws]) [_layer setNeedsDisplay];
  }
  return self;
}
- (void)setInsetsLayoutMarginsFromSafeArea:(BOOL)i { if (i != _insetsLayoutMarginsFromSafeArea) { _insetsLayoutMarginsFromSafeArea = i; [self simMarkLayoutDirty]; } }
- (void)setPreservesSuperviewLayoutMargins:(BOOL)p { if (p != _preservesSuperviewLayoutMargins) { _preservesSuperviewLayoutMargins = p; [self simMarkLayoutDirty]; } }
// From a storyboard or XIB. An app's initWithFrame: doesn't run then.
- (instancetype)initWithCoder:(NSCoder *)coder {
  SEL s = @selector(initWithFrame:);
  self = ((id(*)(id, SEL, CGRect))SIMSystemMethod(self, s))(self, s, SIMNibFrame(coder));
  if (self) SIMNibDecode(coder, self);
  return self;
}
- (void)encodeWithCoder:(NSCoder *)coder { (void)coder; }  // for apps that override it; nothing of its own is written
- (void)dealloc {
  _layer.delegate = nil;
  [_layer removeFromSuperlayer];
}
- (NSString *)description {
  return [NSString stringWithFormat:@"<%@: %p; frame = %@>", NSStringFromClass([self class]), self, NSStringFromCGRect(self.frame)];
}

#pragma mark Geometry
- (CGRect)frame { return _layer.frame; }
- (void)setFrame:(CGRect)f { if (gMirror) MirrorTouched(self); [self simResize:^{ self->_layer.frame = f; }]; SIMMovedCorners(self); [self simCheckSafeArea]; }
- (CGRect)bounds { return _layer.bounds; }
- (void)setBounds:(CGRect)b { if (gMirror) MirrorTouched(self); [self simResize:^{ self->_layer.bounds = b; }]; SIMMovedCorners(self); }
// Also places pictures set on the layer itself, such as the one of a snapshot.
- (void)setContentMode:(UIViewContentMode)m {
  _contentMode = m;
  NSString *const names[] = { kCAGravityResize, kCAGravityResizeAspect, kCAGravityResizeAspectFill, kCAGravityResize, kCAGravityCenter, kCAGravityBottom, kCAGravityTop,
                              kCAGravityLeft, kCAGravityRight, kCAGravityBottomLeft, kCAGravityBottomRight, kCAGravityTopLeft, kCAGravityTopRight };
  _layer.contentsGravity = m >= 0 && m < 13 ? names[m] : kCAGravityResize;
}
- (CGPoint)center { return _layer.position; }
- (void)setCenter:(CGPoint)c {
  if (gMirror) MirrorTouched(self);
  SIMLayoutState *s = _simLayoutIfLoaded;
  BOOL moves = !CGPointEqualToPoint(c, _layer.position), counts = moves && s && _superview && s->_translates && (s->_used || s->_crossed);
  _layer.position = c;
  SIMMovedCorners(self);
  if (counts) [self simMarkLayoutDirty];
  if (moves && _simReads) [self simInsetsMayMove];
}
// One in space can't be told in these terms, and iOS then says that there is none.
- (CGAffineTransform)transform { return CATransform3DIsAffine(_layer.transform) ? _layer.affineTransform : CGAffineTransformIdentity; }
- (CATransform3D)transform3D { return _layer.transform; }
- (void)setTransform3D:(CATransform3D)t { _layer.transform = t; }
- (CGFloat)contentScaleFactor { return _layer.contentsScale; }
- (void)setContentScaleFactor:(CGFloat)s { _layer.contentsScale = s; }
- (void)setTransform:(CGAffineTransform)t { _layer.affineTransform = t; }
- (void)simResize:(void (NS_NOESCAPE ^)(void))change {
  CGSize old = _layer.bounds.size;
  CGPoint place = _layer.position;
  change();
  CGSize now = _layer.bounds.size;
  SIMLayoutState *s = _simLayoutIfLoaded;
  // Cells place their content view in every layout. If that asked for another one, it would never end.
  BOOL same = CGSizeEqualToSize(old, now), stays = !_superview || CGPointEqualToPoint(place, _layer.position);
  if (s && !(same && stays) && (!_superview || (s->_translates && (s->_used || s->_crossed)))) [self simMarkLayoutDirty];
  if (_simReads && !(same && stays)) [self simInsetsMayMove];
  if (same) return;
  if (_autoresizesSubviews) for (UIView *v in [_subviews copy]) [v simAutoresizeFrom:old to:now];
  if (_contentMode == UIViewContentModeRedraw || self.simRedrawsOnResize) [self setNeedsDisplay];
  [_layer setNeedsLayout];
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
// What is left of the superview's safe area here, plus bars and the controller's own additions.
- (UIEdgeInsets)safeAreaInsets {
  if (!self.window) return UIEdgeInsetsZero;
  UIView *p = _superview;
  // A transform, such as a slide during a push, doesn't count.
  CGPoint c = self.center, k = self.layer.anchorPoint;
  CGSize z = self.bounds.size;
  return [self simSafeAreaAt:CGRectMake(c.x - k.x * z.width, c.y - k.y * z.height, z.width, z.height) in:p.bounds with:p ? p.safeAreaInsets : SIMScreenSafeArea()];
}
// What is left of the superview's safe area for a view that lies there.
- (UIEdgeInsets)simSafeAreaAt:(CGRect)f in:(CGRect)b with:(UIEdgeInsets)s {
  UIView *p = _superview;
  if (p) {
    UIEdgeInsets most = UIEdgeInsetsMake(CGFLOAT_MAX, CGFLOAT_MAX, CGFLOAT_MAX, CGFLOAT_MAX);
    if ([p isKindOfClass:[UIScrollView class]]) {  // what a scroll view already keeps clear by insetting its content
      UIEdgeInsets all = ((UIScrollView *)p).adjustedContentInset, own = ((UIScrollView *)p).contentInset;
      s.left -= all.left - own.left; s.right -= all.right - own.right;
      // Before the first layout its content has no height yet, so the inset for the bars is still to come.
      if (((UIScrollView *)p).contentInsetAdjustmentBehavior == UIScrollViewContentInsetAdjustmentNever) { s.top -= all.top - own.top; s.bottom -= all.bottom - own.bottom; }
      else s.top = s.bottom = 0;
      most = s;  // content that goes on far past an edge doesn't get all of that as an inset, or its margins would make it longer still
    }
    if (s.top > 0) s.top = MAX(0, s.top - (CGRectGetMinY(f) - CGRectGetMinY(b)));
    if (s.left > 0) s.left = MAX(0, s.left - (CGRectGetMinX(f) - CGRectGetMinX(b)));
    if (s.bottom > 0) s.bottom = MAX(0, s.bottom - (CGRectGetMaxY(b) - CGRectGetMaxY(f)));
    if (s.right > 0) s.right = MAX(0, s.right - (CGRectGetMaxX(b) - CGRectGetMaxX(f)));
    s = UIEdgeInsetsMake(MIN(s.top, most.top), MIN(s.left, most.left), MIN(s.bottom, most.bottom), MIN(s.right, most.right));
  }
  UIEdgeInsets a = self.simViewController.additionalSafeAreaInsets, c = _simBarInsets;
  return UIEdgeInsetsMake(s.top + a.top + c.top, s.left + a.left + c.left, s.bottom + a.bottom + c.bottom, s.right + a.right + c.right);
}
- (void)setSimBarInsets:(UIEdgeInsets)i {
  if (UIEdgeInsetsEqualToEdgeInsets(i, _simBarInsets)) return;
  _simBarInsets = i;
  [self simSafeAreaChanged];
}
// A page that came to the screen or moved is laid out, where it hears of its new safe area.
// So does a view of the app's that has something to do then.
- (BOOL)simHearsOfSafeArea {
  static IMP safe, margins;
  if (!safe) { safe = [UIView instanceMethodForSelector:@selector(safeAreaInsetsDidChange)]; margins = [UIView instanceMethodForSelector:@selector(layoutMarginsDidChange)]; }
  return self.simViewController || [self methodForSelector:@selector(safeAreaInsetsDidChange)] != safe || [self methodForSelector:@selector(layoutMarginsDidChange)] != margins;
}
- (void)simCheckSafeArea { if (_window && self.simHearsOfSafeArea && !UIEdgeInsetsEqualToEdgeInsets(self.safeAreaInsets, _simSafeTold)) [_layer setNeedsLayout]; }
- (void)simSafeAreaChanged {
  _simSafeTold = self.safeAreaInsets;
  [self safeAreaInsetsDidChange];
  [self.simViewController viewSafeAreaInsetsDidChange];
  if (self.insetsLayoutMarginsFromSafeArea) { [self layoutMarginsDidChange]; [self.simViewController viewLayoutMarginsDidChange]; }
  if (_simLayoutIfLoaded) [self simMarkLayoutDirty];
  [_layer setNeedsLayout];
  if ([self isKindOfClass:[UIScrollView class]]) return;  // its content does not sit under the bars
  for (UIView *v in [_subviews copy]) [v simSafeAreaChanged];
}
// A page's margins, unless the app set others, are wider in a wide window, and in a card of 580 points but not in one of 400. Measured on an 11-inch iPad with iOS 18.0.
- (UIEdgeInsets)simOwnMargins {
  if (self.simViewController && SIMOnPad() && UIEdgeInsetsEqualToEdgeInsets(_layoutMargins, UIEdgeInsetsMake(0, 16, 0, 16)) && (self.traitCollection.horizontalSizeClass != UIUserInterfaceSizeClassCompact || self.bounds.size.width >= 414)) return UIEdgeInsetsMake(0, 20, 0, 20);
  return _layoutMargins;
}
// Tells of the safe area too, and of the margins of a superview that it keeps. What is set gets the safe area added again. Measured on iOS 18.0.
- (UIEdgeInsets)layoutMargins { return self.simEffectiveMargins; }
- (NSDirectionalEdgeInsets)simPlateMargins {  // without the safe area, which a row meets on its way under a bar
  UIEdgeInsets m = _preservesSuperviewLayoutMargins ? self.simEffectiveMargins : self.simOwnMargins;
  return self.simRTL ? NSDirectionalEdgeInsetsMake(m.top, m.right, m.bottom, m.left) : NSDirectionalEdgeInsetsMake(m.top, m.left, m.bottom, m.right);
}
- (NSDirectionalEdgeInsets)directionalLayoutMargins { UIEdgeInsets m = self.layoutMargins; if (self.simRTL) return NSDirectionalEdgeInsetsMake(m.top, m.right, m.bottom, m.left); return NSDirectionalEdgeInsetsMake(m.top, m.left, m.bottom, m.right); }
- (void)setDirectionalLayoutMargins:(NSDirectionalEdgeInsets)m { self.layoutMargins = self.simRTL ? UIEdgeInsetsMake(m.top, m.trailing, m.bottom, m.leading) : UIEdgeInsetsMake(m.top, m.leading, m.bottom, m.trailing); }
- (void)setLayoutMargins:(UIEdgeInsets)m {
  UIViewController *page = self.simViewController;
  if (page.viewRespectsSystemMinimumLayoutMargins) {
    NSDirectionalEdgeInsets least = page.systemMinimumLayoutMargins;
    m.left = MAX(m.left, least.leading); m.right = MAX(m.right, least.trailing);
  }
  if (UIEdgeInsetsEqualToEdgeInsets(m, _layoutMargins)) return;
  _layoutMargins = m;
  if (_simLayoutIfLoaded) [self simMarkLayoutDirty];
  [self layoutMarginsDidChange];
  [self.simViewController viewLayoutMarginsDidChange];
}
- (void)layoutMarginsDidChange {}
- (CGPoint)anchorPoint { return self.layer.anchorPoint; }
- (void)setAnchorPoint:(CGPoint)p { self.layer.anchorPoint = p; }
- (NSArray<UIView *> *)simAccessibilityChildren { return nil; }
- (BOOL)simBlocksBehind { return NO; }
- (CGRect)simAccessibilityRect { return self.bounds; }
- (void)safeAreaInsetsDidChange {}
- (CGSize)sizeThatFits:(CGSize)s { return self.bounds.size; }
- (void)sizeToFit {
  CGPoint corner = self.frame.origin, middle = self.center;
  CGRect b = self.bounds;
  b.size = [self sizeThatFits:b.size];
  self.bounds = b;
  // The upper left corner stays in place.
  CGPoint now = self.frame.origin;
  if (now.x != corner.x || now.y != corner.y) self.center = CGPointMake(middle.x + corner.x - now.x, middle.y + corner.y - now.y);
}
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, UIViewNoIntrinsicMetric); }
- (void)invalidateIntrinsicContentSize {
  if (_simLayoutIfLoaded) [self simMarkLayoutDirty];
  [self.superview.layer setNeedsLayout];
}

#pragma mark Hierarchy
- (UIView *)superview { return _superview; }
- (UIView *)simLayoutSuperview { return _isMask ? nil : _superview; }
- (NSArray *)subviews { return [_subviews copy]; }
- (UIWindow *)window { return _window; }
- (void)simInsert:(UIView *)v at:(NSUInteger)i {
  if (!v) return;  // as on iOS
  if ([self isDescendantOfView:v]) [NSException raise:NSInvalidArgumentException format:@"Can't add %@ as a subview of its own descendant or itself", v];
  if (v->_isMask) [v removeFromSuperview];
  v->_isMask = NO;  // also when the view that it masked is gone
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
  UIColor *tint = v->_tint ? nil : v.simOwnTint;
  if (old) {
    [v simDropOutsideConstraints];
    [old willRemoveSubview:v];
    [old->_subviews removeObjectIdenticalTo:v];
    [old simSubviewsChanged];
  }
  i = MIN(i, _subviews.count);
  [_subviews insertObject:v atIndex:i];
  v->_superview = self;
  [self simPlaceLayer:v at:i];
  if (!v->_tint) {
    UIColor *now = v.simOwnTint;
    if (now != tint && ![now isEqual:tint]) [v simTintChanged];
  }
  [v simUpdateTraits];
  if (oldWindow != w) [v simSetWindow:w];
  else if (w && SIMSystemVersion() >= 26) [v simPaintOnGlass];  // into glass, or out of it
  [v didMoveToSuperview];
  [self didAddSubview:v];
  [self simLayoutJoined:v];
  [self simSubviewsChanged];
}
// A layout that takes its subviews out and puts new ones in each time doesn't ask for another one with that.
// Not through the view's own setNeedsLayout: a cell gets its content view before a subclass has set itself up.
- (void)simSubviewsChanged { if (!_layer.simIsLayingOut) [_layer setNeedsLayout]; }
- (void)setAutoresizingMask:(UIViewAutoresizing)m { if (m == _autoresizingMask) return; _autoresizingMask = m; [self simLayoutMaskChanged]; }
// The layer may hold sublayers that aren't views, so go by neighbours.
- (void)simPlaceLayer:(UIView *)v at:(NSUInteger)i {
  if (i > 0) [_layer insertSublayer:v.layer above:_subviews[i - 1].layer];
  else if (_subviews.count > 1) [_layer insertSublayer:v.layer below:_subviews[1].layer];
  else [_layer addSublayer:v.layer];
}
// The layer may hold sublayers that aren't views. An index counts those too, as on iOS, and the last place is above them all.
- (void)simInsert:(UIView *)v atLayer:(NSUInteger)i {
  if (!v) return;
  NSArray<CALayer *> *all = _layer.simSublayers;
  if (all.count == _subviews.count) { [self simInsert:v at:i]; return; }
  NSMutableSet *views = [NSMutableSet setWithCapacity:_subviews.count];
  for (UIView *s in _subviews) [views addObject:[NSValue valueWithNonretainedObject:s.layer]];
  NSUInteger seen = 0, at = 0;
  CALayer *next = nil;
  for (CALayer *l in all) {
    if (l.simInternal) continue;
    if (seen++ == i) { next = l; break; }
    if ([views containsObject:[NSValue valueWithNonretainedObject:l]]) at++;
  }
  [self simInsert:v at:at];
  if (v->_superview != self || next == v.layer) return;
  if (next && next.superlayer == _layer) [_layer insertSublayer:v.layer below:next]; else if (_layer.simSublayers.lastObject != v.layer) [_layer addSublayer:v.layer];
}
- (void)addSubview:(UIView *)v { [self simInsert:v atLayer:NSUIntegerMax]; }
- (void)insertSubview:(UIView *)v atIndex:(NSInteger)i { [self simInsert:v atLayer:(NSUInteger)MAX(0, i)]; }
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
- (void)bringSubviewToFront:(UIView *)v { if (v.superview == self && v.layer != _layer.simSublayers.lastObject) [self simInsert:v atLayer:NSUIntegerMax]; }
- (void)sendSubviewToBack:(UIView *)v { if (v.superview == self) [self simInsert:v atLayer:0]; }
- (void)removeFromSuperview {
  UIView *parent = _superview;
  if (!parent) return;
  if (_isMask) { [parent setMaskView:nil]; return; }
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
  [parent simSubviewsChanged];
}
- (void)simWillMoveToWindow:(UIWindow *)w {
  UIViewController *vc = self.simViewController;
  UIViewController *parent = vc.parentViewController;
  BOOL own = parent && !parent.shouldAutomaticallyForwardAppearanceMethods;
  if (vc.simInTransition || own) {} else if (w) [vc simBeginAppear:NO]; else [vc simBeginDisappear:NO];  // a transition says so itself
  [self willMoveToWindow:w];
  for (UIView *v in [_subviews copy]) [v simWillMoveToWindow:w];
  [_maskView simWillMoveToWindow:w];
}
// A view that is asked to take the keyboard before it is in a window, as many apps do in viewDidLoad, takes it once it gets there.
static __weak UIView *gWantsFocus;
- (BOOL)simFocusInWindow { gWantsFocus = self; return NO; }
- (BOOL)becomeFirstResponder {
  if (!self.window && self.canBecomeFirstResponder) return [self simFocusInWindow];
  return [super becomeFirstResponder];
}
- (BOOL)resignFirstResponder {
  if (gWantsFocus == self) gWantsFocus = nil;
  return [super resignFirstResponder];
}
// A window that is released tells its page that it disappears, also when it was hidden or without a scene before, and the page's view has no
// window any more by then. Measured on iOS 18.0 and 27.2.
static BOOL gWindowGone;
- (void)simLeaveReleasedWindow:(UIViewController *)page {
  _superview = nil;  // nothing may hold on to a window that is going away
  [_layer removeFromSuperlayer];
  gWindowGone = YES;
  [self simSetWindow:nil];
  gWindowGone = NO;
  [page simBeginDisappear:NO];
  [page simEndDisappear];
}
- (void)simSetWindow:(UIWindow *)w {
  _window = w;
  if (w && gWantsFocus == self) SIMAfterLayout(^{
    if (gWantsFocus != self || !self.window) return;
    gWantsFocus = nil;
    [self becomeFirstResponder];
  });
  if (w) { SIMApplyAppearance(self, self.nextResponder); [self simPaintBackground]; [self simPaintColors]; }
  if (!w && self.isFirstResponder) [self resignFirstResponder];
  [self didMoveToWindow];
  [self simCheckSafeArea];
  for (UIView *v in [_subviews copy]) [v simSetWindow:w];
  [_maskView simSetWindow:w];
  UIViewController *vc = self.simViewController;
  if (!vc || gWindowGone) return;
  SIMAfterLayout(^{
    if (vc.simInTransition || (vc.parentViewController && !vc.parentViewController.shouldAutomaticallyForwardAppearanceMethods)) return;
    if (w) [vc simEndAppear]; else [vc simEndDisappear];
  });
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
- (CGRect)simPlaceIn:(UIView *)v { return self.window ? [self convertRect:self.bounds toView:v] : CGRectNull; }
- (CGRect)convertRect:(CGRect)r toView:(UIView *)v { return [_layer convertRect:r toLayer:v ? v->_layer : _window.layer]; }
- (CGRect)convertRect:(CGRect)r fromView:(UIView *)v { return [_layer convertRect:r fromLayer:v ? v->_layer : _window.layer]; }

#pragma mark Layout and drawing
- (void)setNeedsLayout { [_layer setNeedsLayout]; }
- (void)updateProperties {}
static NSHashTable<UIView *> *gStaleViews;
- (void)setNeedsUpdateProperties {
  _simPropertiesSet = NO;
  if (!gStaleViews) gStaleViews = [NSHashTable weakObjectsHashTable];
  [gStaleViews addObject:self];
}
- (void)simUpdateProperties {
  __weak UIView *weak = self;
  for (int i = 0; i < 10 && !_simPropertiesSet; i++) {
    _simPropertiesSet = YES;
    UIViewController *c = self.simViewController;
    if (c) SIMTrackModel(c, @selector(updateProperties), ^{ [c updateProperties]; }, ^{ [weak setNeedsUpdateProperties]; });
    SIMTrackModel(self, @selector(updateProperties), ^{ [self updateProperties]; }, ^{ [weak setNeedsUpdateProperties]; });
  }
}
void SIMUpdateStaleProperties(void) {
  for (int i = 0; i < 10 && gStaleViews.count; i++) {
    NSArray<UIView *> *all = gStaleViews.allObjects;
    [gStaleViews removeAllObjects];
    for (UIView *v in all) {
      if (v.window) [v.traitCollection performAsCurrentTraitCollection:^{ [v simUpdateProperties]; }];
      else [v setNeedsLayout];  // its first layout does it
    }
  }
}
- (void)updatePropertiesIfNeeded {
  [self simUpdateProperties];
  for (UIView *v in self.subviews) [v updatePropertiesIfNeeded];
}
- (void)updateTraitsIfNeeded {}
- (CGRect)alignmentRectForFrame:(CGRect)f { return UIEdgeInsetsInsetRect(f, self.alignmentRectInsets); }
- (CGRect)frameForAlignmentRect:(CGRect)r { UIEdgeInsets i = self.alignmentRectInsets; return UIEdgeInsetsInsetRect(r, UIEdgeInsetsMake(-i.top, -i.left, -i.bottom, -i.right)); }
- (UIView *)viewForFirstBaselineLayout { return self; }
- (UIView *)viewForBaselineLayout { return self.viewForLastBaselineLayout; }
- (UIView *)viewForLastBaselineLayout { return self; }
// Layout can dirty more layout (a constraint changed in viewDidLayoutSubviews),
// so repeat until it settles, within reason.
- (void)layoutIfNeeded {
  // The app may replace this view while it lays out, for example a bar's content by changing its buttons.
  __attribute__((objc_precise_lifetime)) UIView *kept = self; (void)kept;
  for (int i = 0; i < 10; i++) {
    [self simSolveIfNeeded];
    NSUInteger before = SIMLayoutStamp;
    [_layer layoutIfNeeded];
    if (SIMLayoutStamp == before || _layer.simRestless) break;  // trying again wouldn't help a layout that asks for another one each time
  }
}
- (void)layoutSubviews {
  // Constraints know the direction themselves.
  NSMutableSet *mirror = gMirror; UIView *of = gMirrorOf;
  gMirror = nil; gMirrorOf = nil;
  [self simSolveIfNeeded];  // An override may have changed constraints before it called super, and reads frames right after.
  [self simApplySolvedFrames];
  gMirror = mirror; gMirrorOf = of;
}
- (void)setSemanticContentAttribute:(UISemanticContentAttribute)a {
  if (a == _semanticContentAttribute) return;
  _semanticContentAttribute = a;
  if (self.simLayoutIfLoaded) [self simMarkLayoutDirty];
  [_layer setNeedsLayout]; [self setNeedsDisplay];
}
- (BOOL)simRTL {
  switch (_semanticContentAttribute) {
    case UISemanticContentAttributeUnspecified: return SIMAppIsRightToLeft();
    case UISemanticContentAttributeForceRightToLeft: return YES;
    default: return NO;
  }
}
- (CGFloat)simTrailing:(CGFloat)x { return self.simRTL ? -x : x; }
- (CGFloat)simAcross:(CGFloat)x { CGRect b = self.bounds; return self.simRTL ? 2 * b.origin.x + b.size.width - x : x; }
- (void)simMirrorParts:(NSArray<UIView *> *)parts {
  if (self.simRTL) for (UIView *v in parts) v.center = CGPointMake([self simAcross:v.center.x], v.center.y);
}
- (void)simMirrored:(void (NS_NOESCAPE ^)(void))layout {
  if (gMirrorOf == self || (!self.simRTL && !_mirrored.count)) { layout(); return; }  // the class above has begun it, or nothing to mirror
  NSMutableSet *outer = gMirror; UIView *outerOf = gMirrorOf;
  NSArray<UIView *> *all = [_subviews copy];
  NSMutableArray *before = [NSMutableArray new];
  for (UIView *v in all) [before addObject:@[ [NSValue valueWithCGPoint:v.center], [NSValue valueWithCGRect:v.bounds] ]];
  gMirror = nil;
  [UIView performWithoutAnimation:^{
    // Back to where the layout put them, because it may leave some alone this time.
    for (UIView *v in self->_mirrored) if (v.superview == self) v->_layer.position = Flipped(v, self->_mirrorSum);
    NSMutableSet *placed = gMirror = [NSMutableSet new]; gMirrorOf = self;
    @try { layout(); } @finally {
      [placed unionSet:self->_mirrored.setRepresentation];
      self->_mirrored = self.simRTL ? [NSHashTable weakObjectsHashTable] : nil;
      if (self.simRTL) for (UIView *v in placed) if (v.superview == self) [self->_mirrored addObject:v];
      gMirror = nil; gMirrorOf = nil;
    }
  }];
  CGRect b = self.bounds;
  _mirrorSum = 2 * b.origin.x + b.size.width;
  // Every view then moves from where it was, in the animation that is going on.
  for (UIView *v in _subviews) {
    CGPoint to = v.center;
    CGRect size = v.bounds;
    if ([_mirrored containsObject:v]) to = Flipped(v, _mirrorSum);
    NSUInteger i = [all indexOfObjectIdenticalTo:v];
    if (i != NSNotFound) {
      CGPoint c = [before[i][0] CGPointValue];
      CGRect s = [before[i][1] CGRectValue];
      if (CGPointEqualToPoint(c, to) && CGRectEqualToRect(s, size)) { if (!CGPointEqualToPoint(v.center, to)) [UIView performWithoutAnimation:^{ v->_layer.position = to; }]; continue; }
      [UIView performWithoutAnimation:^{ v->_layer.position = c; v->_layer.bounds = s; }];
    }
    v->_layer.bounds = size;
    v->_layer.position = to;
  }
  gMirror = outer; gMirrorOf = outerOf;
}
- (void)layoutSublayersOfLayer:(CALayer *)l {
  if (l != _layer) return;
  __attribute__((objc_precise_lifetime)) UIView *kept = self; (void)kept;
  UIViewController *vc = self.simViewController;
  __weak UIView *weak = self;
  void (^again)(void) = ^{ [weak setNeedsLayout]; };
  [self.traitCollection performAsCurrentTraitCollection:^{
    [self simUpdateProperties];
    if (self.simHearsOfSafeArea) {  // A page that came to the screen, or moved, hears of its safe area before it is laid out.
      UIEdgeInsets now = self.safeAreaInsets;
      if (!UIEdgeInsetsEqualToEdgeInsets(now, self->_simSafeTold)) {
        self->_simSafeTold = now;
        [self safeAreaInsetsDidChange];
        [vc viewSafeAreaInsetsDidChange];
        if (self.insetsLayoutMarginsFromSafeArea) { [self layoutMarginsDidChange]; [vc viewLayoutMarginsDidChange]; }
      }
    }
    [vc simWillLayout];
    if (vc) SIMTrackModel(vc, @selector(viewWillLayoutSubviews), ^{ [vc viewWillLayoutSubviews]; }, again);
    [self simLookAtPlace];
    [self simSolveIfNeeded];
    SIMRoundCorners(self);
    SIMTrackModel(self, @selector(layoutSubviews), ^{ [self layoutSubviews]; }, again);
    [vc simPlaceUnavailable];
    if (vc) SIMTrackModel(vc, @selector(viewDidLayoutSubviews), ^{ [vc viewDidLayoutSubviews]; }, again);
    // iOS lays out what is new on the screen twice (measured on iOS 18.0), so that a page also hears once the views deep inside it have
    // their sizes. Crop views and editors wait for that to set themselves up.
    if (vc && !self->_simLaidOut && self.window) {
      self->_simLaidOut = YES;
      static IMP plain;
      if (!plain) plain = [UIViewController instanceMethodForSelector:@selector(viewDidLayoutSubviews)];
      if ([vc methodForSelector:@selector(viewDidLayoutSubviews)] != plain) [self setNeedsLayout];
    }
    if (self->_backgroundColor.simPattern) [self simTile];
  }];
}
- (BOOL)simHasDrawRect { return [self methodForSelector:@selector(drawRect:)] != [UIView instanceMethodForSelector:@selector(drawRect:)]; }
- (BOOL)simDraws { return [self simHasDrawRect] || ([self respondsToSelector:@selector(displayLayer:)] && ![_layer respondsToSelector:@selector(simShowsDrawables)]); }
- (BOOL)simRedrawsOnResize { return NO; }
- (void)drawRect:(CGRect)r {}
- (void)setNeedsDisplay { if ([self simDraws]) [_layer setNeedsDisplay]; }
- (void)setNeedsDisplayInRect:(CGRect)r { [self setNeedsDisplay]; }
- (void)drawLayer:(CALayer *)l inContext:(CGContextRef)c {
  if (l != _layer) return;
  UIGraphicsPushContext(c);
  [self.traitCollection performAsCurrentTraitCollection:^{
    __weak UIView *weak = self;
    SIMTrackModel(self, @selector(drawRect:), ^{ [self drawRect:[l isKindOfClass:[CATiledLayer class]] ? CGContextGetClipBoundingBox(c) : self.bounds]; }, ^{ [weak setNeedsDisplay]; });
  }];
  UIGraphicsPopContext();
}
// A mask has the masked view as its superview and moves to its window with it, but it isn't one of the subviews.
// Order of the calls as measured on iOS 18.0 and 27.2.
- (void)setMaskView:(UIView *)v {
  if (v == _maskView) { _layer.mask = v.layer; return; }
  if (v && [self isDescendantOfView:v]) { _layer.mask = v.layer; return; }
  UIView *gone = _maskView;
  if (gone) {
    BOOL moves = gone->_window != nil;
    [gone willMoveToSuperview:nil];
    [gone simDropOutsideConstraints];
    if (moves) [gone simWillMoveToWindow:nil];
    _maskView = nil;
    gone->_superview = nil;
    gone->_isMask = NO;
    _layer.mask = nil;
    if (moves) [gone simSetWindow:nil];
    [gone didMoveToSuperview];
  }
  if (!v) { _layer.mask = nil; return; }
  [v removeFromSuperview];
  UIWindow *w = _window;
  BOOL moves = v->_window != w;
  if (moves) [v simWillMoveToWindow:w];
  [v willMoveToSuperview:self];
  _maskView = v;
  v->_superview = self;
  v->_isMask = YES;
  _layer.mask = v.layer;
  [v simUpdateTraits];
  if (moves) [v simSetWindow:w];
  [v didMoveToSuperview];
}
- (BOOL)endEditing:(BOOL)force {
  UIView *r = (UIView *)UIApplication.sharedApplication.simFirstResponder;
  if (![r isKindOfClass:[UIView class]] || ![r isDescendantOfView:self]) return YES;
  if (![r resignFirstResponder] && force) UIApplication.sharedApplication.simFirstResponder = nil;
  return !r.isFirstResponder;
}
+ (NSTimeInterval)inheritedAnimationDuration { return SIMAnimationState.current.duration; }
- (BOOL)clipsToBounds { return _layer.masksToBounds; }
- (void)setClipsToBounds:(BOOL)c { _layer.masksToBounds = c; }
// The tiles are drawn into a layer below everything else in the view.
- (void)simTile {
  CALayer *l = objc_getAssociatedObject(self, @selector(simTile));
  UIImage *i = _backgroundColor.simPattern;
  if (!i && !l) return;
  if (!i) { [l removeFromSuperlayer]; objc_setAssociatedObject(self, @selector(simTile), nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); return; }
  CGSize s = self.bounds.size;
  CGFloat z = 0;
  for (CALayer *o in _layer.sublayers) if (o.zPosition < 0) z = MIN(z, o.zPosition - 1);
  if (l && l.zPosition != z) { [CATransaction begin]; [CATransaction setDisableActions:YES]; l.zPosition = z; [CATransaction commit]; }
  if (l && l.contents && CGSizeEqualToSize(l.bounds.size, s) && [l valueForKey:@"simPattern"] == i) return;
  if (!l) { l = [CALayer new]; l.simInternal = YES; objc_setAssociatedObject(self, @selector(simTile), l, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
  l.zPosition = -1000;  // also below subviews that an app puts at the back this way
  if (l.superlayer != _layer) [_layer insertSublayer:l atIndex:0];
  [l setValue:i forKey:@"simPattern"];
  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  l.zPosition = z;
  l.frame = (CGRect){CGPointZero, s};
  if (s.width >= 1 && s.height >= 1 && i.size.width > 0 && i.size.height > 0) {
    UIGraphicsBeginImageContextWithOptions(s, NO, 0);
    for (CGFloat y = 0; y < s.height; y += i.size.height) for (CGFloat x = 0; x < s.width; x += i.size.width) [i drawAtPoint:CGPointMake(x, y)];
    l.contents = (__bridge id)UIGraphicsGetImageFromCurrentImageContext().CGImage;
    UIGraphicsEndImageContext();
  }
  [CATransaction commit];
}
- (void)setBackgroundColor:(UIColor *)c {
  BOOL tiles = c.simPattern || _backgroundColor.simPattern;
  _backgroundColor = c;
  if (tiles) { [self simTile]; [_layer setNeedsLayout]; }
  [self simPaint];
}
- (void)simPaint {
  if (_backgroundColor.simPattern) { _layer.backgroundColor = NULL; return; }
  UIColor *c = [_backgroundColor resolvedColorWithTraitCollection:self.traitCollection];
  if (_simSheer > 0) c = [c colorWithAlphaComponent:CGColorGetAlpha(c.CGColor) * (1 - _simSheer)];
  _layer.backgroundColor = c.CGColor;
  [self simPaintBackground];
}
- (void)simPaintBackground {
  SrBlendMode mode = _simSheer > 0 ? SR_BLEND_NORMAL : SIMGlassBlend(self, _backgroundColor);
  if (mode == SR_BLEND_NORMAL && !_simChangesOnGlass) return;
  _simChangesOnGlass = mode != SR_BLEND_NORMAL;
  [_layer simSet:SR_BACKGROUND_BLEND_MODE number:mode];
}
- (void)simPaintColors {}
- (void)simPaintOnGlass {
  [self simPaintBackground];
  [self simPaintColors];
  for (UIView *v in _subviews) [v simPaintOnGlass];
}
- (void)setSimSheer:(CGFloat)s { if (s != _simSheer) { _simSheer = s; [self simPaint]; } }
- (CGFloat)alpha { return _layer.opacity; }
- (void)setAlpha:(CGFloat)a { _layer.opacity = MAX(0, MIN(1, a)); }
- (BOOL)isHidden { return _layer.hidden; }
- (void)setHidden:(BOOL)h {
  if (h == _layer.hidden) return;
  _layer.hidden = h;
  if ([_superview isKindOfClass:[UIStackView class]]) [(UIStackView *)_superview simSubviewHiddenChanged];
}
- (UIViewTintAdjustmentMode)tintAdjustmentMode {
  return _tintAdjustmentMode != UIViewTintAdjustmentModeAutomatic ? _tintAdjustmentMode : _superview ? _superview.tintAdjustmentMode : UIViewTintAdjustmentModeNormal;
}
- (void)setTintAdjustmentMode:(UIViewTintAdjustmentMode)m { if (m == _tintAdjustmentMode) return; _tintAdjustmentMode = m; [self simTintChangedAll]; }
- (void)simTintChangedAll { [self tintColorDidChange]; for (UIView *v in _subviews) [v simTintChangedAll]; }
- (UIColor *)simSetTint { return _tint; }
- (UIColor *)simOwnTint { return _tint ?: _superview.simOwnTint; }
- (UIColor *)tintColor {
  if (self.tintAdjustmentMode == UIViewTintAdjustmentModeDimmed) return [UIColor colorWithWhite:0.59 alpha:1];
  return self.simOwnTint ?: SIMAccentColor();
}
- (void)setTintColor:(UIColor *)c { _tint = c; [self simTintChanged]; }
- (void)simTintChanged {
  [self tintColorDidChange];
  for (UIView *v in _subviews) if (!v->_tint) [v simTintChanged];
}
- (void)tintColorDidChange {}
- (NSString *)simTestDetails { return nil; }
- (NSString *)simActivation {
  NSValue *v = objc_getAssociatedObject(self, @selector(accessibilityActivationPoint));
  if (!v) return nil;
  CGPoint p = [self convertPoint:self.accessibilityActivationPoint fromView:nil];
  return [NSString stringWithFormat:@"{%f, %f}", p.x, p.y];
}
- (NSString *)simAccessibilityRole {
  UIAccessibilityTraits t = self.accessibilityTraits;
  return t & UIAccessibilityTraitHeader ? @"heading" : t & UIAccessibilityTraitButton ? @"button" : t & UIAccessibilityTraitLink ? @"link" : t & UIAccessibilityTraitImage ? @"image" : @"view";
}

#pragma mark Traits
- (UITraitCollection *)traitCollection {
  UIUserInterfaceStyle s = UIUserInterfaceStyleUnspecified;
  BOOL up = NO;
  NSMutableDictionary *more = nil;  // the nearest override wins
  for (UIView *v = self; v; v = v->_superview) {
    if (SIMAnyOverrides) for (id who in v.simViewController ? @[ v, v.simViewController ] : @[ v ]) {
      NSDictionary *d = SIMOverridesOf(who, NO).simValues;
      if (!more && d.count) more = [NSMutableDictionary new];
      for (NSString *k in d) if (!more[k] && !(s && [k isEqual:@"userInterfaceStyle"])) more[k] = d[k];
    }
    if (!s && !more[@"userInterfaceStyle"]) s = v->_overrideUserInterfaceStyle ?: v.simViewController.overrideUserInterfaceStyle;
    up |= v->_simElevated;
  }
  if (SIMAnyOverrides) {
    NSDictionary *d = SIMOverridesOf(self.window.windowScene, NO).simValues;
    if (!more && d.count) more = [NSMutableDictionary new];
    for (NSString *k in d) if (!more[k] && !(s && [k isEqual:@"userInterfaceStyle"])) more[k] = d[k];
  }
  UITraitCollection *t = [UITraitCollection simStyle:s ?: SIMSystemStyle() elevated:up];
  if (SIMAnyOverrides) {
    NSInteger was = SIMSizeIndex(more[@"preferredContentSizeCategory"] ?: t.preferredContentSizeCategory), k = was;
    for (UIView *v = self; v; v = v->_superview) {
      NSInteger low = SIMSizeIndex(v.minimumContentSizeCategory), high = SIMSizeIndex(v.maximumContentSizeCategory);
      if (low >= 0) k = MAX(k, low);
      if (high >= 0) k = MIN(k, high);
    }
    if (k != was) { more = more ?: [NSMutableDictionary new]; more[@"preferredContentSizeCategory"] = SIMSizeCategoryAt(k); }
  }
  return more ? [t simWith:more] : t;
}
- (void)setOverrideUserInterfaceStyle:(UIUserInterfaceStyle)s { _overrideUserInterfaceStyle = s; [self simUpdateTraits]; }
- (void)simContentStyleChanged {}
- (void)setSimElevated:(BOOL)e { if (e != _simElevated) { _simElevated = e; [self simUpdateTraits]; } }
- (void)simUpdateTraits {
  UITraitCollection *now = self.traitCollection, *old = _traits;
  if ([now isEqual:old]) return;
  _traits = now;
  BOOL resized = SIMSizeIndex(now.preferredContentSizeCategory) != (old ? SIMSizeIndex(old.preferredContentSizeCategory) : SIMSystemSizeIndex());
  [now performAsCurrentTraitCollection:^{
    [self simPaint];
    [self simPaintColors];
    [self setNeedsDisplay];
    if (resized) [self simTextSizeChanged];
    if (old && old.horizontalSizeClass != now.horizontalSizeClass) [self.simViewController simWidthClassChanged];
    SIMAppearanceTraitsChanged(self);
    [self.simViewController traitCollectionDidChange:old];
    [self traitCollectionDidChange:old];
    if (old) { if (self.simViewController) SIMTraitsChanged(self.simViewController, old, now); SIMTraitsChanged(self, old, now); }
    for (UIView *v in [self->_subviews copy]) [v simUpdateTraits];
    [self->_maskView simUpdateTraits];
  }];
}
- (void)traitCollectionDidChange:(UITraitCollection *)old {}
// As on iOS, for a debugger: every view below this one.
- (NSString *)recursiveDescription {
  NSMutableString *t = [NSMutableString stringWithFormat:@"<%@: %p; frame = %@%@%@%@>", self.class, self, NSStringFromCGRect(self.frame), self.hidden ? @"; hidden" : @"",
      self.alpha < 1 ? [NSString stringWithFormat:@"; alpha = %g", self.alpha] : @"", self.backgroundColor ? [NSString stringWithFormat:@"; backgroundColor = %@", [self.backgroundColor resolvedColorWithTraitCollection:self.traitCollection]] : @""];
  for (UIView *v in _subviews) [t appendFormat:@"\n   | %@", [[v recursiveDescription] stringByReplacingOccurrencesOfString:@"\n" withString:@"\n   | "]];
  return t;
}
- (void)simTextSizeChanged {}

#pragma mark Interactions
- (NSArray *)interactions { return _interactions ? [_interactions copy] : @[]; }
- (void)setInteractions:(NSArray *)is { for (id i in self.interactions) if (![is containsObject:i]) [self removeInteraction:i]; for (id i in is) [self addInteraction:i]; }
- (void)addInteraction:(id<UIInteraction>)i {
  if ([_interactions containsObject:i]) return;
  [i.view removeInteraction:i];
  if (!_interactions) _interactions = [NSMutableArray new];
  [i willMoveToView:self];
  [_interactions addObject:i];
  [i didMoveToView:self];
}
- (void)removeInteraction:(id<UIInteraction>)i {
  if (![_interactions containsObject:i]) return;
  [i willMoveToView:nil];
  [_interactions removeObject:i];
  [i didMoveToView:nil];
}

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
+ (void)modifyAnimationsWithRepeatCount:(CGFloat)count autoreverses:(BOOL)back animations:(void (NS_NOESCAPE ^)(void))actions {
  SIMAnimationState *outer = SIMAnimationState.current;
  if (!outer || outer.recorder) { actions(); return; }
  SIMAnimationState *s = [SIMAnimationState new];
  s.duration = outer.duration; s.delay = outer.delay;
  s.c1x = outer.c1x; s.c1y = outer.c1y; s.c2x = outer.c2x; s.c2y = outer.c2y;
  s.spring = outer.spring; s.stiffness = outer.stiffness; s.damping = outer.damping; s.initialVelocity = outer.initialVelocity;
  s.beginFromCurrentState = outer.beginFromCurrentState; s.allowsUserInteraction = outer.allowsUserInteraction;
  s.repeats = isinf(count); s.repeatCount = s.repeats ? 0 : MAX(0, count); s.autoreverses = back;
  [outer retainPending];
  s.completion = ^(BOOL f) { [outer releasePendingFinished:f]; };
  [s retainPending];
  [SIMAnimationState push:s];
  @try { actions(); } @finally { [SIMAnimationState pop]; }
  SIMAfterLayout(^{ [s releasePendingFinished:YES]; });
}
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
  if (SIMCapture.current && gAnimationsEnabled && d > 0) { [SIMCapture.current addAnimations:a state:s duration:d delay:delay completion:c]; return; }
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

const UIAccessibilityTraits UIAccessibilityTraitNone = 0, UIAccessibilityTraitButton = 1 << 0, UIAccessibilityTraitLink = 1 << 1, UIAccessibilityTraitImage = 1 << 2,
    UIAccessibilityTraitSelected = 1 << 3, UIAccessibilityTraitPlaysSound = 1 << 4, UIAccessibilityTraitKeyboardKey = 1 << 5, UIAccessibilityTraitStaticText = 1 << 6,
    UIAccessibilityTraitSummaryElement = 1 << 7, UIAccessibilityTraitNotEnabled = 1 << 8, UIAccessibilityTraitUpdatesFrequently = 1 << 9, UIAccessibilityTraitSearchField = 1 << 10,
    UIAccessibilityTraitStartsMediaSession = 1 << 11, UIAccessibilityTraitAdjustable = 1 << 12, UIAccessibilityTraitAllowsDirectInteraction = 1 << 13,
    UIAccessibilityTraitCausesPageTurn = 1 << 14, UIAccessibilityTraitTabBar = 1 << 15, UIAccessibilityTraitHeader = 1 << 16, UIAccessibilityTraitToggleButton = 1ull << 53, UIAccessibilityTraitSupportsZoom = 1ull << 54;
static char kSpeaks;
BOOL SIMSpeaks(id v, BOOL usual) { NSNumber *n = objc_getAssociatedObject(v, &kSpeaks); return n ? n.boolValue : usual; }
@implementation NSObject (UIAccessibility)
- (UIAccessibilityExpandedStatus)accessibilityExpandedStatus { return [objc_getAssociatedObject(self, @selector(accessibilityExpandedStatus)) integerValue]; }
- (void)setAccessibilityExpandedStatus:(UIAccessibilityExpandedStatus)s { objc_setAssociatedObject(self, @selector(accessibilityExpandedStatus), @(s), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (UIAccessibilityTraits)accessibilityTraits { return [objc_getAssociatedObject(self, @selector(accessibilityTraits)) unsignedLongLongValue]; }
- (void)setAccessibilityTraits:(UIAccessibilityTraits)t { objc_setAssociatedObject(self, @selector(accessibilityTraits), @(t), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
#define ASSOCIATED(type, get, set) \
  - (type)get { return objc_getAssociatedObject(self, @selector(get)); } \
  - (void)set:(type)v { objc_setAssociatedObject(self, @selector(get), v, OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (BOOL)accessibilityViewIsModal { return [objc_getAssociatedObject(self, @selector(accessibilityViewIsModal)) boolValue]; }
- (void)setAccessibilityViewIsModal:(BOOL)m { objc_setAssociatedObject(self, @selector(accessibilityViewIsModal), @(m), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
ASSOCIATED(NSString *, accessibilityLabel, setAccessibilityLabel)
ASSOCIATED(NSString *, accessibilityValue, setAccessibilityValue)
ASSOCIATED(NSString *, accessibilityHint, setAccessibilityHint)
ASSOCIATED(NSString *, accessibilityIdentifier, setAccessibilityIdentifier)
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, NO); }
- (void)setIsAccessibilityElement:(BOOL)v { objc_setAssociatedObject(self, &kSpeaks, @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end

@implementation UIViewReservedRegion
@end
@implementation UIView (UIReservedRegions)
- (NSArray *)reservedRegionsWithKind:(UIViewReservedRegionKind)k { return @[]; }
@end

// iOS 27 has a colour of its own for the cursor, unless the app chose a tint. Measured on iOS 27.2.
UIColor *SIMCaretColor(UIView *v) {
  BOOL own = v.simOwnTint || v.tintAdjustmentMode == UIViewTintAdjustmentModeDimmed;
  return own || SIMSystemVersion() < 26 ? v.tintColor : [UIColor colorWithRed:66 / 255.0 green:107 / 255.0 blue:242 / 255.0 alpha:1];
}
