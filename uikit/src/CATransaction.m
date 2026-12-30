// CATransaction, CADisplayLink and timing functions.
#import "UIKitPrivate.h"

CAMediaTimingFillMode const kCAFillModeForwards = @"forwards", kCAFillModeBackwards = @"backwards", kCAFillModeBoth = @"both", kCAFillModeRemoved = @"removed";
CAMediaTimingFunctionName const kCAMediaTimingFunctionLinear = @"linear", kCAMediaTimingFunctionEaseIn = @"easeIn", kCAMediaTimingFunctionEaseOut = @"easeOut",
    kCAMediaTimingFunctionEaseInEaseOut = @"easeInEaseOut", kCAMediaTimingFunctionDefault = @"default";

@implementation CAMediaTimingFunction { float _c[4]; }
+ (instancetype)functionWithName:(CAMediaTimingFunctionName)n {
  if ([n isEqual:kCAMediaTimingFunctionLinear]) return [self functionWithControlPoints:0 :0 :1 :1];
  if ([n isEqual:kCAMediaTimingFunctionEaseIn]) return [self functionWithControlPoints:0.42 :0 :1 :1];
  if ([n isEqual:kCAMediaTimingFunctionEaseOut]) return [self functionWithControlPoints:0 :0 :0.58 :1];
  if ([n isEqual:kCAMediaTimingFunctionEaseInEaseOut]) return [self functionWithControlPoints:0.42 :0 :0.58 :1];
  if ([n isEqual:kCAMediaTimingFunctionDefault]) return [self functionWithControlPoints:0.25 :0.1 :0.25 :1];
  [NSException raise:NSInvalidArgumentException format:@"Unknown timing function %@", n];
  return nil;
}
+ (instancetype)functionWithControlPoints:(float)a :(float)b :(float)c :(float)d { return [[self alloc] initWithControlPoints:a :b :c :d]; }
- (instancetype)initWithControlPoints:(float)a :(float)b :(float)c :(float)d {
  if ((self = [super init])) { _c[0] = a; _c[1] = b; _c[2] = c; _c[3] = d; }
  return self;
}
- (void)getControlPointAtIndex:(size_t)i values:(float *)p {
  p[0] = i == 0 ? 0 : i == 3 ? 1 : _c[(i - 1) * 2];
  p[1] = i == 0 ? 0 : i == 3 ? 1 : _c[(i - 1) * 2 + 1];
}
- (id)copyWithZone:(NSZone *)z { return self; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[CAMediaTimingFunction class]] && !memcmp(_c, ((CAMediaTimingFunction *)o)->_c, sizeof _c); }
- (NSUInteger)hash { return (NSUInteger)(_c[0] * 1000 + _c[2] * 100000); }
@end

#pragma mark Transactions

NSString *const kCATransactionAnimationDuration = @"animationDuration", *const kCATransactionDisableActions = @"disableActions",
    *const kCATransactionAnimationTimingFunction = @"animationTimingFunction", *const kCATransactionCompletionBlock = @"completionBlock";

@interface SIMTransaction : NSObject { @public NSMutableDictionary *_values; SIMAnimationState *_waiting; }
@end
@implementation SIMTransaction
- (instancetype)init { if ((self = [super init])) _values = [NSMutableDictionary new]; return self; }
@end

// The first is the implicit transaction, which lasts until the end of the frame.
#define gTransactions SIMThreadStack(SIMStackTransactions)
static SIMTransaction *Top(void) {
  if (!gTransactions.count) [gTransactions addObject:[SIMTransaction new]];
  return gTransactions.lastObject;
}
static void Close(SIMTransaction *t) {
  SIMAnimationState *w = t->_waiting;
  // Animations that start in this frame's layout still count.
  if (w) SIMAfterLayout(^{ [w releasePendingFinished:YES]; });
}
NSArray *SIMTransactionStates(void) {
  NSMutableArray *a = nil;
  for (SIMTransaction *t in gTransactions) if (t->_waiting) { if (!a) a = [NSMutableArray new]; [a addObject:t->_waiting]; }
  return a;
}
void SIMEndImplicitTransaction(void) {
  if (gTransactions.count != 1) return;
  SIMTransaction *t = gTransactions[0];
  [gTransactions removeAllObjects];
  Close(t);
}

@implementation CATransaction
+ (void)begin { Top(); [gTransactions addObject:[SIMTransaction new]]; }
+ (void)commit {
  if (gTransactions.count < 2) { SIMEndImplicitTransaction(); return; }
  SIMTransaction *t = gTransactions.lastObject;
  [gTransactions removeLastObject];
  Close(t);
}
+ (void)flush {
  SIMEndImplicitTransaction();
  for (UIWindow *w in UIApplication.sharedApplication.simWindows) [w layoutIfNeeded];
}
+ (void)lock {}
+ (void)unlock {}
+ (id)valueForKey:(NSString *)k {
  if ([k isEqual:kCATransactionCompletionBlock]) return self.completionBlock;
  for (SIMTransaction *t in gTransactions.reverseObjectEnumerator) if (t->_values[k]) return t->_values[k];
  return nil;
}
+ (void)setValue:(id)v forKey:(NSString *)k {
  if ([k isEqual:kCATransactionCompletionBlock]) self.completionBlock = v;
  else [Top()->_values setValue:v forKey:k];
}
+ (CFTimeInterval)animationDuration { id v = [self valueForKey:kCATransactionAnimationDuration]; return v ? [v doubleValue] : 0.25; }
+ (void)setAnimationDuration:(CFTimeInterval)d { [self setValue:@(d) forKey:kCATransactionAnimationDuration]; }
+ (CAMediaTimingFunction *)animationTimingFunction { return [self valueForKey:kCATransactionAnimationTimingFunction]; }
+ (void)setAnimationTimingFunction:(CAMediaTimingFunction *)f { [self setValue:f forKey:kCATransactionAnimationTimingFunction]; }
+ (BOOL)disableActions { return [[self valueForKey:kCATransactionDisableActions] boolValue]; }
+ (void)setDisableActions:(BOOL)d { [self setValue:@(d) forKey:kCATransactionDisableActions]; }
+ (void (^)(void))completionBlock { return Top()->_values[kCATransactionCompletionBlock]; }
+ (void)setCompletionBlock:(void (^)(void))b {
  SIMTransaction *t = Top();
  [t->_values setValue:[b copy] forKey:kCATransactionCompletionBlock];
  // It covers animations added from here on; an earlier block keeps waiting for its own.
  if (t->_waiting) Close(t);
  t->_waiting = nil;
  if (!b) return;
  void (^done)(void) = [b copy];
  t->_waiting = [SIMAnimationState new];
  t->_waiting.completion = ^(BOOL finished) { done(); };
  [t->_waiting retainPending];
}
@end

#pragma mark Display link

const CAFrameRateRange CAFrameRateRangeDefault = {0, 0, 0};
CAFrameRateRange CAFrameRateRangeMake(float a, float b, float c) { return (CAFrameRateRange){a, b, c}; }

@interface CADisplayLink () <SIMFrameClient>
@end
@implementation CADisplayLink { id _target; SEL _action; BOOL _added; }
+ (CADisplayLink *)displayLinkWithTarget:(id)t selector:(SEL)s {
  CADisplayLink *l = [self new];
  l->_target = t; l->_action = s;
  return l;
}
- (CFTimeInterval)duration { return 1 / 60.0; }
- (NSInteger)frameInterval { return _preferredFramesPerSecond ? MAX(1, 60 / _preferredFramesPerSecond) : 1; }
- (void)setFrameInterval:(NSInteger)n { _preferredFramesPerSecond = 60 / MAX(1, n); }
- (void)addToRunLoop:(NSRunLoop *)r forMode:(NSRunLoopMode)m { if (!_target) return; _added = YES; SIMAddFrameClient(self); }
- (void)removeFromRunLoop:(NSRunLoop *)r forMode:(NSRunLoopMode)m { _added = NO; }
- (void)invalidate { _added = NO; _target = nil; }
- (NSInteger)simFrameStep {
  double want = _preferredFramesPerSecond ?: _preferredFrameRateRange.preferred;
  return want > 0 ? MAX(1, (NSInteger)round(60 / want)) : 1;
}
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (!_added) return NO;
  double step = self.simFrameStep / 60.0;
  if (_paused || (_timestamp > 0 && now - _timestamp < step - 1 / 120.0)) return YES;
  _timestamp = now;
  _targetTimestamp = now + step;
  id target = _target;
  SIMPerform(target, _action, self, nil);
  return _added;
}
// A link may run for as long as the app does, so it says nothing about whether the screen has settled.
- (BOOL)simNeverSettles { return YES; }
@end
