// Two pages in one container: side by side, one above the other, or one over the other.
#import "UIKitPrivate.h"
#import <UIKit/UIArrangementViewController.h>

typedef NS_ENUM(NSInteger, DimensionKind) { Automatic, Intrinsic, Absolute, Fractional };
@implementation UISplitArrangementDimension { @package DimensionKind _kind; CGFloat _value; }
+ (instancetype)simKind:(DimensionKind)k value:(CGFloat)v { UISplitArrangementDimension *d = [self new]; d->_kind = k; d->_value = v; return d; }
+ (instancetype)automaticDimension { return [self simKind:Automatic value:0]; }
+ (instancetype)intrinsicDimension { return [self simKind:Intrinsic value:0]; }
+ (instancetype)absoluteDimension:(CGFloat)v { return [self simKind:Absolute value:v]; }
+ (instancetype)fractionalDimension:(CGFloat)v { return [self simKind:Fractional value:v]; }
- (id)copyWithZone:(NSZone *)z { return self; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[UISplitArrangementDimension class]] && ((UISplitArrangementDimension *)o)->_kind == _kind && ((UISplitArrangementDimension *)o)->_value == _value; }
- (NSUInteger)hash { return _kind * 31 + (NSUInteger)fabs(_value * 100); }
@end
@implementation UISplitArrangementDimensionRange
- (instancetype)init { if ((self = [super init])) _minimum = _preferred = _maximum = [UISplitArrangementDimension automaticDimension]; return self; }
- (id)copyWithZone:(NSZone *)z { UISplitArrangementDimensionRange *r = [[self class] new]; r.minimum = _minimum; r.preferred = _preferred; r.maximum = _maximum; return r; }
@end
@implementation UISplitArrangementViewProperties
- (instancetype)init { if ((self = [super init])) { _width = [UISplitArrangementDimensionRange new]; _height = [UISplitArrangementDimensionRange new]; } return self; }
- (id)copyWithZone:(NSZone *)z { UISplitArrangementViewProperties *p = [[self class] new]; p.width = _width; p.height = _height; p.layoutPriority = _layoutPriority; return p; }
@end
@implementation UIOverlayArrangementViewProperties
- (instancetype)init { return self = [super init]; }
- (id)copyWithZone:(NSZone *)z { UIOverlayArrangementViewProperties *p = [[self class] new]; p.edge = _edge; return p; }
@end

@interface UIArrangement ()
@property(nonatomic) UIAxis axes;
@property(nonatomic, strong) NSMutableDictionary<NSNumber *, id> *simProperties;
@end
@implementation UIArrangement
- (instancetype)init { if ((self = [super init])) { _axes = UIAxisBoth; _simProperties = [NSMutableDictionary new]; } return self; }
- (id)copyWithZone:(NSZone *)z { UIArrangement *a = [[self class] new]; a.axes = _axes; a.simProperties = [_simProperties mutableCopy]; return a; }
@end
@implementation UISplitArrangement
@dynamic axes;
+ (instancetype)splitArrangement { return [self new]; }
- (UISplitArrangementViewProperties *)defaultViewProperties { return [UISplitArrangementViewProperties new]; }
- (void)setViewProperties:(UISplitArrangementViewProperties *)p forPlacement:(UIArrangementViewControllerViewPlacement)w { self.simProperties[@(w)] = [p copy]; }
@end
@implementation UIOverlayArrangement
@dynamic axes;
+ (instancetype)overlayArrangement { return [self new]; }
- (UIOverlayArrangementViewProperties *)defaultViewProperties { return [UIOverlayArrangementViewProperties new]; }
- (void)setViewProperties:(UIOverlayArrangementViewProperties *)p forPlacement:(UIArrangementViewControllerViewPlacement)w { self.simProperties[@(w)] = [p copy]; }
@end

@implementation UIArrangementViewState
- (instancetype)initHidden:(BOOL)h axis:(UIAxis)a z:(NSInteger)z { if ((self = [super init])) { _hidden = h; _splitAxis = a; _zIndex = z; } return self; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end

@implementation UIArrangementViewController { UIArrangement *_arrangement; UIViewController *_pages[2]; }
static BOOL Known(UIArrangementViewControllerViewPlacement p) { return p == UIArrangementViewControllerViewPlacementPrimary || p == UIArrangementViewControllerViewPlacementSecondary; }
- (UIArrangement *)simArrangement { return _arrangement ?: (_arrangement = [UISplitArrangement new]); }
- (BOOL)simIsSplit { return [[self simArrangement] isKindOfClass:[UISplitArrangement class]]; }
- (UIAxis)simAxis { CGSize s = self.view.bounds.size; return s.width > s.height ? UIAxisHorizontal : UIAxisVertical; }
- (BOOL)simShowsSecond { return ([self simArrangement].axes & [self simAxis]) != 0; }

/// The length that a page asks for along the axis, or NAN.
static CGFloat Length(UISplitArrangementDimension *d, UIViewController *page, CGSize size, BOOL wide) {
  switch (d->_kind) {
    case Automatic: return NAN;
    case Absolute: return d->_value;
    case Fractional: return d->_value * (wide ? size.width : size.height);
    case Intrinsic: break;
  }
  CGSize wish = page.preferredContentSize;
  CGFloat own = wide ? wish.width : wish.height;
  if (own > 0) return own;
  CGSize fit = [page.view systemLayoutSizeFittingSize:wide ? CGSizeMake(0, size.height) : CGSizeMake(size.width, 0)
                        withHorizontalFittingPriority:wide ? UILayoutPriorityFittingSizeLevel : UILayoutPriorityRequired
                              verticalFittingPriority:wide ? UILayoutPriorityRequired : UILayoutPriorityFittingSizeLevel];
  return wide ? fit.width : fit.height;
}
- (CGFloat)simWishOf:(int)i size:(CGSize)size wide:(BOOL)wide {
  UISplitArrangementViewProperties *p = _arrangement.simProperties[@(i + 1)];
  UISplitArrangementDimensionRange *r = wide ? p.width : p.height;
  if (!r) return NAN;
  CGFloat low = Length(r.minimum, _pages[i], size, wide), want = Length(r.preferred, _pages[i], size, wide), high = Length(r.maximum, _pages[i], size, wide);
  if (isnan(low) && isnan(want) && isnan(high)) return NAN;
  CGFloat all = wide ? size.width : size.height;
  if (isnan(want)) want = all / 2;
  if (!isnan(high)) want = MIN(want, high);
  if (!isnan(low)) want = MAX(want, low);
  return MIN(MAX(want, 0), all);
}
- (void)simPlace {
  UIView *v = self.view;
  CGRect b = v.bounds;
  BOOL wide = [self simAxis] == UIAxisHorizontal, both = _pages[0] && _pages[1] && [self simShowsSecond];
  CGRect frames[2] = {b, b};
  if (both && [self simIsSplit]) {
    CGFloat all = wide ? b.size.width : b.size.height, one = [self simWishOf:0 size:b.size wide:wide], two = [self simWishOf:1 size:b.size wide:wide];
    NSDictionary<NSNumber *, UISplitArrangementViewProperties *> *p = _arrangement.simProperties;
    BOOL second = isnan(one) || (!isnan(two) && p[@2].layoutPriority > p[@1].layoutPriority);
    CGFloat first = second && !isnan(two) ? all - two : isnan(one) ? all / 2 : one;
    first = round(first * 3) / 3;
    if (wide) {
      BOOL mirrored = v.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
      frames[0] = CGRectMake(mirrored ? all - first : 0, 0, first, b.size.height); frames[1] = CGRectMake(mirrored ? 0 : first, 0, all - first, b.size.height);
    } else { frames[0] = CGRectMake(0, 0, b.size.width, first); frames[1] = CGRectMake(0, first, b.size.width, all - first); }
  }
  for (int i = 1; i >= 0; i--) {  // the primary page comes last, on top
    if (!_pages[i]) continue;
    UIView *page = _pages[i].view;
    if (page.superview != v) [v addSubview:page]; else if (i == 0 && v.subviews.lastObject != page) [v bringSubviewToFront:page];
    page.hidden = i == 1 && _pages[0] && !both;
    if (!page.hidden) page.frame = frames[i];
  }
}
- (void)viewWillLayoutSubviews { [super viewWillLayoutSubviews]; [self simPlace]; }
- (void)simChange:(BOOL)animated {
  if (!self.isViewLoaded) return;
  [self.view setNeedsLayout];
  if (animated && self.view.window) [UIView animateWithDuration:0.35 animations:^{ [self.view layoutIfNeeded]; }];
}
- (void)updateArrangement:(UIArrangement *)a { [self updateArrangement:a animated:NO]; }
- (void)updateArrangement:(UIArrangement *)a animated:(BOOL)animated { _arrangement = [a copy]; [self simChange:animated]; }
- (void)setViewController:(UIViewController *)c forPlacement:(UIArrangementViewControllerViewPlacement)p { [self setViewController:c forPlacement:p animated:NO]; }
- (void)setViewController:(UIViewController *)c forPlacement:(UIArrangementViewControllerViewPlacement)p animated:(BOOL)animated {
  if (!Known(p) || _pages[p - 1] == c) return;
  UIViewController *old = _pages[p - 1];
  if (c && _pages[2 - p] == c) _pages[2 - p] = nil;  // it moves from the other place
  _pages[p - 1] = c;
  if (old) { [old willMoveToParentViewController:nil]; if (old.isViewLoaded) { old.view.hidden = NO; [old.view removeFromSuperview]; } [old removeFromParentViewController]; }
  if (c && c.parentViewController != self) { [self addChildViewController:c]; if (self.isViewLoaded) [self simPlace]; [c didMoveToParentViewController:self]; }
  [self simChange:animated];
}
- (UIViewController *)viewControllerForPlacement:(UIArrangementViewControllerViewPlacement)p { return Known(p) ? _pages[p - 1] : nil; }
- (UIArrangementViewControllerViewPlacement)placementForViewController:(UIViewController *)c {
  return !c ? UIArrangementViewControllerViewPlacementNone : c == _pages[0] ? UIArrangementViewControllerViewPlacementPrimary : c == _pages[1] ? UIArrangementViewControllerViewPlacementSecondary : UIArrangementViewControllerViewPlacementNone;
}
- (UIArrangementViewState *)stateForPlacement:(UIArrangementViewControllerViewPlacement)p {
  if (!Known(p) || !_pages[p - 1]) return nil;
  BOOL second = p == UIArrangementViewControllerViewPlacementSecondary, both = _pages[0] && _pages[1] && [self simShowsSecond];
  return [[UIArrangementViewState alloc] initHidden:second && _pages[0] && !both axis:both && [self simIsSplit] ? [self simAxis] : UIAxisNeither z:!second && both && ![self simIsSplit] ? 1 : 0];
}
@end
