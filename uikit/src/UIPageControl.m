#import "UIKitPrivate.h"

// Estimates, not measured against Apple's yet.
static const CGFloat Dot = 8, Pitch = 18, Side = 11, Height = 26;

@implementation UIPageControl { NSMutableArray<UIView *> *_dots; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) { _dots = [NSMutableArray new]; self.opaque = NO; }
  return self;
}
- (void)setNumberOfPages:(NSInteger)n {
  _numberOfPages = MAX(0, n);
  while ((NSInteger)_dots.count > _numberOfPages) { [_dots.lastObject removeFromSuperview]; [_dots removeLastObject]; }
  while ((NSInteger)_dots.count < _numberOfPages) {
    UIView *d = [[UIView alloc] initWithFrame:CGRectMake(0, 0, Dot, Dot)];
    d.userInteractionEnabled = NO;
    d.layer.cornerRadius = Dot / 2;
    [self addSubview:d];
    [_dots addObject:d];
  }
  _currentPage = MAX(0, MIN(_currentPage, _numberOfPages - 1));
  [self simColour];
  [self invalidateIntrinsicContentSize];
  [self setNeedsLayout];
}
- (void)setCurrentPage:(NSInteger)p { _currentPage = MAX(0, MIN(p, _numberOfPages - 1)); [self simColour]; }
- (void)setPageIndicatorTintColor:(UIColor *)c { _pageIndicatorTintColor = c; [self simColour]; }
- (void)setCurrentPageIndicatorTintColor:(UIColor *)c { _currentPageIndicatorTintColor = c; [self simColour]; }
- (void)setHidesForSinglePage:(BOOL)h { _hidesForSinglePage = h; [self simColour]; }
- (void)simColour {
  [_dots enumerateObjectsUsingBlock:^(UIView *d, NSUInteger i, BOOL *stop) {
    d.backgroundColor = (NSInteger)i == _currentPage ? _currentPageIndicatorTintColor ?: UIColor.whiteColor : _pageIndicatorTintColor ?: [UIColor colorWithWhite:1 alpha:0.3];
    d.hidden = _hidesForSinglePage && _numberOfPages == 1;
  }];
}
- (CGSize)sizeForNumberOfPages:(NSInteger)n { return CGSizeMake(n > 0 ? Dot + (n - 1) * Pitch + 2 * Side : 0, Height); }
- (CGSize)intrinsicContentSize { return [self sizeForNumberOfPages:_numberOfPages]; }
- (CGSize)sizeThatFits:(CGSize)s { return self.intrinsicContentSize; }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGRect b = self.bounds;
  CGFloat x = CGRectGetMidX(b) - (_numberOfPages - 1) * Pitch / 2;
  for (UIView *d in _dots) { d.center = CGPointMake(x, CGRectGetMidY(b)); x += Pitch; }
}
/// A tap on either side of the current dot moves one page.
- (void)endTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  [super endTrackingWithTouch:t withEvent:e];
  if (!t || !_numberOfPages) return;
  NSInteger old = _currentPage;
  self.currentPage = old + ([t locationInView:self].x < _dots[old].center.x ? -1 : 1);
  if (_currentPage != old) [self sendActionsForControlEvents:UIControlEventValueChanged];
}
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)accessibilityValue { return super.accessibilityValue ?: [NSString stringWithFormat:@"page %ld of %ld", (long)_currentPage + 1, (long)_numberOfPages]; }
@end
