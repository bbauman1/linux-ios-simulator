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

@implementation UIPageControl {
  NSMutableArray<UIView *> *_dots;
  UIView *_fill, *_back;
  NSMutableDictionary<NSNumber *, UIImage *> *_images, *_currentImages;
  NSInteger _shown, _from;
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
  if (moved && _progress) { [_progress simStart]; [self setNeedsLayout]; }
}
- (void)updateCurrentPageDisplay { _shown = _currentPage; [self simColour]; }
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
    _back.backgroundColor = UIColor.tertiarySystemFillColor;
    [self insertSubview:_back atIndex:0];
    [self setNeedsLayout];
  }
  _back.hidden = !shows;
}
/// A picture in place of the dot of a page.
- (UIImage *)simImage:(NSInteger)page now:(BOOL)now {
  UIImage *i = now ? _currentImages[@(page)] ?: _preferredCurrentPageIndicatorImage : nil;
  return i ?: _images[@(page)] ?: _preferredIndicatorImage;
}
- (void)simColour {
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
      v.frame = CGRectMake((Dot - s.width) / 2, (Dot - s.height) / 2, s.width, s.height);
    } else [v removeFromSuperview];
    d.backgroundColor = picture ? UIColor.clearColor : c;
    d.layer.cornerRadius = picture ? 0 : Dot / 2;
    d.hidden = self->_hidesForSinglePage && self->_numberOfPages == 1;
  }];
  _fill.backgroundColor = _currentPageIndicatorTintColor ?: UIColor.whiteColor;
}
- (BOOL)simUpright { return _direction == UIPageControlDirectionTopToBottom || _direction == UIPageControlDirectionBottomToTop; }
- (CGSize)sizeForNumberOfPages:(NSInteger)n {
  CGSize s = CGSizeMake(n > 0 ? (_progress ? Bar : Dot) + (n - 1) * Pitch + 2 * Side : 0, Height);
  return self.simUpright ? CGSizeMake(s.height, s.width) : s;
}
- (CGSize)intrinsicContentSize { return [self sizeForNumberOfPages:_numberOfPages]; }
- (CGSize)sizeThatFits:(CGSize)s { return self.intrinsicContentSize; }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGRect b = self.bounds;
  BOOL upright = self.simUpright;
  BOOL back = _direction == UIPageControlDirectionBottomToTop || _direction == UIPageControlDirectionRightToLeft
      || (_direction == UIPageControlDirectionNatural && self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft);
  CGFloat length = (_numberOfPages - 1) * Pitch + (_progress ? Bar : Dot), at = -length / 2;
  CGPoint mid = CGPointMake(CGRectGetMidX(b), CGRectGetMidY(b));
  for (NSUInteger i = 0; i < _dots.count; i++) {
    CGFloat w = _progress && (NSInteger)i == _currentPage ? Bar : Dot, m = (at + w / 2) * (back ? -1 : 1);
    _dots[i].bounds = upright ? CGRectMake(0, 0, Dot, w) : CGRectMake(0, 0, w, Dot);
    _dots[i].center = upright ? CGPointMake(mid.x, mid.y + m) : CGPointMake(mid.x + m, mid.y);
    at += w + Pitch - Dot;
  }
  CGSize s = [self sizeForNumberOfPages:_numberOfPages];
  _back.frame = CGRectMake(mid.x - s.width / 2, mid.y - s.height / 2, s.width, s.height);
  _back.layer.cornerRadius = MIN(s.width, s.height) / 2;
  if (!_progress) return;
  UIView *now = _numberOfPages ? _dots[_currentPage] : nil;
  now.clipsToBounds = YES;
  if (now && _fill.superview != now) [now addSubview:_fill];
  CGFloat done = Bar * _progress.currentProgress, start = back ? Bar - done : 0;
  _fill.frame = upright ? CGRectMake(0, start, Dot, done) : CGRectMake(start, 0, done, Dot);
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
    [self simMoveTo:_from + lround(moved / Pitch) how:UIPageControlInteractionStateContinuous];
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
- (NSString *)accessibilityValue { return super.accessibilityValue ?: [NSString stringWithFormat:@"page %ld of %ld", (long)_currentPage + 1, (long)_numberOfPages]; }
@end
