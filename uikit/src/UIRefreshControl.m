#import "UIKitPrivate.h"

// Measured on iOS 18: the room it takes, how far the content has to come down, and where the spinner's middle is.
// With a title there is more room, and everything takes longer in proportion.
static const CGFloat kRoom = 181.0 / 3, kTitled = 244.0 / 3, kBeyond = 111, kPull = 170, kMiddle = 24.85, kTitledMiddle = 35.5;
// How dark each spoke is after each pull, of 144.
static const struct { CGFloat pull; unsigned char dark[8]; } kFill[] = {
  {28, {0, 0, 0, 0, 0, 0, 0, 0}}, {50, {16, 2, 0, 0, 0, 0, 0, 0}}, {69.1, {37, 9, 0, 0, 0, 0, 0, 0}}, {83.4, {56, 22, 0, 0, 0, 0, 0, 0}},
  {96, {74, 39, 0, 0, 0, 0, 0, 0}}, {110.1, {95, 62, 30, 0, 0, 0, 0, 0}}, {119.8, {108, 80, 52, 24, 0, 0, 0, 0}},
  {126.1, {115, 91, 68, 45, 21, 0, 0, 0}}, {132.1, {122, 101, 82, 64, 45, 24, 6, 0}}, {138.4, {128, 115, 98, 82, 66, 52, 36, 22}},
  {144.5, {132, 123, 109, 99, 87, 78, 65, 54}}, {150.1, {136, 127, 121, 112, 104, 100, 88, 80}}, {156.1, {140, 135, 129, 123, 119, 115, 109, 104}},
  {164.8, {142, 141, 139, 137, 135, 135, 132, 129}}, {170, {144, 144, 144, 144, 144, 144, 144, 144}},
};

@interface UIRefreshControl () <SIMFrameClient>
@end
@implementation UIRefreshControl { __weak UIScrollView *_scroll; UILabel *_title; CGFloat _pulled; int _turn; BOOL _armed, _ending; NSTimeInterval _began; double _spun; }
- (instancetype)init { return [self initWithFrame:CGRectZero]; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:CGRectMake(f.origin.x, f.origin.y, f.size.width, 60)])) { self.opaque = NO; _armed = YES; self.accessibilityLabel = @"Refresh"; }
  return self;
}
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, self.simWhole); }
- (BOOL)isAccessibilityElement { return _refreshing || _pulled > 0; }
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e { return nil; }
- (NSAttributedString *)attributedTitle { return _title.attributedText; }
- (void)setAttributedTitle:(NSAttributedString *)t {
  if (!_title) { _title = [UILabel new]; _title.textAlignment = NSTextAlignmentCenter; _title.font = [UIFont systemFontOfSize:12]; [self addSubview:_title]; }
  _title.attributedText = t;
  [self setNeedsLayout]; [self setNeedsDisplay];
}
- (void)layoutSubviews {
  [super layoutSubviews];
  _title.frame = CGRectMake(0, 53.5, self.bounds.size.width, 16);
}
// Older apps add it as a plain subview.
- (void)didMoveToSuperview {
  [super didMoveToSuperview];
  UIScrollView *s = [self.superview isKindOfClass:[UIScrollView class]] ? (UIScrollView *)self.superview : nil;
  if (s == _scroll) return;
  if (_scroll.refreshControl == self) { UIScrollView *was = _scroll; _scroll = nil; was.refreshControl = nil; }
  _scroll = s;
  if (s && s.refreshControl != self) s.refreshControl = self;
  [self simFollow];
}
- (BOOL)simTitled { return _title.attributedText.length > 0; }
- (CGFloat)simWhole { return self.simTitled ? kTitled : kRoom; }
- (CGFloat)simRoom { return _refreshing ? self.simWhole : 0; }
- (CGFloat)simFreeRoom { return _refreshing || !self.enabled ? 0 : self.simWhole; }
// Below the bar, where the content was pulled away from. Under a large title it comes out above the title.
- (void)simFollow {
  UIScrollView *s = _scroll;
  if (!s) return;
  CGFloat rest = s.adjustedContentInset.top + s.simTopSlack - self.simRoom, y = s.contentOffset.y;
  CGFloat large = [s.simBarOwner simLargeHeight] + [s.simBarOwner simSearchFold];
  _pulled = MAX(0, -y - rest);
  CGRect f = CGRectMake(0, y + rest - large, s.bounds.size.width, self.simWhole);
  if (!CGRectEqualToRect(f, self.frame)) self.frame = f;
  self.hidden = _pulled <= 0;
  if (_pulled <= 0) _ending = NO;
  _title.alpha = _refreshing ? 1 : _ending ? MIN(1, _pulled / 61) : MIN(1, pow(_pulled / 135, 1.3));
  if (!_refreshing) [self setNeedsDisplay];
  if (_pulled < 5 && !s.dragging) _armed = YES;
}
// Called while a finger pulls.
- (void)simDragged {
  if (_refreshing || !_armed || _pulled < self.simWhole + kBeyond || !self.enabled) return;
  _armed = NO;
  [_scroll simKeepPlace:^{ [self beginRefreshing]; }];
  [self simValueChanged];
}
- (void)beginRefreshing {
  if (_refreshing) return;
  _refreshing = YES;
  [_scroll simRefreshRoomChanged:NO];
  _turn = -1; _began = 0; _spun = 0; _ending = NO;
  SIMAddFrameClient(self);
  [self simFollow]; [self setNeedsDisplay];
}
- (void)endRefreshing {
  if (!_refreshing) return;
  _refreshing = NO; _ending = YES;
  [_scroll simRefreshRoomChanged:YES];
  [self simFollow];
}
- (void)didMoveToWindow { [super didMoveToWindow]; if (_refreshing && self.window) SIMAddFrameClient(self); }
- (BOOL)simNeverSettles { return YES; }
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (!_refreshing || !self.window) return NO;  // the clock keeps what it calls, so a page that is gone must let go
  if (!_began) _began = now;
  int t = (int)(now * 32) & 31;
  // Half a turn, which comes to rest like a spring that doesn't swing. The spokes fade to those of a spinner meanwhile.
  double x = 3.86 * (now - _began), spun = x > 9 ? 1 : 1 - (1 + x) * exp(-x);
  if (t != _turn || spun != _spun) { _turn = t; _spun = spun; [self setNeedsDisplay]; }
  return YES;
}
- (void)tintColorDidChange { [super tintColorDidChange]; [self setNeedsDisplay]; }
- (void)drawRect:(CGRect)r {
  CGContextRef c = UIGraphicsGetCurrentContext();
  CGContextTranslateCTM(c, CGRectGetMidX(self.bounds), self.simTitled ? kTitledMiddle : kMiddle);
  UIColor *own = self.simSetTint;
  CGFloat dark[8], turned = 0, full = own ? 1 : 144.0 / 255;
  if (_refreshing || _ending) {
    for (int i = 0; i < 8; i++) {
      double age = ((MAX(0, _turn) / 4 - i + 8) % 8) + MAX(0, _turn) % 4 / 4.0;
      dark[i] = 144 + (MAX(0, 95 - 11.2 * age) - 144) * _spun;
    }
    turned = M_PI * _spun;
    if (_ending) { CGFloat k = MIN(1, _pulled / self.simWhole); CGContextScaleCTM(c, k, k); }
  } else {
    int n = sizeof kFill / sizeof *kFill, k = 1;
    double p = _pulled * kPull / (self.simWhole + kBeyond);
    while (k < n - 1 && p > kFill[k].pull) k++;
    double t = MAX(0, MIN(1, (p - kFill[k - 1].pull) / (kFill[k].pull - kFill[k - 1].pull)));
    for (int i = 0; i < 8; i++) dark[i] = kFill[k - 1].dark[i] + t * (kFill[k].dark[i] - kFill[k - 1].dark[i]);
  }
  for (int i = 0; i < 8; i++) dark[i] *= full / 144;
  SIMDrawSpokes(c, 7, 14.85, 2.9, own ?: UIColor.labelColor, turned, dark);
}
@end

@implementation UIScrollView (UIRefreshControl)
- (UIRefreshControl *)refreshControl { return self.simRefresh; }
- (void)setRefreshControl:(UIRefreshControl *)c {
  UIRefreshControl *was = self.simRefresh;
  if (was == c) return;
  if (was.refreshing) [was endRefreshing];
  self.simRefresh = c;
  if (was.superview == self) [was removeFromSuperview];
  if (c && c.superview != self) [self insertSubview:c atIndex:0];
  if (c.refreshing) [self simRefreshRoomChanged:NO];
}
@end
@implementation UITableViewController (UIRefreshControl)
/// A storyboard gives the control to the controller first. Asking for the table then would load an empty one in place of the storyboard's.
static char kWaiting;
- (UIRefreshControl *)refreshControl { return self.viewIfLoaded ? self.tableView.refreshControl : objc_getAssociatedObject(self, &kWaiting); }
- (void)setRefreshControl:(UIRefreshControl *)c {
  if (self.viewIfLoaded) self.tableView.refreshControl = c; else objc_setAssociatedObject(self, &kWaiting, c, OBJC_ASSOCIATION_RETAIN);
}
- (void)simPlaceRefreshControl {
  UIRefreshControl *c = objc_getAssociatedObject(self, &kWaiting);
  objc_setAssociatedObject(self, &kWaiting, nil, OBJC_ASSOCIATION_RETAIN);
  if (c && [self.viewIfLoaded isKindOfClass:[UIScrollView class]]) ((UIScrollView *)self.view).refreshControl = c;
}
@end
