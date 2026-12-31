#import "SIMTransition.h"

@implementation SIMCapture { NSMutableArray<UIViewPropertyAnimator *> *_animators; NSMutableArray<NSNumber *> *_delays; }
static SIMCapture *gCapture;
+ (SIMCapture *)current { return gCapture; }
- (instancetype)init { if ((self = [super init])) { _animators = [NSMutableArray new]; _delays = [NSMutableArray new]; } return self; }
- (void)run:(void (NS_NOESCAPE ^)(void))b {
  SIMCapture *outer = gCapture;
  gCapture = self;
  @try { b(); } @finally { gCapture = outer; }
}
- (void)addAnimations:(void (^)(void))a state:(SIMAnimationState *)s duration:(NSTimeInterval)d delay:(NSTimeInterval)delay completion:(void (^)(BOOL))c {
  // Under the finger everything moves evenly; the curve counts once it is let go.
  UICubicTimingParameters *t = !s || s.spring ? [[UICubicTimingParameters alloc] initWithAnimationCurve:UIViewAnimationCurveEaseOut]
      : [[UICubicTimingParameters alloc] initWithControlPoint1:CGPointMake(s.c1x, s.c1y) controlPoint2:CGPointMake(s.c2x, s.c2y)];
  UIViewPropertyAnimator *p = [[UIViewPropertyAnimator alloc] initWithDuration:d timingParameters:t];
  [p addAnimations:a];
  if (c) [p addCompletion:^(UIViewAnimatingPosition where) { c(YES); }];
  [self addAnimator:p delay:delay];
}
- (void)addAnimator:(UIViewPropertyAnimator *)p delay:(NSTimeInterval)d {
  if ([_animators indexOfObjectIdenticalTo:p] != NSNotFound) return;
  [_animators addObject:p];
  [_delays addObject:@(d)];
  SIMCapture *outer = gCapture;
  gCapture = nil;
  [p pauseAnimation];
  gCapture = outer;
}
- (void)place:(double)f {
  for (NSUInteger i = 0; i < _animators.count; i++) {
    double d = _animators[i].duration;
    _animators[i].fractionComplete = d > 0 ? MAX(0, MIN(1, (f * _duration - _delays[i].doubleValue) / d)) : f;
  }
}
- (void)goOnFrom:(double)f back:(BOOL)back speed:(double)speed {
  double left = MAX(0.01, (back ? f : 1 - f) * _duration / MAX(0.01, speed));
  for (UIViewPropertyAnimator *p in [_animators copy]) {
    if (back) p.reversed = YES;
    [p continueAnimationWithTimingParameters:nil durationFactor:left / MAX(0.001, p.duration)];
  }
}
@end

@implementation SIMTransitionContext
- (UIView *)containerView { return nil; }
- (BOOL)isAnimated { return YES; }
- (UIModalPresentationStyle)presentationStyle { return UIModalPresentationNone; }
- (void)completeTransition:(BOOL)f { void (^c)(BOOL) = _complete; _complete = nil; _interactive = NO; if (c) c(f && !_transitionWasCancelled); _simCapture = nil; _simInteractor = nil; }
- (UIViewController *)viewControllerForKey:(NSString *)k { return nil; }
- (UIView *)viewForKey:(NSString *)k { return nil; }
- (CGRect)initialFrameForViewController:(UIViewController *)vc { return CGRectZero; }
- (CGRect)finalFrameForViewController:(UIViewController *)vc { return CGRectZero; }
- (void)updateInteractiveTransition:(CGFloat)p { _simCoordinator.percentComplete = MAX(0, MIN(1, p)); }
- (void)finishInteractiveTransition { if (!_interactive) return; _interactive = NO; [_simCoordinator simInteractionEnded:NO]; }
- (void)cancelInteractiveTransition { if (!_interactive) return; _interactive = NO; _transitionWasCancelled = YES; [_simCoordinator simInteractionEnded:YES]; }
- (void)pauseInteractiveTransition { _interactive = YES; }
- (void)simReset { _transitionWasCancelled = NO; _simCapture = nil; }
- (void)simStart:(NSTimeInterval)d alongside:(void (^)(void))alongside {
  id<UIViewControllerInteractiveTransitioning> i = _simInteractor;
  _interactive = i && !([i respondsToSelector:@selector(wantsInteractiveStart)] && !i.wantsInteractiveStart);
  if (_interactive) [_simCoordinator simInteractionStarted];
  if ([i isKindOfClass:[UIPercentDrivenInteractiveTransition class]]) {
    _simCapture = [SIMCapture new];
    _simCapture.duration = d;
    [_simCapture run:^{ [UIView animateWithDuration:d animations:alongside]; }];
  } else [UIView animateWithDuration:d animations:alongside];
  if (i) [i startInteractiveTransition:self]; else [_simAnimator animateTransition:self];
}
@end

@implementation SIMPageTransition
- (UIView *)containerView { return _container; }
- (UIViewController *)viewControllerForKey:(NSString *)k { return [k isEqual:UITransitionContextFromViewControllerKey] ? _from : [k isEqual:UITransitionContextToViewControllerKey] ? _to : nil; }
- (UIView *)viewForKey:(NSString *)k { return [k isEqual:UITransitionContextFromViewKey] ? _from.view : [k isEqual:UITransitionContextToViewKey] ? _to.view : nil; }
- (CGRect)initialFrameForViewController:(UIViewController *)vc { return vc == _from ? UIEdgeInsetsInsetRect(_container.bounds, self.fromKept) : CGRectZero; }
- (CGRect)finalFrameForViewController:(UIViewController *)vc { return vc == _to ? UIEdgeInsetsInsetRect(_container.bounds, self.toKept) : CGRectZero; }
@end


@implementation UIPercentDrivenInteractiveTransition { __weak SIMTransitionContext *_context; int _ended; }
- (instancetype)init { if ((self = [super init])) { _completionSpeed = 1; _wantsInteractiveStart = YES; _completionCurve = UIViewAnimationCurveEaseInOut; } return self; }
- (CGFloat)duration { return _context.simCapture.duration; }
- (void)startInteractiveTransition:(id<UIViewControllerContextTransitioning>)c {
  if (![(id)c isKindOfClass:[SIMTransitionContext class]]) return;
  SIMTransitionContext *x = (id)c;
  _context = x;
  _percentComplete = 0;
  id<UIViewControllerAnimatedTransitioning> a = x.simAnimator;
  [x.simCapture run:^{
    if ([a respondsToSelector:@selector(interruptibleAnimatorForTransition:)]) [x.simCapture addAnimator:(id)[a interruptibleAnimatorForTransition:x] delay:0];
    else [a animateTransition:x];
  }];
  [x.simCapture place:0];
  int ended = _wantsInteractiveStart ? _ended : 1;  // let go before it could start
  _ended = 0;
  if (ended) [self simEnd:ended < 0];
}
- (void)updateInteractiveTransition:(CGFloat)p {
  p = MAX(0, MIN(1, p));
  SIMTransitionContext *x = _context;
  if (!x.simCapture || (!x.interactive && _wantsInteractiveStart)) return;
  _percentComplete = p;
  [x.simCapture place:p];
  [x updateInteractiveTransition:p];
}
- (void)pauseInteractiveTransition { [_context pauseInteractiveTransition]; }
- (void)simEnd:(BOOL)back {
  SIMTransitionContext *x = _context;
  if (!x.simCapture) { _ended = back ? -1 : 1; return; }
  if (!x.interactive && _wantsInteractiveStart) return;
  if (back) [x cancelInteractiveTransition]; else [x finishInteractiveTransition];
  [x.simCapture goOnFrom:_percentComplete back:back speed:_completionSpeed];
}
- (void)finishInteractiveTransition { [self simEnd:NO]; }
- (void)cancelInteractiveTransition { [self simEnd:YES]; }
@end
