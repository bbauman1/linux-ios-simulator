#import "UIKitPrivate.h"

UIPageViewControllerOptionsKey const UIPageViewControllerOptionSpineLocationKey = @"UIPageViewControllerOptionSpineLocationKey", UIPageViewControllerOptionInterPageSpacingKey = @"UIPageViewControllerOptionInterPageSpacingKey";

@interface UIPageViewController ()
@property(nonatomic, readonly) BOOL simPlacing;
- (void)simScrolled;
- (void)simSettle;
@end
// Many apps make themselves the delegate of this scroll view, to follow the scrolling. That must not stop the pages,
// so the controller listens by itself and passes everything on.
@interface _UIPageRelay : NSObject <UIScrollViewDelegate>
@property(nonatomic, weak) UIPageViewController *owner;
@property(nonatomic, weak) UIScrollView *scroll;
@end
@implementation _UIPageRelay
- (id)app:(SEL)s { id d = _scroll.delegate; return [d respondsToSelector:s] ? d : nil; }
- (BOOL)respondsToSelector:(SEL)s { return [super respondsToSelector:s] || [self app:s]; }
- (id)forwardingTargetForSelector:(SEL)s { return [self app:s]; }
- (void)scrollViewDidScroll:(UIScrollView *)s {
  if (_owner.simPlacing) return;  // it tells once when everything is in place
  [_owner simScrolled];
  [[self app:_cmd] scrollViewDidScroll:s];
}
- (void)scrollViewDidEndDragging:(UIScrollView *)s willDecelerate:(BOOL)d { if (!d) [_owner simSettle]; [[self app:_cmd] scrollViewDidEndDragging:s willDecelerate:d]; }
- (void)scrollViewDidEndDecelerating:(UIScrollView *)s { if (!s.tracking) [_owner simSettle]; [[self app:_cmd] scrollViewDidEndDecelerating:s]; }
- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)s { [_owner simSettle]; [[self app:_cmd] scrollViewDidEndScrollingAnimation:s]; }
@end
@interface _UIQueuingScrollView : UIScrollView
@property(nonatomic, strong) _UIPageRelay *relay;
@end
@implementation _UIQueuingScrollView
- (id<UIScrollViewDelegate>)simDelegate { return _relay; }
@end

// The scroll view always has room for three pages, with the current one in the middle, as on iOS: apps work out from the offset how
// far a swipe is. Where there is no page before or after, the insets take its room away. A neighbour's view is only there while some
// of it shows, so that appearing and disappearing follow from being on screen.
@implementation UIPageViewController {
  _UIQueuingScrollView *_scroll;
  UIPageControl *_dots;
  UIViewController *_before, *_now, *_after;
  CGFloat _gap;
  BOOL _known, _placing, _told, _programmatic;  // neighbours were asked for; geometry is changing; the delegate knows of a transition
  void (^_done)(BOOL);
}
- (UIScrollView *)scrollView { return _scroll; }  // private in UIKit, read by key
- (instancetype)initWithTransitionStyle:(UIPageViewControllerTransitionStyle)s navigationOrientation:(UIPageViewControllerNavigationOrientation)o options:(NSDictionary *)d {
  if ((self = [super initWithNibName:nil bundle:nil])) {
    _transitionStyle = s; _navigationOrientation = o;
    _gap = s == UIPageViewControllerTransitionStyleScroll ? [d[UIPageViewControllerOptionInterPageSpacingKey] doubleValue] : 0;
    _spineLocation = s == UIPageViewControllerTransitionStyleScroll ? UIPageViewControllerSpineLocationNone : [d[UIPageViewControllerOptionSpineLocationKey] integerValue] ?: UIPageViewControllerSpineLocationMin;
  }
  return self;
}
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b { return [self initWithTransitionStyle:UIPageViewControllerTransitionStylePageCurl navigationOrientation:UIPageViewControllerNavigationOrientationHorizontal options:nil]; }
- (void)loadView {
  UIView *v = [[UIView alloc] initWithFrame:SIMWindowBounds()];
  _scroll = [[_UIQueuingScrollView alloc] initWithFrame:v.bounds];
  _scroll.pagingEnabled = YES;
  _scroll.showsHorizontalScrollIndicator = _scroll.showsVerticalScrollIndicator = NO;
  _scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  _scroll.relay = [_UIPageRelay new];
  _scroll.relay.owner = self; _scroll.relay.scroll = _scroll;
  [v addSubview:_scroll];
  self.view = v;
}
- (NSArray *)gestureRecognizers { [self loadViewIfNeeded]; return @[ _scroll.panGestureRecognizer ]; }
- (NSArray *)viewControllers { return _now ? @[ _now ] : @[]; }
- (void)setDataSource:(id<UIPageViewControllerDataSource>)d { _dataSource = d; _known = NO; [self.viewIfLoaded setNeedsLayout]; }

- (BOOL)simUpright { return _navigationOrientation == UIPageViewControllerNavigationOrientationVertical; }
- (CGFloat)simStep { return self.simUpright ? _scroll.bounds.size.height : _scroll.bounds.size.width; }
// From the first page on, which is the rightmost one when reading goes from right to left.
- (CGFloat)simFromFirst:(CGFloat)x { return self.view.simRTL ? _scroll.contentSize.width - self.simStep - x : x; }
- (CGFloat)simOffset { return self.simUpright ? _scroll.contentOffset.y : [self simFromFirst:_scroll.contentOffset.x]; }
- (CGPoint)simPointFor:(NSInteger)i { CGFloat x = self.simUpright ? i * self.simStep : [self simFromFirst:i * self.simStep]; return self.simUpright ? CGPointMake(0, x) : CGPointMake(x, 0); }
- (NSArray<UIViewController *> *)simPages {
  NSMutableArray *a = [NSMutableArray new];
  if (_before) [a addObject:_before];
  if (_now) [a addObject:_now];
  if (_after) [a addObject:_after];
  return a;
}
- (void)simShow:(UIViewController *)c at:(NSInteger)i {
  CGSize s = _scroll.bounds.size;
  CGPoint p = [self simPointFor:i];
  CGRect f = self.simUpright ? CGRectMake(0, p.y + _gap / 2, s.width, s.height - _gap) : CGRectMake(p.x + _gap / 2, 0, s.width - _gap, s.height);
  if (c.parentViewController != self) [self addChildViewController:c];
  BOOL new = c.view.superview != _scroll;
  c.view.frame = f;
  if (new) { [_scroll addSubview:c.view]; [c didMoveToParentViewController:self]; }
}
- (void)simDrop:(UIViewController *)c {
  if (c.parentViewController != self) return;
  [c willMoveToParentViewController:nil];
  [c.viewIfLoaded removeFromSuperview];
  [c removeFromParentViewController];
}
// Puts the current page in its place, with its neighbours known.
- (void)simPlace {
  if (!_scroll) return;
  _placing = YES;
  if (!_known && !_dataSource) _before = _after = nil;  // it was taken away
  if (!_known && _now && _dataSource) {
    _known = YES;
    _before = [_dataSource pageViewController:self viewControllerBeforeViewController:_now];
    _after = [_dataSource pageViewController:self viewControllerAfterViewController:_now];
  }
  NSArray<UIViewController *> *pages = self.simPages;
  CGPoint was = _scroll.contentOffset;
  for (UIViewController *c in self.childViewControllers) if (![pages containsObject:c]) [self simDrop:c];
  CGSize s = _scroll.bounds.size;
  BOOL up = self.simUpright, turned = !up && self.view.simRTL;
  CGFloat step = self.simStep, first = _before ? 0 : -step, last = _after ? 0 : -step;
  _scroll.contentSize = up ? CGSizeMake(s.width, s.height * 3) : CGSizeMake(s.width * 3, s.height);
  _scroll.contentInset = up ? UIEdgeInsetsMake(first, 0, last, 0) : UIEdgeInsetsMake(0, turned ? last : first, 0, turned ? first : last);
  _scroll.contentOffset = [self simPointFor:1];
  if (_now) [self simShow:_now at:1];
  if (_before != _now) [self simDrop:_before];
  if (_after != _now) [self simDrop:_after];
  _placing = NO;
  if (!CGPointEqualToPoint(was, _scroll.contentOffset)) [_scroll.relay scrollViewDidScroll:_scroll];
}
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  CGRect b = self.view.bounds;
  id<UIPageViewControllerDataSource> d = _dataSource;
  BOOL dots = _transitionStyle == UIPageViewControllerTransitionStyleScroll && !self.simUpright && [d respondsToSelector:@selector(presentationCountForPageViewController:)] && [d respondsToSelector:@selector(presentationIndexForPageViewController:)];
  if (dots) {
    if (!_dots) { _dots = [UIPageControl new]; _dots.userInteractionEnabled = NO; [self.view addSubview:_dots]; [self simCount]; }
    CGFloat low = self.view.safeAreaInsets.bottom;
    b.size.height -= 37 + low;  // from memory of iOS
    _dots.frame = CGRectMake(0, CGRectGetMaxY(b), b.size.width, 37);
  } else { [_dots removeFromSuperview]; _dots = nil; }
  b = self.simUpright ? CGRectInset(b, 0, -_gap / 2) : CGRectInset(b, -_gap / 2, 0);
  BOOL resized = !CGRectEqualToRect(b, _scroll.frame);
  if (resized) _scroll.frame = b;
  if (resized || (!_known && (_dataSource || _before || _after) && !_scroll.dragging && !_scroll.decelerating && !_programmatic)) [self simPlace];
}
- (void)simCount {
  _dots.numberOfPages = [_dataSource presentationCountForPageViewController:self];
  _dots.currentPage = [_dataSource presentationIndexForPageViewController:self];
}
- (void)setViewControllers:(NSArray *)all direction:(UIPageViewControllerNavigationDirection)d animated:(BOOL)animated completion:(void (^)(BOOL))done {
  UIViewController *to = all.firstObject;
  [self loadViewIfNeeded];
  [_scroll setContentOffset:_scroll.contentOffset];  // ends what is still moving
  if (_programmatic) [self simSettle];
  UIViewController *from = _now;
  _known = NO; _before = _after = nil;
  if (!animated || !from || !to || from == to || !self.view.window) {
    _now = to;
    [self simPlace];
    if (_dots) [self simCount];
    if (done) done(YES);
    return;
  }
  // Slide with only the two pages there; the neighbours are asked for afterwards.
  BOOL back = d == UIPageViewControllerNavigationDirectionReverse;
  _known = YES;
  if (back) _before = to; else _after = to;
  [self simPlace];
  if (_dots) [self simCount];
  _done = [done copy];
  _programmatic = YES;
  [self simShow:to at:back ? 0 : 2];
  [_scroll setContentOffset:[self simPointFor:back ? 0 : 2] animated:YES];
}

#pragma mark Scrolling
- (BOOL)simPlacing { return _placing; }
- (void)simScrolled {
  if (_placing || !_now || self.simStep <= 0) return;
  CGFloat at = self.simOffset / self.simStep;
  UIViewController *next = at < 1 - 1e-6 ? _before : at > 1 + 1e-6 ? _after : nil;
  if (!next || next.parentViewController == self) return;
  [self simShow:next at:next == _before ? 0 : 2];
  if (_programmatic) return;
  _told = YES;
  if ([_delegate respondsToSelector:@selector(pageViewController:willTransitionToViewControllers:)]) [_delegate pageViewController:self willTransitionToViewControllers:@[ next ]];
}
- (void)simSettle {
  if (!_now || self.simStep <= 0) return;
  const CGFloat at = self.simOffset / self.simStep;
  const BOOL back = _programmatic ? _before != nil : at < 0.5;
  UIViewController *from = _now, *to = back ? _before : _programmatic || at >= 1.5 ? _after : nil;
  BOOL moved = to != nil, told = _told;
  void (^done)(BOOL) = _done;
  _done = nil; _told = _programmatic = NO;
  if (moved) { _now = to; _before = _after = nil; _known = NO; }
  [self simPlace];
  if (moved && _dots) { if (told) _dots.currentPage += back ? -1 : 1; else [self simCount]; }
  if (done) done(YES);
  else if (told && [_delegate respondsToSelector:@selector(pageViewController:didFinishAnimating:previousViewControllers:transitionCompleted:)])
    [_delegate pageViewController:self didFinishAnimating:YES previousViewControllers:@[ from ] transitionCompleted:moved];
}
@end
