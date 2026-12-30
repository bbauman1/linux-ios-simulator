#import "UIKitPrivate.h"

// From memory of iOS, not measured: the room it takes, and how far the content has to come down.
static const CGFloat kRoom = 60, kPull = 80;

@interface UIRefreshControl () <SIMFrameClient>
@end
@implementation UIRefreshControl { __weak UIScrollView *_scroll; UILabel *_title; CGFloat _pulled; int _turn; BOOL _armed; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:CGRectMake(f.origin.x, f.origin.y, f.size.width, kRoom)])) { self.opaque = NO; _armed = YES; self.accessibilityLabel = @"Refresh"; }
  return self;
}
- (CGSize)intrinsicContentSize { return CGSizeMake(UIViewNoIntrinsicMetric, kRoom); }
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
  _title.frame = CGRectMake(0, self.bounds.size.height - 20, self.bounds.size.width, 16);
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
- (CGFloat)simRoom { return _refreshing ? kRoom : 0; }
// Below the bar, where the content was pulled away from. Under a large title it comes out above the title.
- (void)simFollow {
  UIScrollView *s = _scroll;
  if (!s) return;
  CGFloat rest = s.adjustedContentInset.top + s.simTopSlack - self.simRoom, y = s.contentOffset.y;
  CGFloat large = [s.simBarOwner simLargeHeight] + [s.simBarOwner simSearchFold];
  _pulled = MAX(0, -y - rest);
  CGRect f = CGRectMake(0, y + rest - large + MIN(0, (_pulled - kRoom) / 2), s.bounds.size.width, kRoom);
  if (!CGRectEqualToRect(f, self.frame)) self.frame = f;
  self.hidden = _pulled <= 0;
  if (!_refreshing) [self setNeedsDisplay];
  if (_pulled < 5 && !s.dragging) _armed = YES;
}
// Called while a finger pulls.
- (void)simDragged {
  if (_refreshing || !_armed || _pulled < kPull || !self.enabled) return;
  _armed = NO;
  [_scroll simKeepPlace:^{ [self beginRefreshing]; }];
  [self sendActionsForControlEvents:UIControlEventValueChanged];
}
- (void)beginRefreshing {
  if (_refreshing) return;
  _refreshing = YES;
  [_scroll simRefreshRoomChanged:NO];
  _turn = -1;
  SIMAddFrameClient(self);
  [self simFollow]; [self setNeedsDisplay];
}
- (void)endRefreshing {
  if (!_refreshing) return;
  _refreshing = NO;
  [_scroll simRefreshRoomChanged:YES];
  [self simFollow];
}
- (void)didMoveToWindow { [super didMoveToWindow]; if (_refreshing && self.window) SIMAddFrameClient(self); }
- (BOOL)simNeverSettles { return YES; }
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (!_refreshing || !self.window) return NO;  // the clock keeps what it calls, so a page that is gone must let go
  int t = (int)(now * 8) & 7;
  if (t != _turn) { _turn = t; [self setNeedsDisplay]; }
  return YES;
}
- (void)tintColorDidChange { [super tintColorDidChange]; [self setNeedsDisplay]; }
- (void)drawRect:(CGRect)r {
  CGContextRef c = UIGraphicsGetCurrentContext();
  CGContextTranslateCTM(c, CGRectGetMidX(self.bounds), _title.attributedText.length ? 22 : CGRectGetMidY(self.bounds));
  SIMDrawSpokes(c, 14, self.simSetTint ?: UIColor.systemGrayColor, _refreshing ? MAX(0, _turn) : 0, _refreshing ? 8 : (int)MIN(8, floor(8 * _pulled / kPull)), _refreshing);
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
- (UIRefreshControl *)refreshControl { return self.tableView.refreshControl; }
- (void)setRefreshControl:(UIRefreshControl *)c { self.tableView.refreshControl = c; }
@end
