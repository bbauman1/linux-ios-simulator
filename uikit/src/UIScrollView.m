#import "UIKitPrivate.h"
#import <objc/runtime.h>

const UIScrollViewDecelerationRate UIScrollViewDecelerationRateNormal = 0.998, UIScrollViewDecelerationRateFast = 0.99;

// How far content moves when dragged `x` past its edge, in a view `d` long:
// it follows at 0.55 speed at first and never goes beyond `d`.
static CGFloat RubberBand(CGFloat x, CGFloat d) { return d <= 0 ? 0 : (1 - 1 / (fabs(x) * 0.55 / d + 1)) * d * (x < 0 ? -1 : 1); }

// Motion along one axis: exponential decay, handing over to a critically
// damped spring at an edge or towards a chosen target.
typedef struct {
  BOOL active, spring;
  double t0, x0, v0, target;
  double w;  // the spring's speed, if not kSpring
  BOOL exact;  // slows down like a thrown scroll view, and ends on the target
} SIMAxis;
static const double kStiffSpring = 29;  // a wheel between two rows, measured on iOS 18.0 and 27.2
static const double kSpring = 10.4;  // 1/s; settles in roughly half a second

@implementation UIScrollEdgeEffectStyle
+ (UIScrollEdgeEffectStyle *)automaticStyle { static UIScrollEdgeEffectStyle *s; return s ?: (s = [self new]); }
+ (UIScrollEdgeEffectStyle *)softStyle { static UIScrollEdgeEffectStyle *s; return s ?: (s = [self new]); }
+ (UIScrollEdgeEffectStyle *)hardStyle { static UIScrollEdgeEffectStyle *s; return s ?: (s = [self new]); }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UIScrollEdgeEffect
- (UIScrollEdgeEffectStyle *)style { return _style ?: UIScrollEdgeEffectStyle.automaticStyle; }
@end
@interface UIScrollView (SIMEdgeEffects)
@end
@implementation UIScrollView (SIMEdgeEffects)
- (UIScrollEdgeEffect *)simEdge:(int)i {
  static char key;
  NSArray *all = objc_getAssociatedObject(self, &key);
  if (!all) objc_setAssociatedObject(self, &key, all = @[ [UIScrollEdgeEffect new], [UIScrollEdgeEffect new], [UIScrollEdgeEffect new], [UIScrollEdgeEffect new] ], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  return all[i];
}
@end
// SwiftUI's `safeAreaBar` over a UIKit scroll view: a veil from the edge of the holder to the end of the bar, where content is underneath.
static int gVeiling;  // as long as there are none, nobody has to look for them
@interface SIMBarVeils : NSObject
@end
@implementation SIMBarVeils {
@public
  UIView *_veils[2];
  UIEdgeInsets _bars;
}
- (instancetype)init { if ((self = [super init])) gVeiling++; return self; }
- (void)dealloc { gVeiling--; for (int i = 0; i < 2; i++) [_veils[i] removeFromSuperview]; }
- (BOOL)simShow:(int)i in:(UIView *)holder area:(CGRect)r {
  BOOL on = r.size.height > 0.5;
  if (on && !_veils[i]) { _veils[i] = [[UIView alloc] initWithFrame:r]; _veils[i].userInteractionEnabled = NO; }
  if (on && _veils[i].superview != holder) [holder addSubview:_veils[i]];
  if (on) { _veils[i].frame = r; SIMSetMaterial(_veils[i].layer, SR_MATERIAL_SCROLL_EDGE, holder.traitCollection, YES); }
  _veils[i].hidden = !on;
  return on;
}
@end
static const char kVeils;
@interface UIView (SIMBarVeils)
@end
@implementation UIView (SIMBarVeils)
- (UIScrollView *)simVeiledScroll {
  CGFloat w = self.bounds.size.width;
  for (UIView *v in self.subviews) {
    if (v.hidden || v.bounds.size.width < w / 2) continue;
    UIScrollView *s = [v isKindOfClass:[UIScrollView class]] ? (UIScrollView *)v : v.simVeiledScroll;
    if (s) return s;
  }
  return nil;
}
// At the top and the bottom how far the bars reach, and at the left the height of the one at the top without what is above it.
- (void)simVeilBars:(NSValue *)bars {
  UIEdgeInsets e = bars.UIEdgeInsetsValue;
  SIMBarVeils *all = objc_getAssociatedObject(self, &kVeils);
  if (e.top <= 0 && e.bottom <= 0) { if (all) objc_setAssociatedObject(self, &kVeils, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); return; }
  if (!all) objc_setAssociatedObject(self, &kVeils, all = [SIMBarVeils new], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  all->_bars = e;
  [self.simVeiledScroll simVeil];
}
@end

@interface UIScrollView () <UIGestureRecognizerDelegate>
@end
@implementation UIScrollView {
  SIMAxis _axis[2];
  BOOL _animating;  // setContentOffset:animated:
  CGSize _placedSize;  // the size that the offset was last checked for
  double _animStart; CGPoint _animFrom, _animTo;
  CGPoint _dragStart;
  int _lock;  // 1: horizontal only, 2: vertical only
  CALayer *_bars[2];
  UIView *_barViews[2];  // not in subviews; some apps ask for them by the names below
  double _barsUntil;
  BOOL _seenWindow;
  CGFloat _pinchFrom;
  CGFloat _ownScale;  // of one that zooms itself; 0 is 1
  CGPoint _pinchAt;  // the spot of the zoomed view under the fingers
  BOOL _rebase;      // the pan starts again from where the pinch left off
  BOOL _fits;        // setContentInset: places the content itself
  int _zoomAnimations;
  BOOL _own;         // the next setContentOffset: comes from a finger, momentum or an animation
  UIEdgeInsets _appliedInset;  // the inset the offset was last fitted to
}
- (CGFloat)simOwnTop {
  if (gVeiling) for (UIView *v = self.superview; v; v = v.superview) { SIMBarVeils *all = objc_getAssociatedObject(v, &kVeils); if (all) return all->_bars.left; }
  return self.contentInsetAdjustmentBehavior == UIScrollViewContentInsetAdjustmentNever ? 0 : MAX(0, _contentInset.top);
}
- (void)simVeil {
  _simVeiledTop = NO;
  if (!gVeiling) return;
  UIView *holder = self.superview;
  SIMBarVeils *all = nil;
  while (holder && !(all = objc_getAssociatedObject(holder, &kVeils))) holder = holder.superview;
  if (!all || holder.simVeiledScroll != self) return;
  CGRect b = holder.bounds;
  CGFloat start = [self convertPoint:CGPointZero toView:holder].y, end = start + _contentSize.height, top = all->_bars.top, bottom = b.size.height - all->_bars.bottom;
  _simVeiledTop = [all simShow:0 in:holder area:CGRectMake(0, 0, b.size.width, !self.topEdgeEffect.hidden && start < top - 0.5 ? top : 0)];
  // At the bottom iOS 27.2 draws none (test app 14-glass-uikit, page hosted-bars), unless it is asked for.
  BOOL asked = self.bottomEdgeEffect.style == UIScrollEdgeEffectStyle.hardStyle;
  for (UIResponder *r = self; r && !asked; r = r.nextResponder) asked = [r isKindOfClass:[UIViewController class]] && [(UIViewController *)r contentScrollViewForEdge:NSDirectionalRectEdgeBottom] == self;
  [all simShow:1 in:holder area:CGRectMake(0, bottom, b.size.width, asked && !self.bottomEdgeEffect.hidden && all->_bars.bottom > 0 && end > bottom + 0.5 ? b.size.height - bottom : 0)];
}
// Who hears of the scrolling. The scroll view of a page view controller adds its owner to the delegate that an app may set.
- (id)simDelegate { return _delegate; }
- (CGSize)visibleSize { return self.bounds.size; }
- (UIScrollEdgeEffect *)topEdgeEffect { return [self simEdge:0]; }
- (UIScrollEdgeEffect *)leftEdgeEffect { return [self simEdge:1]; }
- (UIScrollEdgeEffect *)bottomEdgeEffect { return [self simEdge:2]; }
- (UIScrollEdgeEffect *)rightEdgeEffect { return [self simEdge:3]; }
- (BOOL)touchesShouldBegin:(NSSet *)t withEvent:(UIEvent *)e inContentView:(UIView *)v { return YES; }
- (BOOL)touchesShouldCancelInContentView:(UIView *)v { return ![v isKindOfClass:UIControl.class]; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _bouncesVertically = _bouncesHorizontally = _transfersVerticalScrollingToParent = _transfersHorizontalScrollingToParent = YES;
    _scrollEnabled = _bounces = _scrollsToTop = _delaysContentTouches = _canCancelContentTouches = YES;
    _showsVerticalScrollIndicator = _showsHorizontalScrollIndicator = YES;
    _decelerationRate = UIScrollViewDecelerationRateNormal;
    _minimumZoomScale = _maximumZoomScale = 1;
    _bouncesZoom = _automaticallyAdjustsScrollIndicatorInsets = YES;
    self.clipsToBounds = YES;
    _panGestureRecognizer = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(simPan:)];
    [self addGestureRecognizer:_panGestureRecognizer];
    for (int i = 0; i < 2; i++) {
      _barViews[i] = [[UIView alloc] initWithFrame:CGRectZero];
      _barViews[i].userInteractionEnabled = NO;
      CALayer *l = _barViews[i].layer;
      l.simFollowsViews = l.simInternal = YES;
      l.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35].CGColor;
      l.cornerRadius = 1.5;
      l.zPosition = 1e6;
      l.opacity = 0;
      _bars[i] = l;
      [self.layer addSublayer:l];
    }
  }
  return self;
}

#pragma mark Geometry
- (CGPoint)contentOffset { return self.bounds.origin; }
- (void)setContentOffset:(CGPoint)o {
  if (_own) { _own = NO; [self simApply:o]; return; }
  [self simStop];
  [self simApply:o];
}
// Moves by fingers, momentum and animations go through the setter too, as at Apple, where apps override it to follow them. Only an app's own call stops the motion.
- (void)simMoveTo:(CGPoint)o {
  if (CGPointEqualToPoint(self.bounds.origin, o)) return;
  _own = YES;
  self.contentOffset = o;
  _own = NO;
}
// Fingers, their momentum and animations move the content by whole pixels, so what was drawn for it stays sharp. Where they end is exact.
- (void)simGlideTo:(CGPoint)o {
  CGPoint was = self.contentOffset, lo = self.simMin, hi = self.simMax;
  CGFloat scale = self.window.screen.scale ?: UIScreen.mainScreen.scale;
  CGFloat (^whole)(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat) = ^(CGFloat x, CGFloat was, CGFloat lo, CGFloat hi, CGFloat end) {
    return x == was || x == lo || x == hi || x == end ? x : round(x * scale) / scale;
  };
  [self simMoveTo:CGPointMake(whole(o.x, was.x, lo.x, hi.x, _axis[0].target), whole(o.y, was.y, lo.y, hi.y, _axis[1].target))];
}
- (void)simApply:(CGPoint)o {
  CGRect b = self.bounds;
  if (CGPointEqualToPoint(b.origin, o)) return;
  CGFloat by = o.y - b.origin.y;
  b.origin = o;
  self.bounds = b;
  if (_simHasPinned) [self simMarkLayoutDirty];
  [self setNeedsLayout];
  [self simPlaceBars];
  [self simVeil];
  [_simBarOwner simContentScrolled:self];
  [_simRefresh simFollow];
  if (_simBarOwner && (self.dragging || self.decelerating)) [self.simTabs simScrolled:self by:by];
  id<UIScrollViewDelegate> d = self.simDelegate;
  if ([d respondsToSelector:@selector(scrollViewDidScroll:)]) [d scrollViewDidScroll:self];
}
- (void)setContentSize:(CGSize)s {
  _contentSize = s;
  [self simInsetsMayHaveChanged];
  [self simPlaceBars];
  [self simVeil];
  if (_simBarOwner && self.window) [self.simTabs simUpdateBackground];
}
- (UITabBarController *)simTabs { return [_simBarOwner isKindOfClass:[UITabBarController class]] ? (UITabBarController *)_simBarOwner : _simBarOwner.tabBarController; }
// An app's own inset moves content only as far as it must: an offset that is still possible stays.
- (void)setContentInset:(UIEdgeInsets)i {
  _contentInset = i;
  CGSize room = self.bounds.size;
  if (_contentSize.height <= 0 || room.height <= 0) { [self simInsetsMayHaveChanged]; return; }
  CGPoint o = self.contentOffset;
  _fits = YES;
  [self simInsetsMayHaveChanged];
  _fits = NO;
  UIEdgeInsets now = _appliedInset;
  if (self.dragging || self.decelerating || _animating || !CGPointEqualToPoint(o, self.contentOffset)) return;
  o.y = MAX(-now.top, MIN(o.y, _contentSize.height + now.bottom - room.height));
  o.x = MAX(-now.left, MIN(o.x, _contentSize.width + now.right - room.width));
  [self simMoveTo:o];
}
// Content resting at its top stays there when the safe area changes.
- (void)simInsetsMayHaveChanged {
  if (_seenWindow && !self.window) return;  // off screen there is no safe area; it is caught up with on return
  UIEdgeInsets old = _appliedInset, now = self.adjustedContentInset;
  // With room for the safe area, it has to hear when a view around it moves: a card that slides in from above loses that room on its way.
  if (!self.simReads && (now.top != _contentInset.top || now.bottom != _contentInset.bottom)) for (UIView *v = self; v; v = v.superview) v.simReads = YES;
  if (UIEdgeInsetsEqualToEdgeInsets(old, now)) return;
  _appliedInset = now;
  [self adjustedContentInsetDidChange];
  if ([self.simDelegate respondsToSelector:@selector(scrollViewDidChangeAdjustedContentInset:)]) [self.simDelegate scrollViewDidChangeAdjustedContentInset:self];
  if (_fits) return;
  CGPoint o = self.contentOffset;
  if (o.y == -old.top) o.y = -now.top;
  if (o.x == -old.left) o.x = -now.left;
  if (!_dragging) [self simMoveTo:o];
}
- (UIEdgeInsets)adjustedContentInset {
  UIEdgeInsets i = _contentInset;
  i.top += _simRefresh.simRoom;
  if (_contentInsetAdjustmentBehavior == UIScrollViewContentInsetAdjustmentNever) return i;
  UIEdgeInsets s = self.safeAreaInsets;
  BOOL all = _contentInsetAdjustmentBehavior == UIScrollViewContentInsetAdjustmentAlways;
  // Room for the bars only where the content scrolls up and down, or in a navigation controller, whatever the content there.
  BOOL vertical = _contentSize.height > self.bounds.size.height || _alwaysBounceVertical || _simRefresh ||
                  (_contentInsetAdjustmentBehavior == UIScrollViewContentInsetAdjustmentAutomatic && [_simBarOwner isKindOfClass:[UINavigationController class]]);
  if (all || vertical) { i.top += s.top; i.bottom += MAX(s.bottom, _simKeyboardInset); }
  if (all || _contentSize.width > self.bounds.size.width || _alwaysBounceHorizontal) { i.left += s.left; i.right += s.right; }
  return i;
}
- (void)simSetWindow:(UIWindow *)w {
  [super simSetWindow:w];
  if (w) { _seenWindow = YES; [self simInsetsMayHaveChanged]; }
}
- (void)setFrame:(CGRect)f {
  [super setFrame:f];
  if (_panGestureRecognizer) { [self simInsetsMayHaveChanged]; [self simSizeMayHaveChanged]; [self simPlaceBars]; }
}
// An offset that the new size doesn't allow goes to the nearest one it does, such as "the end" worked out while the view had no height yet.
- (void)simSizeMayHaveChanged {
  CGSize size = self.bounds.size;
  if (CGSizeEqualToSize(size, _placedSize)) return;
  _placedSize = size;
  if (size.width <= 0 || size.height <= 0 || _contentSize.width <= 0 || _contentSize.height <= 0) return;
  if (self.dragging || self.decelerating || _animating) return;
  CGPoint o = self.contentOffset, lo = self.simMin, hi = self.simMax;
  [self simMoveTo:CGPointMake(MAX(lo.x, MIN(hi.x, o.x)), MAX(lo.y, MIN(hi.y, o.y)))];
}
- (void)layoutSubviews {
  [super layoutSubviews];
  [_simRefresh simFollow];
  [self simInsetsMayHaveChanged];  // Auto Layout moves the view without setFrame:
  [self simSizeMayHaveChanged];
}
- (CGPoint)simMin { UIEdgeInsets i = self.adjustedContentInset; return CGPointMake(-i.left, -i.top - _simTopSlack); }
- (CGPoint)simMax {
  UIEdgeInsets i = self.adjustedContentInset;
  CGSize v = self.bounds.size;
  CGPoint lo = self.simMin;
  CGPoint hi = CGPointMake(MAX(lo.x, _contentSize.width + i.right - v.width), MAX(lo.y, _contentSize.height + i.bottom - v.height));
  // Content that ends while a large title is folding away can still fold it all the way.
  CGFloat large = [_simBarOwner simLargeHeight] + [_simBarOwner simSearchFold], closed = i.top + _simTopSlack - large;
  if (large > 0 && hi.y > lo.y && hi.y < -closed) hi.y = -closed;
  return hi;
}
- (BOOL)simCanScroll:(int)axis {
  CGPoint lo = self.simMin, hi = self.simMax;
  return axis == 0 ? hi.x > lo.x || ([self simBounces:0] && _alwaysBounceHorizontal) : hi.y > lo.y || ([self simBounces:1] && (_alwaysBounceVertical || _simRefresh));
}

#pragma mark Dragging
@synthesize tracking = _tracking;
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
  if (g == _pinchGestureRecognizer) return [self simCanZoom];
  if (g != _panGestureRecognizer) return [super gestureRecognizerShouldBegin:g];
  if (!_scrollEnabled) return NO;
  // Leave a drag along the other axis to an enclosing scroll view.
  CGPoint v = [_panGestureRecognizer velocityInView:nil];
  for (UIView *p = self.superview; p; p = p.superview) if ([p isKindOfClass:[UIDropShadowView class]] && ((UIDropShadowView *)p).simWants && ((UIDropShadowView *)p).simWants(self, v)) return NO;
  return [self simCanScroll:fabs(v.x) > fabs(v.y) ? 0 : 1];
}
// Called by the window for a touch anywhere inside: a finger down stops the motion.
- (void)simTouchDown {
  _tracking = YES;
  if (!_axis[0].active && !_axis[1].active && !_animating) return;
  BOOL was = _decelerating;
  [self simStop];
  if (was) [self simEndDecelerating];
}
// Another recognizer that took the touch ends the tracking, although the finger is still down.
- (BOOL)isTracking { return _tracking && _scrollEnabled && _panGestureRecognizer.state != UIGestureRecognizerStateFailed; }
- (void)simTouchUp {
  _tracking = NO;
  if (!_dragging) [self simSettle];  // the finger caught it mid-bounce
}
- (void)simPan:(UIPanGestureRecognizer *)g {
  if (_zooming) {  // the pinch moves the content too
    if (g.state == UIGestureRecognizerStateBegan) { _dragging = YES; if ([self.simDelegate respondsToSelector:@selector(scrollViewWillBeginDragging:)]) [self.simDelegate scrollViewWillBeginDragging:self]; }
    if (g.state >= UIGestureRecognizerStateEnded) { _dragging = NO; if ([self.simDelegate respondsToSelector:@selector(scrollViewDidEndDragging:willDecelerate:)]) [self.simDelegate scrollViewDidEndDragging:self willDecelerate:NO]; }
    _rebase = YES;
    return;
  }
  if (_rebase) { [g setTranslation:CGPointZero inView:nil]; _dragStart = [self simUnband:self.contentOffset]; _rebase = NO; }
  id<UIScrollViewDelegate> d = self.simDelegate;
  CGPoint t = [g translationInView:nil];
  switch (g.state) {
    case UIGestureRecognizerStateBegan: {
      _dragging = YES;
      if (_keyboardDismissMode != UIScrollViewKeyboardDismissModeNone && [(UIView *)UIApplication.sharedApplication.simFirstResponder isKindOfClass:[UIView class]] && ![self isDescendantOfView:(UIView *)UIApplication.sharedApplication.simFirstResponder]) [self.window endEditing:YES];
      CGPoint v = [g velocityInView:nil];
      _lock = !_directionalLockEnabled ? 0 : fabs(v.x) > fabs(v.y) ? 1 : 2;
      _dragStart = [self simUnband:self.contentOffset];
      if ([d respondsToSelector:@selector(scrollViewWillBeginDragging:)]) [d scrollViewWillBeginDragging:self];
      [self simDragBy:t];
      break;
    }
    case UIGestureRecognizerStateChanged: [self simDragBy:t]; break;
    case UIGestureRecognizerStateEnded: [self simDragBy:t]; [self simRelease:[g velocityInView:nil]]; break;
    case UIGestureRecognizerStateCancelled: [self simRelease:CGPointZero]; break;
    default: break;
  }
}
- (BOOL)simBounces:(int)i { return _bounces && (i ? _bouncesVertically : _bouncesHorizontally); }
- (CGFloat)simBand:(CGFloat)x lo:(CGFloat)lo hi:(CGFloat)hi view:(CGFloat)d axis:(int)i {
  if (x >= lo && x <= hi) return x;
  CGFloat edge = x < lo ? lo : hi;
  return [self simBounces:i] ? edge + RubberBand(x - edge, d) : edge;
}
// The finger offset that would show this content offset; the inverse of simBand.
- (CGPoint)simUnband:(CGPoint)o {
  CGPoint lo = self.simFree, hi = self.simMax;
  CGSize s = self.bounds.size;
  CGFloat (^f)(CGFloat, CGFloat, CGFloat, CGFloat) = ^(CGFloat x, CGFloat a, CGFloat b, CGFloat d) {
    if (x >= a && x <= b) return x;
    CGFloat edge = x < a ? a : b, y = MIN(fabs(x - edge), d * 0.999);
    CGFloat raw = d <= 0 ? 0 : (1 / (1 - y / d) - 1) * d / 0.55;
    return edge + (x < edge ? -raw : raw);
  };
  return CGPointMake(f(o.x, lo.x, hi.x, s.width), f(o.y, lo.y, hi.y, s.height));
}
// How far a finger moves the content without any resistance. The room of the refresh control counts, before it refreshes too.
- (CGPoint)simFree { CGPoint lo = self.simMin; lo.y -= _simRefresh.simFreeRoom; return lo; }
- (void)simDragBy:(CGPoint)t {
  CGPoint lo = self.simFree, hi = self.simMax, o = self.contentOffset;
  CGSize s = self.bounds.size;
  if (_lock != 2 && [self simCanScroll:0]) o.x = [self simBand:_dragStart.x - t.x lo:lo.x hi:hi.x view:s.width axis:0];
  if (_lock != 1 && [self simCanScroll:1]) o.y = [self simBand:_dragStart.y - t.y lo:lo.y hi:hi.y view:s.height axis:1];
  [self simGlideTo:o];
  [_simRefresh simDragged];
}
- (void)simKeepPlace:(void (^)(void))change {
  change();
  if (_dragging) { CGPoint u = [self simUnband:self.contentOffset], t = [_panGestureRecognizer translationInView:nil]; _dragStart = CGPointMake(u.x + t.x, u.y + t.y); }
}
- (void)simRefreshRoomChanged:(BOOL)back {
  CGFloat rest = self.simMin.y;
  _appliedInset = self.adjustedContentInset;
  [self setNeedsLayout];
  [_simRefresh simFollow];
  if (_dragging) [self simKeepPlace:^{}];
  else if (back && self.contentOffset.y < rest) [self setContentOffset:CGPointMake(self.contentOffset.x, rest) animated:YES];
}
- (void)simRelease:(CGPoint)finger {
  id<UIScrollViewDelegate> d = self.simDelegate;
  _dragging = NO;
  double v[2] = {_lock != 2 && [self simCanScroll:0] ? -finger.x : 0, _lock != 1 && [self simCanScroll:1] ? -finger.y : 0};
  CGPoint o = self.contentOffset, lo = self.simMin, hi = self.simMax;
  double at[2] = {o.x, o.y}, mn[2] = {lo.x, lo.y}, mx[2] = {hi.x, hi.y}, page[2] = {self.bounds.size.width, self.bounds.size.height}, to[2];
  double k = -1000 * log(_decelerationRate);  // decay per second
  for (int i = 0; i < 2; i++) {
    if (fabs(v[i]) < (self.simStiffWithin > 0 ? 100 : 20)) v[i] = 0;  // at 64 points a second a wheel isn't thrown yet (measured on iOS 18.0); where it starts to be lies above
    to[i] = at[i] + (v[i] - copysign(v[i] ? 10 : 0, v[i])) / k;  // it stops once it is slower than 10 points a second
    if (_pagingEnabled && page[i] > 0) {
      double here = (at[i] - mn[i]) / page[i];
      double p = fabs(v[i]) > 200 ? (v[i] > 0 ? floor(here) + 1 : ceil(here) - 1) : round(here);
      to[i] = mn[i] + p * page[i];
    }
    to[i] = MAX(mn[i], MIN(mx[i], to[i]));
  }
  CGPoint natural = CGPointMake(to[0], to[1]), target = natural;
  if ([d respondsToSelector:@selector(scrollViewWillEndDragging:withVelocity:targetContentOffset:)])
    [d scrollViewWillEndDragging:self withVelocity:CGPointMake(v[0] / 1000, v[1] / 1000) targetContentOffset:&target];
  // A large title, and a search field that folds, end up fully open or fully closed.
  CGFloat title = [_simBarOwner simLargeHeight], large = title + [_simBarOwner simSearchFold], closed = self.adjustedContentInset.top + _simTopSlack - large;
  if (large > 0 && target.y > -closed - large && target.y < -closed && hi.y >= -closed - 1e-6) {
    CGFloat open = -closed - target.y, from = open > title ? title : 0, to = open > title ? large : title;
    target.y = -closed - (open > (from + to) / 2 ? to : from);
  }
  double tt[2] = {target.x, target.y}, now = SIMNow();
  BOOL moving = NO;
  for (int i = 0; i < 2; i++) {
    BOOL chosen = _pagingEnabled || tt[i] != to[i], outside = at[i] < mn[i] || at[i] > mx[i];
    BOOL go = v[i] != 0 || outside || (chosen && tt[i] != at[i]);
    if (![self simBounces:i] && !chosen && ((at[i] <= mn[i] && v[i] < 0) || (at[i] >= mx[i] && v[i] > 0))) go = NO;
    _axis[i] = (SIMAxis){go, chosen || outside, now, at[i], v[i], outside && !chosen ? (at[i] < mn[i] ? mn[i] : mx[i]) : tt[i]};
    if (self.simStiffWithin <= 0 || !go || (outside && !chosen)) { moving |= go; continue; }
    double way = tt[i] - at[i];
    // Measured on iOS 18.0 and 27.2: a thrown wheel coasts to its row, which it reaches as it gets slower than 10 points a second.
    if (!outside && v[i] * way > 0) _axis[i] = (SIMAxis){.active = YES, .exact = YES, .t0 = now, .x0 = at[i], .v0 = way * k + copysign(10, way), .target = tt[i]};
    else _axis[i].w = kStiffSpring;
    moving |= go;
  }
  if ([d respondsToSelector:@selector(scrollViewDidEndDragging:willDecelerate:)]) [d scrollViewDidEndDragging:self willDecelerate:moving];
  if (!moving) { [self simShowBarsFor:0.4]; return; }
  _decelerating = YES;
  if ([d respondsToSelector:@selector(scrollViewWillBeginDecelerating:)]) [d scrollViewWillBeginDecelerating:self];
  SIMAddFrameClient((id<SIMFrameClient>)self);
}
- (CGFloat)simStiffWithin { return 0; }  // the height of a wheel's rows; wheels come to rest in their own way
- (void)simStayInside {
  CGPoint o = self.contentOffset, lo = self.simMin, hi = self.simMax;
  if (_dragging || o.y <= hi.y || o.y <= lo.y) return;
  _decelerating = _animating = NO;
  self.contentOffset = CGPointMake(o.x, MAX(lo.y, hi.y));
}
- (void)simSettle {
  CGPoint o = self.contentOffset, lo = self.simMin, hi = self.simMax;
  if (_decelerating || _animating || (o.x >= lo.x && o.x <= hi.x && o.y >= lo.y && o.y <= hi.y)) return;
  double now = SIMNow();
  _axis[0] = (SIMAxis){YES, YES, now, o.x, 0, MAX(lo.x, MIN(hi.x, o.x))};
  _axis[1] = (SIMAxis){YES, YES, now, o.y, 0, MAX(lo.y, MIN(hi.y, o.y))};
  _decelerating = YES;
  SIMAddFrameClient((id<SIMFrameClient>)self);
}
- (void)simStop { _axis[0].active = _axis[1].active = _decelerating = _animating = NO; }
- (void)simEndDecelerating {
  _decelerating = NO;
  id<UIScrollViewDelegate> d = self.simDelegate;
  if ([d respondsToSelector:@selector(scrollViewDidEndDecelerating:)]) [d scrollViewDidEndDecelerating:self];
}

#pragma mark Motion
- (double)simStep:(int)i at:(double)now lo:(double)lo hi:(double)hi {
  SIMAxis *a = &_axis[i];
  double t = now - a->t0, k = -1000 * log(_decelerationRate);
  if (!a->spring) {
    double x = a->x0 + a->v0 / k * (1 - exp(-k * t)), v = a->v0 * exp(-k * t);
    if (a->exact) { if (fabs(v) > 10) return x; a->active = NO; return a->target; }
    if (x >= lo && x <= hi) { if (fabs(v) < 10) a->active = NO; return x; }
    double edge = x < lo ? lo : hi;
    if (![self simBounces:i]) { a->active = NO; return edge; }
    // Work out when it crossed the edge, and let the spring take over from there.
    double left = 1 - (edge - a->x0) * k / a->v0;
    double hit = left > 0 ? -log(left) / k : t;
    *a = (SIMAxis){YES, YES, a->t0 + hit, edge, a->v0 * exp(-k * hit), edge};
    t = now - a->t0;
  }
  double w = a->w ?: kSpring, d = a->x0 - a->target, x = a->target + (d + (a->v0 + w * d) * t) * exp(-w * t);
  double speed = (a->v0 - (a->v0 + w * d) * w * t) * exp(-w * t);
  if (fabs(x - a->target) < 0.2 && fabs(speed) < 5) { a->active = NO; return a->target; }
  return x;
}
// In points per millisecond, as the delegate gets it. Apps read these two through key-value coding.
- (double)simVelocity:(int)i {
  if (_dragging) { CGPoint v = [_panGestureRecognizer velocityInView:nil]; return _lock == 2 - i ? 0 : -(i ? v.y : v.x) / 1000; }
  const SIMAxis a = _axis[i];
  if (!a.active) return 0;
  double t = SIMNow() - a.t0, d = a.x0 - a.target, k = -1000 * log(_decelerationRate), w = a.w ?: kSpring;
  return (a.spring ? (a.v0 - (a.v0 + w * d) * w * t) * exp(-w * t) : a.v0 * exp(-k * t)) / 1000;
}
- (double)_horizontalVelocity { return [self simVelocity:0]; }
- (double)_verticalVelocity { return [self simVelocity:1]; }
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  CGPoint o = self.contentOffset;
  if (_animating) {
    double p = MIN(1, (now - _animStart) / 0.3), e = p * p * (3 - 2 * p);
    if (p >= 1) _animating = NO;
    if (p >= 1) [self simMoveTo:_animTo];
    else [self simGlideTo:CGPointMake(_animFrom.x + (_animTo.x - _animFrom.x) * e, _animFrom.y + (_animTo.y - _animFrom.y) * e)];
    if (p >= 1) {
      id<UIScrollViewDelegate> d = self.simDelegate;
      if ([d respondsToSelector:@selector(scrollViewDidEndScrollingAnimation:)]) [d scrollViewDidEndScrollingAnimation:self];
    }
  } else if (_axis[0].active || _axis[1].active) {
    CGPoint lo = self.simMin, hi = self.simMax;
    if (_axis[0].active) o.x = [self simStep:0 at:now lo:lo.x hi:hi.x];
    if (_axis[1].active) o.y = [self simStep:1 at:now lo:lo.y hi:hi.y];
    BOOL done = !_axis[0].active && !_axis[1].active;
    [self simGlideTo:o];
    if (done && _decelerating) [self simEndDecelerating];
  }
  if (_barsUntil && !_dragging && !_decelerating && !_animating && now >= _barsUntil) {
    _barsUntil = 0;
    [UIView animateWithDuration:0.25 animations:^{ self->_bars[0].opacity = self->_bars[1].opacity = 0; }];
  }
  return _axis[0].active || _axis[1].active || _animating || _barsUntil > 0;
}
- (void)setContentOffset:(CGPoint)o animated:(BOOL)animated {
  if (!animated) { [self setContentOffset:o]; return; }
  [self simStop];
  if (CGPointEqualToPoint(o, self.contentOffset)) return;
  if (!self.window) {  // Measured: before the page is on screen it happens inside the call, and the delegate hears of the end at once.
    [self simMoveTo:o];
    id<UIScrollViewDelegate> d = self.simDelegate;
    if ([d respondsToSelector:@selector(scrollViewDidEndScrollingAnimation:)]) [d scrollViewDidEndScrollingAnimation:self];
    return;
  }
  _animating = YES; _animStart = SIMNow(); _animFrom = self.contentOffset; _animTo = o;
  SIMAddFrameClient((id<SIMFrameClient>)self);
}
- (void)scrollRectToVisible:(CGRect)r animated:(BOOL)animated {
  UIEdgeInsets i = self.adjustedContentInset;
  CGRect v = UIEdgeInsetsInsetRect(self.bounds, i);
  CGPoint o = self.contentOffset, lo = self.simMin, hi = self.simMax;
  if (CGRectGetMaxX(r) > CGRectGetMaxX(v)) o.x += CGRectGetMaxX(r) - CGRectGetMaxX(v);
  if (CGRectGetMinX(r) < CGRectGetMinX(v)) o.x += CGRectGetMinX(r) - CGRectGetMinX(v);
  if (CGRectGetMaxY(r) > CGRectGetMaxY(v)) o.y += CGRectGetMaxY(r) - CGRectGetMaxY(v);
  if (CGRectGetMinY(r) < CGRectGetMinY(v)) o.y += CGRectGetMinY(r) - CGRectGetMinY(v);
  [self setContentOffset:CGPointMake(MAX(lo.x, MIN(hi.x, o.x)), MAX(lo.y, MIN(hi.y, o.y))) animated:animated];
}

#pragma mark Zooming
- (BOOL)simCanZoom { return _simZoomsItself || [self simZoomView]; }
- (CGPoint)simSpot:(CGPoint)p in:(UIView *)v { CGFloat s = self.zoomScale; return _simZoomsItself ? CGPointMake(p.x / s, p.y / s) : [v convertPoint:p fromView:self]; }
- (UIView *)simZoomView { if (_simZoomsItself) return nil; id<UIScrollViewDelegate> d = self.simDelegate; return [d respondsToSelector:@selector(viewForZoomingInScrollView:)] ? [d viewForZoomingInScrollView:self] : nil; }
- (void)simZoomRangeChanged {
  BOOL can = _maximumZoomScale > _minimumZoomScale;
  if (can && !_pinchGestureRecognizer) {
    _pinchGestureRecognizer = [[UIPinchGestureRecognizer alloc] initWithTarget:self action:@selector(simPinch:)];
    _pinchGestureRecognizer.delegate = (id<UIGestureRecognizerDelegate>)self;  // As on Apple, apps aren't told that it is one: their own views declare it themselves.
    [self addGestureRecognizer:_pinchGestureRecognizer];
  } else if (!can && _pinchGestureRecognizer) { [self removeGestureRecognizer:_pinchGestureRecognizer]; _pinchGestureRecognizer = nil; }
}
- (void)setMinimumZoomScale:(CGFloat)s { _minimumZoomScale = s; [self simZoomRangeChanged]; }
- (void)setMaximumZoomScale:(CGFloat)s { _maximumZoomScale = s; [self simZoomRangeChanged]; }
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)o { return g == _pinchGestureRecognizer && o == _panGestureRecognizer; }
- (CGFloat)zoomScale { if (_simZoomsItself) return _ownScale ?: 1; UIView *v = [self simZoomView]; return v ? v.transform.a : 1; }
- (void)setZoomScale:(CGFloat)s { [self setZoomScale:s animated:NO]; }
// Scales the view from its top left corner, and scrolls so that a spot in it, in its own coordinates, shows at a place in our frame.
- (void)simZoom:(CGFloat)s spot:(CGPoint)spot at:(CGPoint)at inside:(BOOL)inside {
  UIView *v = [self simZoomView];
  if (![self simCanZoom] || s <= 0) return;
  CGPoint corner = v ? v.frame.origin : CGPointZero;
  if (v) {
    v.transform = CGAffineTransformMakeScale(s, s);
    CGRect f = v.frame;
    v.center = CGPointMake(v.center.x + corner.x - f.origin.x, v.center.y + corner.y - f.origin.y);
    _contentSize = f.size;
  } else {
    CGFloat grows = s / self.zoomScale;
    _contentSize = CGSizeMake(_contentSize.width * grows, _contentSize.height * grows);
    _ownScale = s;
  }
  CGRect b = v ? v.bounds : CGRectZero;
  CGPoint o = CGPointMake(corner.x + (spot.x - b.origin.x) * s - at.x, corner.y + (spot.y - b.origin.y) * s - at.y), lo = self.simMin, hi = self.simMax;
  CGSize z = self.bounds.size;
  if (inside) o = CGPointMake(MAX(lo.x, MIN(hi.x, o.x)), MAX(lo.y, MIN(hi.y, o.y)));
  else o = CGPointMake([self simBand:o.x lo:lo.x hi:hi.x view:z.width axis:0], [self simBand:o.y lo:lo.y hi:hi.y view:z.height axis:1]);
  [self simMoveTo:o];
  [self setNeedsLayout];
  [self simPlaceBars];
  if ([self.simDelegate respondsToSelector:@selector(scrollViewDidZoom:)]) [self.simDelegate scrollViewDidZoom:self];
}
- (void)simZoomTo:(CGFloat)s spot:(CGPoint)spot at:(CGPoint)at animated:(BOOL)animated {
  s = MAX(_minimumZoomScale, MIN(_maximumZoomScale, s));
  UIView *v = [self simZoomView];
  if (![self simCanZoom]) return;
  [self simStop];
  if (!animated) { [self simZoom:s spot:spot at:at inside:YES]; return; }
  id<UIScrollViewDelegate> d = self.simDelegate;
  _zoomAnimations++;
  [UIView animateWithDuration:0.3 delay:0 options:UIViewAnimationOptionAllowUserInteraction animations:^{ [self simZoom:s spot:spot at:at inside:YES]; } completion:^(BOOL done) {
    self->_zoomAnimations--;
    self->_zoomBouncing = NO;
    if ([d respondsToSelector:@selector(scrollViewDidEndZooming:withView:atScale:)]) [d scrollViewDidEndZooming:self withView:v atScale:self.zoomScale];
  }];
}
- (void)setZoomScale:(CGFloat)s animated:(BOOL)animated {
  // No news for the delegate, or one that sets the scale of several canvases alike, as they zoom, would never end.
  if (!animated && MAX(_minimumZoomScale, MIN(_maximumZoomScale, s)) == self.zoomScale) return;
  CGRect b = self.bounds;
  UIView *v = [self simZoomView];
  id<UIScrollViewDelegate> d = self.simDelegate;
  if (animated && [self simCanZoom] && [d respondsToSelector:@selector(scrollViewWillBeginZooming:withView:)]) [d scrollViewWillBeginZooming:self withView:v];  // measured
  CGPoint middle = CGPointMake(CGRectGetMidX(b), CGRectGetMidY(b));
  [self simZoomTo:s spot:[self simSpot:middle in:v] at:CGPointMake(b.size.width / 2, b.size.height / 2) animated:animated];
}
- (void)zoomToRect:(CGRect)r animated:(BOOL)animated {
  CGSize b = self.bounds.size;
  if (r.size.width <= 0 || r.size.height <= 0) return;
  [self simZoomTo:MIN(b.width / r.size.width, b.height / r.size.height) spot:CGPointMake(CGRectGetMidX(r), CGRectGetMidY(r)) at:CGPointMake(b.width / 2, b.height / 2) animated:animated];
}
- (void)simPinch:(UIPinchGestureRecognizer *)g {
  UIView *v = [self simZoomView];
  id<UIScrollViewDelegate> d = self.simDelegate;
  CGPoint p = [g locationInView:self], at = CGPointMake(p.x - self.bounds.origin.x, p.y - self.bounds.origin.y);
  if (g.state == UIGestureRecognizerStateBegan) {
    [self simStop];
    _zooming = _rebase = YES;
    _pinchFrom = self.zoomScale;
    _pinchAt = [self simSpot:p in:v];
    if ([d respondsToSelector:@selector(scrollViewWillBeginZooming:withView:)]) [d scrollViewWillBeginZooming:self withView:v];
  } else if (g.state == UIGestureRecognizerStateChanged) {
    // Past its limits the view follows less and less. How much less is an estimate.
    CGFloat s = _pinchFrom * g.scale, edge = MAX(_minimumZoomScale, MIN(_maximumZoomScale, s));
    if (s != edge) s = _bouncesZoom && edge > 0 ? edge * pow(s / edge, 0.35) : edge;
    [self simZoom:s spot:_pinchAt at:at inside:NO];
  } else if (g.state >= UIGestureRecognizerStateEnded && _zooming) {
    _zooming = NO;
    CGFloat s = self.zoomScale;
    CGPoint o = self.contentOffset, lo = self.simMin, hi = self.simMax;
    BOOL outside = s < _minimumZoomScale - 1e-6 || s > _maximumZoomScale + 1e-6;
    if (outside || o.x < lo.x || o.x > hi.x || o.y < lo.y || o.y > hi.y) { _zoomBouncing = outside; [self simZoomTo:s spot:_pinchAt at:at animated:YES]; }
    else if ([d respondsToSelector:@selector(scrollViewDidEndZooming:withView:atScale:)]) [d scrollViewDidEndZooming:self withView:v atScale:s];
  }
}

#pragma mark Indicators

- (UIView *)_horizontalScrollIndicator { return _barViews[0]; }
- (UIView *)_verticalScrollIndicator { return _barViews[1]; }
- (void)adjustedContentInsetDidChange {}
- (UIEdgeInsets)scrollIndicatorInsets { return _verticalScrollIndicatorInsets; }
- (void)setScrollIndicatorInsets:(UIEdgeInsets)i { _verticalScrollIndicatorInsets = _horizontalScrollIndicatorInsets = i; [self simPlaceBars]; }
- (void)setVerticalScrollIndicatorInsets:(UIEdgeInsets)i { _verticalScrollIndicatorInsets = i; [self simPlaceBars]; }
- (void)setHorizontalScrollIndicatorInsets:(UIEdgeInsets)i { _horizontalScrollIndicatorInsets = i; [self simPlaceBars]; }
- (void)setIndicatorStyle:(UIScrollViewIndicatorStyle)s {
  _indicatorStyle = s;
  for (int i = 0; i < 2; i++) _bars[i].backgroundColor = [UIColor colorWithWhite:s == UIScrollViewIndicatorStyleWhite ? 1 : 0 alpha:0.35].CGColor;
}
- (BOOL)isScrollAnimating { return _animating; }
- (BOOL)isZoomAnimating { return _zoomAnimations > 0; }
- (void)stopScrollingAndZooming { [self simStop]; }
- (void)withScrollIndicatorsShownForContentOffsetChanges:(void (^)(void))changes { changes(); [self flashScrollIndicators]; }
- (void)flashScrollIndicators {
  [self simPlaceBars];
  CGSize b = self.bounds.size;
  if (_showsHorizontalScrollIndicator && _contentSize.width > b.width) _bars[0].opacity = 1;
  if (_showsVerticalScrollIndicator && _contentSize.height > b.height) _bars[1].opacity = 1;
  [self simShowBarsFor:0.8];
}
- (void)simShowBarsFor:(double)s { _barsUntil = SIMNow() + s; SIMAddFrameClient((id<SIMFrameClient>)self); }
- (void)simPlaceBars {
  if (!_bars[0]) return;
  CGRect b = self.bounds;
  UIEdgeInsets all = self.adjustedContentInset;
  all.top -= _simRefresh.simRoom;  // beside the refresh control too
  BOOL show[2] = {_showsHorizontalScrollIndicator && _contentSize.width > b.size.width,
                  _showsVerticalScrollIndicator && _contentSize.height > b.size.height};
  [SIMAnimationState push:nil];
  for (int i = 0; i < 2; i++) {
    UIEdgeInsets in = all, more = i ? _verticalScrollIndicatorInsets : _horizontalScrollIndicatorInsets;
    double view = i ? b.size.height : b.size.width, content = i ? _contentSize.height : _contentSize.width;
    double pos = i ? b.origin.y : b.origin.x, start = i ? in.top : in.left, end = i ? in.bottom : in.right;
    double before = i ? more.top : more.left, after = i ? more.bottom : more.right, track = view - start - end - before - after - 6;
    if (!show[i] || track <= 0) { _bars[i].opacity = 0; continue; }
    double range = content + start + end - view, p = range > 0 ? (pos + start) / range : 0;
    double len = MAX(36, track * view / (content + start + end));
    double over = p < 0 ? -(pos + start) : p > 1 ? pos + start - range : 0;  // shrinks when overscrolled
    len = MAX(7, len - over);
    p = MAX(0, MIN(1, p));
    double at = pos + start + before + 3 + p * (track - len);
    _bars[i].frame = i ? CGRectMake(self.simRTL ? b.origin.x + 3 + more.left : CGRectGetMaxX(b) - 6 - more.right, at, 3, len) : CGRectMake(at, CGRectGetMaxY(b) - 6 - more.bottom, len, 3);
    if (_dragging || _decelerating || _animating) _bars[i].opacity = 1;
  }
  [SIMAnimationState pop];
  if (_dragging || _decelerating || _animating) [self simShowBarsFor:0.4];
}
- (void)dealloc {}  // its own, for apps that swap it
@end
