#import "UIKitPrivate.h"

// Estimates, not measured against Apple's yet.
static const CGFloat Dot = 8, Bar = 26, Pitch = 18, Side = 11, Height = 26;

@interface UIPageControl ()
- (void)simProgressed;
@end
@interface UIPageControlProgress ()
@property(nonatomic, weak) UIPageControl *simControl;
- (void)simStart;
@end
@implementation UIPageControlProgress
- (void)setCurrentProgress:(float)p { _currentProgress = MAX(0, MIN(1, p)); [_simControl simProgressed]; }
- (BOOL)isProgressVisible { return _simControl.window != nil; }
- (void)simStart {
  id d = self.delegate;
  self.currentProgress = [d respondsToSelector:@selector(pageControlProgress:initialProgressForPage:)] ? [d pageControlProgress:self initialProgressForPage:_simControl.currentPage] : 0;
}
@end
@interface SIMProgressTick : NSObject <SIMFrameClient>
@property(nonatomic, weak) UIPageControlTimerProgress *progress;
@end
@interface UIPageControlTimerProgress ()
- (BOOL)simRun:(NSTimeInterval)now;
@end
@implementation SIMProgressTick
- (BOOL)simFrameAtTime:(NSTimeInterval)now { return [_progress simRun:now]; }
- (BOOL)simNeverSettles { return YES; }
@end
@implementation UIPageControlTimerProgress { NSMutableDictionary<NSNumber *, NSNumber *> *_durations; SIMProgressTick *_tick; NSTimeInterval _last; }
@dynamic delegate;
- (instancetype)init { return [self initWithPreferredDuration:5]; }
- (instancetype)initWithPreferredDuration:(NSTimeInterval)d { if ((self = [super init])) { _preferredDuration = d; _durations = [NSMutableDictionary new]; } return self; }
- (void)setDuration:(NSTimeInterval)d forPage:(NSInteger)p { _durations[@(p)] = @(d); }
- (NSTimeInterval)durationForPage:(NSInteger)p { NSNumber *n = _durations[@(p)]; return n ? n.doubleValue : _preferredDuration; }
- (void)resumeTimer {
  if (_running) return;
  _running = YES; _last = 0;
  _tick = [SIMProgressTick new];
  _tick.progress = self;
  SIMAddFrameClient(_tick);
}
- (void)pauseTimer { _running = NO; _tick.progress = nil; _tick = nil; }
- (BOOL)simRun:(NSTimeInterval)now {
  if (!_running) return NO;
  NSTimeInterval step = _last > 0 ? now - _last : 0;
  _last = now;
  UIPageControl *c = self.simControl;
  if (!c.window || !c.numberOfPages) return YES;
  NSTimeInterval all = [self durationForPage:c.currentPage];
  self.currentProgress = all > 0 ? self.currentProgress + step / all : 1;
  id<UIPageControlTimerProgressDelegate> d = self.delegate;
  if ([d respondsToSelector:@selector(pageControlTimerProgressDidChange:)]) [d pageControlTimerProgressDidChange:self];
  if (self.currentProgress < 1) return _running;
  NSInteger next = c.currentPage + 1;
  if (next >= c.numberOfPages) { if (!_resetsToInitialPageAfterEnd) { [self pauseTimer]; return NO; } next = 0; }
  if ([d respondsToSelector:@selector(pageControlTimerProgress:shouldAdvanceToPage:)] && ![d pageControlTimerProgress:self shouldAdvanceToPage:next]) { [self pauseTimer]; return NO; }
  c.currentPage = next;
  [c sendActionsForControlEvents:UIControlEventValueChanged];
  return _running;
}
@end

@implementation UIPageControl { NSMutableArray<UIView *> *_dots; UIView *_fill; }
- (void)setProgress:(UIPageControlProgress *)p {
  _progress.simControl = nil;
  _progress = p;
  p.simControl = self;
  if (p && !_fill) { _fill = [UIView new]; _fill.userInteractionEnabled = NO; }
  if (!p) { [_fill removeFromSuperview]; _fill = nil; }
  [p simStart];
  [self simColour];
  [self invalidateIntrinsicContentSize];
  [self setNeedsLayout];
}
- (void)simProgressed { [UIView performWithoutAnimation:^{ [self setNeedsLayout]; [self layoutIfNeeded]; }]; }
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
- (void)setCurrentPage:(NSInteger)p {
  p = MAX(0, MIN(p, _numberOfPages - 1));
  BOOL moved = p != _currentPage;
  _currentPage = p;
  [self simColour];
  if (moved && _progress) { [_progress simStart]; [self setNeedsLayout]; }
}
- (void)setPageIndicatorTintColor:(UIColor *)c { _pageIndicatorTintColor = c; [self simColour]; }
- (void)setCurrentPageIndicatorTintColor:(UIColor *)c { _currentPageIndicatorTintColor = c; [self simColour]; }
- (void)setHidesForSinglePage:(BOOL)h { _hidesForSinglePage = h; [self simColour]; }
- (void)simColour {
  [_dots enumerateObjectsUsingBlock:^(UIView *d, NSUInteger i, BOOL *stop) {
    d.backgroundColor = (NSInteger)i == _currentPage && !self->_progress ? _currentPageIndicatorTintColor ?: UIColor.whiteColor : _pageIndicatorTintColor ?: [UIColor colorWithWhite:1 alpha:0.3];
    d.hidden = _hidesForSinglePage && _numberOfPages == 1;
  }];
  _fill.backgroundColor = _currentPageIndicatorTintColor ?: UIColor.whiteColor;
}
- (CGSize)sizeForNumberOfPages:(NSInteger)n { return CGSizeMake(n > 0 ? (_progress ? Bar : Dot) + (n - 1) * Pitch + 2 * Side : 0, Height); }
- (CGSize)intrinsicContentSize { return [self sizeForNumberOfPages:_numberOfPages]; }
- (CGSize)sizeThatFits:(CGSize)s { return self.intrinsicContentSize; }
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUIPageControl]; }]; }
- (void)simPlaceUIPageControl {
  [super layoutSubviews];
  CGRect b = self.bounds;
  CGFloat x = CGRectGetMidX(b) - (_numberOfPages - 1) * Pitch / 2;
  if (!_progress) {
    for (UIView *d in _dots) { d.bounds = CGRectMake(0, 0, Dot, Dot); d.center = CGPointMake(x, CGRectGetMidY(b)); x += Pitch; }
    return;
  }
  x -= Dot / 2 + (Bar - Dot) / 2;
  for (NSUInteger i = 0; i < _dots.count; i++) {
    CGFloat w = (NSInteger)i == _currentPage ? Bar : Dot;
    _dots[i].frame = CGRectMake(x, CGRectGetMidY(b) - Dot / 2, w, Dot);
    x += w + Pitch - Dot;
  }
  UIView *now = _numberOfPages ? _dots[_currentPage] : nil;
  now.clipsToBounds = YES;
  if (now && _fill.superview != now) [now addSubview:_fill];
  _fill.frame = CGRectMake(0, 0, Bar * _progress.currentProgress, Dot);
}
/// A tap on either side of the current dot moves one page.
- (void)endTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  [super endTrackingWithTouch:t withEvent:e];
  if (!t || !_numberOfPages) return;
  NSInteger old = _currentPage;
  self.currentPage = old + ([self simAcross:[t locationInView:self].x] < [self simAcross:_dots[old].center.x] ? -1 : 1);
  if (_currentPage != old) [self sendActionsForControlEvents:UIControlEventValueChanged];
}
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)accessibilityValue { return super.accessibilityValue ?: [NSString stringWithFormat:@"page %ld of %ld", (long)_currentPage + 1, (long)_numberOfPages]; }
@end
