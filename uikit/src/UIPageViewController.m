#import "UIKitPrivate.h"

UIPageViewControllerOptionsKey const UIPageViewControllerOptionSpineLocationKey = @"UIPageViewControllerOptionSpineLocationKey", UIPageViewControllerOptionInterPageSpacingKey = @"UIPageViewControllerOptionInterPageSpacingKey";

@interface _UIQueuingScrollView : UIScrollView
@end
@implementation _UIQueuingScrollView
@end

@interface UIPageViewController () <UIScrollViewDelegate>
@end
// The scroll view holds the page before, the current one and the one after, as far as they exist. A neighbour's
// view is only there while some of it shows, so that appearing and disappearing follow from being on screen.
@implementation UIPageViewController {
  _UIQueuingScrollView *_scroll;
  UIPageControl *_dots;
  UIViewController *_before, *_now, *_after;
  CGFloat _gap;
  BOOL _known, _placing, _told, _programmatic;  // neighbours were asked for; geometry is changing; the delegate knows of a transition
  void (^_done)(BOOL);
}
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
  UIView *v = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds];
  _scroll = [[_UIQueuingScrollView alloc] initWithFrame:v.bounds];
  _scroll.pagingEnabled = YES;
  _scroll.showsHorizontalScrollIndicator = _scroll.showsVerticalScrollIndicator = NO;
  _scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  _scroll.delegate = self;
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
  for (UIViewController *c in self.childViewControllers) if (![pages containsObject:c]) [self simDrop:c];
  CGSize s = _scroll.bounds.size;
  _scroll.contentSize = self.simUpright ? CGSizeMake(s.width, s.height * pages.count) : CGSizeMake(s.width * pages.count, s.height);
  _scroll.contentOffset = [self simPointFor:_before ? 1 : 0];
  if (_now) [self simShow:_now at:_before ? 1 : 0];
  if (_before != _now) [self simDrop:_before];
  if (_after != _now) [self simDrop:_after];
  _placing = NO;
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
  [self simShow:to at:back ? 0 : 1];
  [_scroll setContentOffset:[self simPointFor:back ? 0 : 1] animated:YES];
}

#pragma mark Scrolling
- (void)scrollViewDidScroll:(UIScrollView *)s {
  if (_placing || !_now || self.simStep <= 0) return;
  CGFloat at = self.simOffset / self.simStep;
  NSInteger here = _before ? 1 : 0;
  UIViewController *next = at < here - 1e-6 ? _before : at > here + 1e-6 ? _after : nil;
  if (!next || next.parentViewController == self) return;
  [self simShow:next at:next == _before ? 0 : here + 1];
  if (_programmatic) return;
  _told = YES;
  if ([_delegate respondsToSelector:@selector(pageViewController:willTransitionToViewControllers:)]) [_delegate pageViewController:self willTransitionToViewControllers:@[ next ]];
}
- (void)scrollViewDidEndDragging:(UIScrollView *)s willDecelerate:(BOOL)d { if (!d) [self simSettle]; }
- (void)scrollViewDidEndDecelerating:(UIScrollView *)s { if (!s.tracking) [self simSettle]; }
- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)s { [self simSettle]; }
- (void)simSettle {
  if (!_now || self.simStep <= 0) return;
  NSInteger here = _before ? 1 : 0, i = (NSInteger)lround(self.simOffset / self.simStep);
  if (_programmatic) i = _before ? 0 : 1;
  NSArray<UIViewController *> *pages = self.simPages;
  i = MAX(0, MIN((NSInteger)pages.count - 1, i));
  UIViewController *from = _now;
  BOOL moved = i != here, told = _told;
  void (^done)(BOOL) = _done;
  _done = nil; _told = _programmatic = NO;
  if (moved) { _now = pages[(NSUInteger)i]; _before = _after = nil; _known = NO; }
  [self simPlace];
  if (moved && _dots) { if (told) _dots.currentPage += i > here ? 1 : -1; else [self simCount]; }
  if (done) done(YES);
  else if (told && [_delegate respondsToSelector:@selector(pageViewController:didFinishAnimating:previousViewControllers:transitionCompleted:)])
    [_delegate pageViewController:self didFinishAnimating:YES previousViewControllers:@[ from ] transitionCompleted:moved];
}
@end
