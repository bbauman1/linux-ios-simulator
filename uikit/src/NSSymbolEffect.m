#import "UIKitPrivate.h"
// What the effects ask for, in the numbers that simAddSymbolEffect takes (those of SimSymbolEffect in symbols/).

@implementation NSSymbolEffect { @public NSInteger _kind, _way, _scope; double _angle; BOOL _plain, _cumulative, _reverses, _hides; }
static id Make(Class c, NSInteger kind, NSInteger way) { NSSymbolEffect *e = [c new]; e->_kind = kind; e->_way = way; return e; }
- (id)copyWithZone:(NSZone *)z {
  NSSymbolEffect *e = Make(self.class, _kind, _way);
  e->_scope = _scope; e->_angle = _angle; e->_plain = _plain; e->_cumulative = _cumulative; e->_reverses = _reverses; e->_hides = _hides;
  return e;
}
- (NSArray *)simNumbers { return @[@(_way), @(_scope), @(_angle), @(_plain), @(_cumulative), @(_reverses), @(_hides)]; }
- (BOOL)isEqual:(id)o { return [o class] == self.class && ((NSSymbolEffect *)o)->_kind == _kind && [[o simNumbers] isEqual:self.simNumbers]; }
- (NSUInteger)hash { return _kind * 8 + _way; }
@end
#define SCOPES \
  - (instancetype)effectWithByLayer { NSSymbolEffect *e = [self copy]; e->_scope = 0; return (id)e; } \
  - (instancetype)effectWithWholeSymbol { NSSymbolEffect *e = [self copy]; e->_scope = 1; return (id)e; }
#define SET(name, what) - (instancetype)name { NSSymbolEffect *e = [self copy]; what; return (id)e; }
#define START(name, kind, way) + (instancetype)name { return Make(self, kind, way); }

@implementation NSSymbolAppearEffect
START(effect, 0, 0) START(appearUpEffect, 0, 1) START(appearDownEffect, 0, 2) SCOPES
@end
@implementation NSSymbolDisappearEffect
START(effect, 1, 0) START(disappearUpEffect, 1, 1) START(disappearDownEffect, 1, 2) SCOPES
@end
@implementation NSSymbolBounceEffect
START(effect, 2, 0) START(bounceUpEffect, 2, 1) START(bounceDownEffect, 2, 2) SCOPES
@end
@implementation NSSymbolBreatheEffect
START(effect, 3, 0) START(breathePulseEffect, 3, 0) SCOPES
+ (instancetype)breathePlainEffect { NSSymbolEffect *e = Make(self, 3, 0); e->_plain = YES; return (id)e; }
@end
@implementation NSSymbolPulseEffect
START(effect, 4, 0) SCOPES
@end
@implementation NSSymbolRotateEffect
START(effect, 5, 0) START(rotateClockwiseEffect, 5, 5) START(rotateCounterClockwiseEffect, 5, 6) SCOPES
@end
@implementation NSSymbolScaleEffect
START(effect, 6, 0) START(scaleUpEffect, 6, 1) START(scaleDownEffect, 6, 2) SCOPES
@end
@implementation NSSymbolWiggleEffect
START(effect, 7, 0) START(wiggleUpEffect, 7, 1) START(wiggleDownEffect, 7, 2) START(wiggleLeftEffect, 7, 3) START(wiggleRightEffect, 7, 4)
START(wiggleBackwardEffect, 7, 3) START(wiggleForwardEffect, 7, 4) START(wiggleClockwiseEffect, 7, 5) START(wiggleCounterClockwiseEffect, 7, 6) SCOPES
+ (instancetype)wiggleCustomAngleEffect:(double)angle { NSSymbolEffect *e = Make(self, 7, 7); e->_angle = angle; return (id)e; }
@end
@implementation NSSymbolVariableColorEffect
START(effect, 8, 0)
SET(effectWithIterative, e->_cumulative = NO) SET(effectWithCumulative, e->_cumulative = YES)
SET(effectWithReversing, e->_reverses = YES) SET(effectWithNonReversing, e->_reverses = NO)
SET(effectWithHideInactiveLayers, e->_hides = YES) SET(effectWithDimInactiveLayers, e->_hides = NO)
@end
@implementation NSSymbolDrawOnEffect
START(effect, 9, 0) SCOPES SET(effectWithIndividually, e->_scope = 2)
@end
@implementation NSSymbolDrawOffEffect
START(effect, 10, 0) SCOPES SET(effectWithIndividually, e->_scope = 2) SET(effectWithReversed, e->_reverses = YES) SET(effectWithNonReversed, e->_reverses = NO)
@end

@implementation NSSymbolContentTransition { @public NSInteger _style; BOOL _magic; }
static id Turn(Class c, NSInteger style, BOOL magic) { NSSymbolContentTransition *t = [c new]; t->_style = style; t->_magic = magic; return t; }
- (id)copyWithZone:(NSZone *)z { return Turn(self.class, _style, _magic); }
- (BOOL)isEqual:(id)o { return [o class] == self.class && ((NSSymbolContentTransition *)o)->_style == _style && ((NSSymbolContentTransition *)o)->_magic == _magic; }
- (NSUInteger)hash { return _style; }
@end
@implementation NSSymbolReplaceContentTransition
+ (instancetype)transition { return Turn(self, 0, YES); }
+ (instancetype)replaceDownUpTransition { return Turn(self, 0, NO); }
+ (instancetype)replaceUpUpTransition { return Turn(self, 1, NO); }
+ (instancetype)replaceOffUpTransition { return Turn(self, 2, NO); }
- (instancetype)transitionWithByLayer { return [self copy]; }
- (instancetype)transitionWithWholeSymbol { return Turn(self.class, _style, NO); }
+ (NSSymbolMagicReplaceContentTransition *)magicTransitionWithFallback:(NSSymbolReplaceContentTransition *)f { return [NSSymbolMagicReplaceContentTransition transitionWithFallback:f]; }
@end
@implementation NSSymbolMagicReplaceContentTransition
+ (instancetype)transitionWithFallback:(NSSymbolReplaceContentTransition *)f { return Turn(self, f->_style, YES); }
@end
@implementation NSSymbolAutomaticContentTransition
+ (instancetype)transition { return Turn(self, 0, YES); }
@end

@implementation NSSymbolEffectOptionsRepeatBehavior { @public NSInteger _count; double _delay; BOOL _continuous; }
static id Repeat(Class c, NSInteger count, double delay, BOOL on) { NSSymbolEffectOptionsRepeatBehavior *b = [c new]; b->_count = count; b->_delay = delay; b->_continuous = on; return b; }
+ (instancetype)behaviorPeriodic { return Repeat(self, 0, -1, NO); }
+ (instancetype)behaviorPeriodicWithCount:(NSInteger)n { return Repeat(self, n, -1, NO); }
+ (instancetype)behaviorPeriodicWithDelay:(double)d { return Repeat(self, 0, d, NO); }
+ (instancetype)behaviorPeriodicWithCount:(NSInteger)n delay:(double)d { return Repeat(self, n, d, NO); }
+ (instancetype)behaviorContinuous { return Repeat(self, 0, 0, YES); }
- (id)copyWithZone:(NSZone *)z { return Repeat(self.class, _count, _delay, _continuous); }
@end
@implementation NSSymbolEffectOptions { @public double _speed; NSInteger _repeats; NSSymbolEffectOptionsRepeatBehavior *_behavior; }  // _repeats: 1 yes, -1 no, 0 up to the effect
- (instancetype)init { if ((self = [super init])) _speed = 1; return self; }
- (id)copyWithZone:(NSZone *)z { NSSymbolEffectOptions *o = [self.class new]; o->_speed = _speed; o->_repeats = _repeats; o->_behavior = _behavior; return o; }
+ (instancetype)options { return [self new]; }
- (instancetype)optionsWithRepeating { NSSymbolEffectOptions *o = [self copy]; o->_repeats = 1; o->_behavior = nil; return o; }
- (instancetype)optionsWithNonRepeating { NSSymbolEffectOptions *o = [self copy]; o->_repeats = -1; o->_behavior = nil; return o; }
- (instancetype)optionsWithSpeed:(double)s { NSSymbolEffectOptions *o = [self copy]; o->_speed = s; return o; }
- (instancetype)optionsWithRepeatBehavior:(NSSymbolEffectOptionsRepeatBehavior *)b { NSSymbolEffectOptions *o = [self copy]; o->_repeats = 0; o->_behavior = b; return o; }
- (instancetype)optionsWithRepeatCount:(NSInteger)n { return [self optionsWithRepeatBehavior:[NSSymbolEffectOptionsRepeatBehavior behaviorPeriodicWithCount:n]]; }
+ (instancetype)optionsWithRepeating { return [[self new] optionsWithRepeating]; }
+ (instancetype)optionsWithNonRepeating { return [[self new] optionsWithNonRepeating]; }
+ (instancetype)optionsWithSpeed:(double)s { return [[self new] optionsWithSpeed:s]; }
+ (instancetype)optionsWithRepeatCount:(NSInteger)n { return [[self new] optionsWithRepeatCount:n]; }
+ (instancetype)optionsWithRepeatBehavior:(NSSymbolEffectOptionsRepeatBehavior *)b { return [[self new] optionsWithRepeatBehavior:b]; }
@end

@implementation UISymbolEffectCompletionContext { @public BOOL _finished; __weak id _sender; NSSymbolEffect *_effect; NSSymbolContentTransition *_contentTransition; }
- (BOOL)isFinished { return _finished; }
- (id)sender { return _sender; }
- (NSSymbolEffect *)effect { return _effect; }
- (NSSymbolContentTransition *)contentTransition { return _contentTransition; }
@end
static void (^Told(UISymbolEffectCompletion done, id sender, NSSymbolEffect *e, NSSymbolContentTransition *t))(BOOL) {
  if (!done) return nil;
  __weak id from = sender;
  return ^(BOOL finished) {
    UISymbolEffectCompletionContext *c = [UISymbolEffectCompletionContext new];
    c->_finished = finished; c->_sender = from; c->_effect = e; c->_contentTransition = t;
    done(c);
  };
}

@implementation UIImageView (NSSymbolEffect)
- (void)addSymbolEffect:(NSSymbolEffect *)e { [self addSymbolEffect:e options:[NSSymbolEffectOptions options]]; }
- (void)addSymbolEffect:(NSSymbolEffect *)e options:(NSSymbolEffectOptions *)o { [self addSymbolEffect:e options:o animated:YES]; }
- (void)addSymbolEffect:(NSSymbolEffect *)e options:(NSSymbolEffectOptions *)o animated:(BOOL)a { [self addSymbolEffect:e options:o animated:a completion:nil]; }
- (void)addSymbolEffect:(NSSymbolEffect *)e options:(NSSymbolEffectOptions *)o animated:(BOOL)a completion:(UISymbolEffectCompletion)done {
  NSSymbolEffectOptionsRepeatBehavior *b = o->_behavior;
  // A bounce and a wiggle play once, others go on until they are removed.
  NSInteger count = (e->_kind == 2 || e->_kind == 7) && o->_repeats != 1 ? 1 : 0;
  double delay = -1;
  if (b) { count = b->_count; delay = b->_continuous && e->_kind == 5 ? -1 : b->_delay; }
  if (o->_repeats < 0) count = 1;
  [self simAddSymbolEffect:e->_kind numbers:@[@(e->_way), @(e->_scope), @(e->_angle), @(MAX(o->_speed, 0.01)), @(count), @(delay), @(e->_plain), @(e->_cumulative), @(e->_reverses), @(e->_hides)]
                  animated:a completion:Told(done, self, e, nil)];
}
- (void)removeSymbolEffectOfType:(NSSymbolEffect *)e { [self removeSymbolEffectOfType:e options:[NSSymbolEffectOptions options]]; }
- (void)removeSymbolEffectOfType:(NSSymbolEffect *)e options:(NSSymbolEffectOptions *)o { [self removeSymbolEffectOfType:e options:o animated:YES]; }
- (void)removeSymbolEffectOfType:(NSSymbolEffect *)e options:(NSSymbolEffectOptions *)o animated:(BOOL)a { [self removeSymbolEffectOfType:e options:o animated:a completion:nil]; }
- (void)removeSymbolEffectOfType:(NSSymbolEffect *)e options:(NSSymbolEffectOptions *)o animated:(BOOL)a completion:(UISymbolEffectCompletion)done { [self simRemoveSymbolEffect:e->_kind animated:a completion:Told(done, self, e, nil)]; }
- (void)removeAllSymbolEffects { [self removeAllSymbolEffectsWithOptions:[NSSymbolEffectOptions options]]; }
- (void)removeAllSymbolEffectsWithOptions:(NSSymbolEffectOptions *)o { [self removeAllSymbolEffectsWithOptions:o animated:YES]; }
- (void)removeAllSymbolEffectsWithOptions:(NSSymbolEffectOptions *)o animated:(BOOL)a { [self simRemoveSymbolEffect:-1 animated:a completion:nil]; }
- (void)setSymbolImage:(UIImage *)i withContentTransition:(NSSymbolContentTransition *)t { [self setSymbolImage:i withContentTransition:t options:[NSSymbolEffectOptions options]]; }
- (void)setSymbolImage:(UIImage *)i withContentTransition:(NSSymbolContentTransition *)t options:(NSSymbolEffectOptions *)o { [self setSymbolImage:i withContentTransition:t options:o completion:nil]; }
- (void)setSymbolImage:(UIImage *)i withContentTransition:(NSSymbolContentTransition *)t options:(NSSymbolEffectOptions *)o completion:(UISymbolEffectCompletion)done {
  [self simReplaceSymbolWith:i style:t->_style magic:t->_magic speed:MAX(o->_speed, 0.01) completion:Told(done, self, nil, t)];
}
@end
