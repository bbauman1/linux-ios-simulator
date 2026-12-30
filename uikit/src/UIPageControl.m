#import "UIKitPrivate.h"

// Measured on iOS 18, except for the bar that shows progress. Pictures in place of dots have the same room around them.
static const CGFloat Dot = 23.0 / 3, Bar = 26, Gap = 10, Side = 15, Above = 9;
// With more pages, a row of eight dots moves along, and the dots at an end where it goes on are smaller.
static const NSInteger Most = 8;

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

@implementation UIPageControl {
  NSMutableArray<UIView *> *_dots;
  UIView *_fill, *_back;
  NSMutableDictionary<NSNumber *, UIImage *> *_images, *_currentImages;
  NSInteger _shown, _from, _first;  // _first: the page of the first of eight dots
  CGSize _dot;
  CGFloat _down;
}
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) [self simBegin];
  return self;
}
- (instancetype)initWithCoder:(NSCoder *)c {
  if ((self = [super initWithCoder:c])) [self simBegin];
  return self;
}
- (void)simBegin {
  if (_dots) return;
  _dots = [NSMutableArray new];
  _images = [NSMutableDictionary new];
  _currentImages = [NSMutableDictionary new];
  _allowsContinuousInteraction = YES;
  self.opaque = NO;
}
- (void)setProgress:(UIPageControlProgress *)p {
  _progress.simControl = nil;
  _progress = p;
  p.simControl = self;
  if (p && !_fill) { _fill = [UIView new]; _fill.userInteractionEnabled = NO; }
  if (!p) { [_fill removeFromSuperview]; _fill = nil; }
  [p simStart];
  [self simChanged];
}
- (void)simProgressed { [UIView performWithoutAnimation:^{ [self setNeedsLayout]; [self layoutIfNeeded]; }]; }
- (void)simChanged {
  [self simColour];
  [self invalidateIntrinsicContentSize];
  [self setNeedsLayout];
}
- (void)setNumberOfPages:(NSInteger)n {
  _numberOfPages = MAX(0, n);
  while ((NSInteger)_dots.count > _numberOfPages) { [_dots.lastObject removeFromSuperview]; [_dots removeLastObject]; }
  while ((NSInteger)_dots.count < _numberOfPages) {
    UIView *d = [[UIView alloc] initWithFrame:CGRectMake(0, 0, Dot, Dot)];
    d.userInteractionEnabled = NO;
    [self addSubview:d];
    [_dots addObject:d];
  }
  _shown = _currentPage = MAX(0, MIN(_currentPage, _numberOfPages - 1));
  [self simChanged];
}
- (void)setCurrentPage:(NSInteger)p {
  p = MAX(0, MIN(p, _numberOfPages - 1));
  BOOL moved = p != _currentPage;
  _shown = _currentPage = p;
  [self simColour];
  if (moved && _progress) [_progress simStart];
  if (moved && _numberOfPages > Most && self.window) [UIView animateWithDuration:0.25 animations:^{ [self setNeedsLayout]; [self layoutIfNeeded]; }];
  else if (moved) [self setNeedsLayout];
}
- (void)updateCurrentPageDisplay { _shown = _currentPage; [self simColour]; [self setNeedsLayout]; }
- (void)setPageIndicatorTintColor:(UIColor *)c { _pageIndicatorTintColor = c; [self simColour]; }
- (void)setCurrentPageIndicatorTintColor:(UIColor *)c { _currentPageIndicatorTintColor = c; [self simColour]; }
- (void)setHidesForSinglePage:(BOOL)h { _hidesForSinglePage = h; [self simColour]; }
- (void)setBackgroundStyle:(UIPageControlBackgroundStyle)s { _backgroundStyle = s; [self simShowBack]; }
- (void)setDirection:(UIPageControlDirection)d { _direction = d; [self simChanged]; }
- (void)setPreferredIndicatorImage:(UIImage *)i { _preferredIndicatorImage = i; [self simColour]; }
- (void)setPreferredCurrentPageIndicatorImage:(UIImage *)i { _preferredCurrentPageIndicatorImage = i; [self simColour]; }
- (UIImage *)indicatorImageForPage:(NSInteger)p { return _images[@(p)]; }
- (void)setIndicatorImage:(UIImage *)i forPage:(NSInteger)p { _images[@(p)] = i; [self simColour]; }
- (UIImage *)currentPageIndicatorImageForPage:(NSInteger)p { return _currentImages[@(p)]; }
- (void)setCurrentPageIndicatorImage:(UIImage *)i forPage:(NSInteger)p { _currentImages[@(p)] = i; [self simColour]; }
- (void)simShowBack {
  BOOL shows = _backgroundStyle == UIPageControlBackgroundStyleProminent
      || (_backgroundStyle == UIPageControlBackgroundStyleAutomatic && _interactionState == UIPageControlInteractionStateContinuous);
  if (shows && !_back) {
    _back = [[UIView alloc] initWithFrame:self.bounds];
    _back.userInteractionEnabled = NO;
    _back.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) {
      return [UIColor colorWithWhite:t.userInterfaceStyle == UIUserInterfaceStyleDark ? 52 / 255.0 : 239 / 255.0 alpha:0.6];
    }];
    [self insertSubview:_back atIndex:0];
    [self setNeedsLayout];
  }
  _back.hidden = !shows;
}
/// A picture in place of the dot of a page.
- (UIImage *)simImage:(NSInteger)page now:(BOOL)now {
  UIImage *i = now ? _currentImages[@(page)] ?: _preferredCurrentPageIndicatorImage : nil;
  i = i ?: _images[@(page)] ?: _preferredIndicatorImage;
  return i.symbolImage ? [i imageWithConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:10]] : i;
}
- (void)simColour {
  CGSize was = _dot;
  _dot = CGSizeMake(Dot, Dot);
  if (_preferredIndicatorImage || _preferredCurrentPageIndicatorImage || _images.count || _currentImages.count) {
    CGSize most = CGSizeZero;
    for (NSInteger i = 0; i < _numberOfPages; i++)
      for (int now = 0; now < 2; now++) { UIImage *m = [self simImage:i now:now]; CGSize s = m ? m.size : CGSizeMake(Dot, Dot); most = CGSizeMake(MAX(most.width, s.width), MAX(most.height, s.height)); }
    if (_numberOfPages) _dot = most;
  }
  if (!CGSizeEqualToSize(was, _dot)) { [self invalidateIntrinsicContentSize]; [self setNeedsLayout]; }
  [_dots enumerateObjectsUsingBlock:^(UIView *d, NSUInteger i, BOOL *stop) {
    BOOL now = (NSInteger)i == self->_shown && !self->_progress;
    UIColor *c = now ? self->_currentPageIndicatorTintColor ?: UIColor.whiteColor : self->_pageIndicatorTintColor ?: [UIColor colorWithWhite:1 alpha:0.3];
    UIImage *picture = [self simImage:i now:now];
    UIImageView *v = (id)[d viewWithTag:'pict'];
    if (picture) {
      if (!v) { v = [UIImageView new]; v.tag = 'pict'; [d addSubview:v]; }
      v.image = [picture imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
      v.tintColor = c;
      CGSize s = picture.size;
      v.bounds = CGRectMake(0, 0, s.width, s.height);
      v.center = CGPointMake(CGRectGetMidX(d.bounds), CGRectGetMidY(d.bounds));
    } else [v removeFromSuperview];
    d.backgroundColor = picture ? UIColor.clearColor : c;
    d.layer.cornerRadius = picture ? 0 : d.bounds.size.height / 2;
    d.hidden = self->_hidesForSinglePage && self->_numberOfPages == 1;
  }];
  _fill.backgroundColor = _currentPageIndicatorTintColor ?: UIColor.whiteColor;
}
- (BOOL)simUpright { return _direction == UIPageControlDirectionTopToBottom || _direction == UIPageControlDirectionBottomToTop; }
- (CGSize)sizeForNumberOfPages:(NSInteger)n {
  BOOL up = self.simUpright;
  CGFloat w = _dot.width > 0 ? (up ? _dot.height : _dot.width) : Dot, h = _dot.width > 0 ? (up ? _dot.width : _dot.height) : Dot;
  n = MIN(n, Most);
  CGSize s = CGSizeMake(n > 0 ? (_progress ? Bar : w) + (n - 1) * (w + Gap) + 2 * Side : 0, h + 2 * Above);
  return up ? CGSizeMake(s.height, s.width) : s;
}
- (CGSize)intrinsicContentSize { return [self sizeForNumberOfPages:_numberOfPages]; }
- (CGSize)sizeThatFits:(CGSize)s { return self.intrinsicContentSize; }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGRect b = self.bounds;
  BOOL upright = self.simUpright;
  BOOL back = _direction == UIPageControlDirectionBottomToTop || _direction == UIPageControlDirectionRightToLeft
      || (_direction == UIPageControlDirectionNatural && self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft);
  CGFloat wide = upright ? _dot.height : _dot.width, high = upright ? _dot.width : _dot.height;
  NSInteger n = MIN(_numberOfPages, Most), last = _numberOfPages - Most;
  if (last <= 0) _first = 0;
  else _first = MAX(0, MIN(last, _shown > _first + 5 ? _shown - 5 : _shown < _first + 2 ? _shown - 2 : _first));
  CGFloat length = (n - 1) * (wide + Gap) + (_progress ? Bar : wide), at = -length / 2 - _first * (wide + Gap);
  CGPoint mid = CGPointMake(CGRectGetMidX(b), CGRectGetMidY(b));
  for (NSUInteger i = 0; i < _dots.count; i++) {
    BOOL bar = _progress && (NSInteger)i == _currentPage;
    CGFloat w = bar ? Bar : wide, m = (at + w / 2) * (back ? -1 : 1), scale = 1;
    NSInteger slot = (NSInteger)i - _first;
    if (_first > 0 && slot < 2) scale = slot == 1 ? 0.75 : 0.48;
    if (_first < last && slot > Most - 3) scale = slot == Most - 2 ? 0.75 : 0.48;
    if (bar) scale = 1;
    _dots[i].alpha = slot >= 0 && slot < Most ? 1 : 0;
    _dots[i].transform = CGAffineTransformMakeScale(scale, scale);
    _dots[i].bounds = upright ? CGRectMake(0, 0, high, w) : CGRectMake(0, 0, w, high);
    if (_dots[i].layer.cornerRadius) _dots[i].layer.cornerRadius = high / 2;
    UIView *picture = [_dots[i] viewWithTag:'pict'];
    if (picture) picture.center = CGPointMake(CGRectGetMidX(_dots[i].bounds), CGRectGetMidY(_dots[i].bounds));
    _dots[i].center = upright ? CGPointMake(mid.x, mid.y + m) : CGPointMake(mid.x + m, mid.y);
    at += w + Gap;
  }
  CGSize s = [self sizeForNumberOfPages:_numberOfPages];
  _back.frame = CGRectMake(mid.x - s.width / 2, mid.y - s.height / 2, s.width, s.height);
  _back.layer.cornerRadius = MIN(s.width, s.height) / 2;
  if (!_progress) return;
  UIView *now = _numberOfPages ? _dots[_currentPage] : nil;
  now.clipsToBounds = YES;
  if (now && _fill.superview != now) [now addSubview:_fill];
  CGFloat done = Bar * _progress.currentProgress, start = back ? Bar - done : 0;
  _fill.frame = upright ? CGRectMake(0, start, high, done) : CGRectMake(start, 0, done, high);
}
- (void)simMoveTo:(NSInteger)page how:(UIPageControlInteractionState)how {
  page = MAX(0, MIN(page, _numberOfPages - 1));
  if (page == _currentPage) return;
  NSInteger shown = _shown;
  _interactionState = how;
  self.currentPage = page;
  if (_defersCurrentPageDisplay) { _shown = shown; [self simColour]; }
  [self sendActionsForControlEvents:UIControlEventValueChanged];
}
/// How far along the dots a touch is, in the order of the pages.
- (CGFloat)simAlong:(UITouch *)t {
  CGPoint p = [t locationInView:self];
  if (_numberOfPages < 2) return 0;
  CGPoint a = _dots[0].center, z = _dots.lastObject.center;
  return self.simUpright ? (z.y > a.y ? p.y : -p.y) : (z.x > a.x ? p.x : -p.x);
}
- (BOOL)beginTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  _down = [self simAlong:t];
  _from = _currentPage;
  return [super beginTrackingWithTouch:t withEvent:e];
}
/// Sliding along the dots runs through the pages.
- (BOOL)continueTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  CGFloat moved = [self simAlong:t] - _down;
  if (_allowsContinuousInteraction && _numberOfPages > 1 && (_interactionState == UIPageControlInteractionStateContinuous || fabs(moved) > 10)) {
    _interactionState = UIPageControlInteractionStateContinuous;
    [self simShowBack];
    [self simMoveTo:_from + lround(moved / ((self.simUpright ? _dot.height : _dot.width) + Gap)) how:UIPageControlInteractionStateContinuous];
  }
  return [super continueTrackingWithTouch:t withEvent:e];
}
/// A tap on either side of the current dot moves one page.
- (void)endTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e {
  [super endTrackingWithTouch:t withEvent:e];
  if (_interactionState != UIPageControlInteractionStateContinuous && t && _numberOfPages > 1) {
    CGPoint c = _dots[_currentPage].center, a = _dots[0].center, z = _dots.lastObject.center;
    CGFloat now = self.simUpright ? (z.y > a.y ? c.y : -c.y) : (z.x > a.x ? c.x : -c.x);
    [self simMoveTo:_currentPage + ([self simAlong:t] < now ? -1 : 1) how:UIPageControlInteractionStateDiscrete];
  }
  _interactionState = UIPageControlInteractionStateNone;
  [self simShowBack];
}
- (void)cancelTrackingWithEvent:(UIEvent *)e {
  [super cancelTrackingWithEvent:e];
  _interactionState = UIPageControlInteractionStateNone;
  [self simShowBack];
}
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)simAccessibilityRole { return @"slider"; }
- (NSArray *)simAccessibilityChildren { return @[]; }
- (CGRect)simAccessibilityRect { CGRect b = self.bounds; b.size.height += 5; return b; }
- (NSString *)accessibilityValue { return super.accessibilityValue ?: [NSString stringWithFormat:@"page %ld of %ld", (long)_currentPage + 1, (long)_numberOfPages]; }
@end
