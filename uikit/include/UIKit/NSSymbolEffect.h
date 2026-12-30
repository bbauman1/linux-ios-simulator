// The effects of Apple's Symbols framework, for Objective-C. Swift has its own, in frameworks/Sources/Symbols.
#pragma once
#import <UIKit/UIImageView.h>
#ifndef __swift__
NS_ASSUME_NONNULL_BEGIN
@interface NSSymbolEffect : NSObject <NSCopying>
@end
@interface NSSymbolContentTransition : NSObject <NSCopying>
@end

@interface NSSymbolPulseEffect : NSSymbolEffect
+ (instancetype)effect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end
@interface NSSymbolBounceEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)bounceUpEffect;
+ (instancetype)bounceDownEffect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end
@interface NSSymbolVariableColorEffect : NSSymbolEffect
+ (instancetype)effect;
- (instancetype)effectWithIterative;
- (instancetype)effectWithCumulative;
- (instancetype)effectWithReversing;
- (instancetype)effectWithNonReversing;
- (instancetype)effectWithHideInactiveLayers;
- (instancetype)effectWithDimInactiveLayers;
@end
@interface NSSymbolScaleEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)scaleUpEffect;
+ (instancetype)scaleDownEffect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end
@interface NSSymbolAppearEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)appearUpEffect;
+ (instancetype)appearDownEffect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end
@interface NSSymbolDisappearEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)disappearUpEffect;
+ (instancetype)disappearDownEffect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end
@interface NSSymbolWiggleEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)wiggleClockwiseEffect;
+ (instancetype)wiggleCounterClockwiseEffect;
+ (instancetype)wiggleLeftEffect;
+ (instancetype)wiggleRightEffect;
+ (instancetype)wiggleUpEffect;
+ (instancetype)wiggleDownEffect;
+ (instancetype)wiggleForwardEffect;
+ (instancetype)wiggleBackwardEffect;
+ (instancetype)wiggleCustomAngleEffect:(double)angle;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end
@interface NSSymbolRotateEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)rotateClockwiseEffect;
+ (instancetype)rotateCounterClockwiseEffect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end
@interface NSSymbolBreatheEffect : NSSymbolEffect
+ (instancetype)effect;
+ (instancetype)breathePulseEffect;
+ (instancetype)breathePlainEffect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
@end
@interface NSSymbolDrawOnEffect : NSSymbolEffect
+ (instancetype)effect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
- (instancetype)effectWithIndividually;
@end
@interface NSSymbolDrawOffEffect : NSSymbolEffect
+ (instancetype)effect;
- (instancetype)effectWithByLayer;
- (instancetype)effectWithWholeSymbol;
- (instancetype)effectWithIndividually;
- (instancetype)effectWithReversed;
- (instancetype)effectWithNonReversed;
@end

@interface NSSymbolReplaceContentTransition : NSSymbolContentTransition
+ (instancetype)transition;
+ (instancetype)replaceDownUpTransition;
+ (instancetype)replaceUpUpTransition;
+ (instancetype)replaceOffUpTransition;
- (instancetype)transitionWithByLayer;
- (instancetype)transitionWithWholeSymbol;
@end
/// Keeps what two symbols have in common, such as the bell of `bell` and `bell.slash`.
@interface NSSymbolMagicReplaceContentTransition : NSSymbolContentTransition
+ (instancetype)transitionWithFallback:(NSSymbolReplaceContentTransition *)fallback;
@end
@interface NSSymbolReplaceContentTransition (Magic)
+ (NSSymbolMagicReplaceContentTransition *)magicTransitionWithFallback:(NSSymbolReplaceContentTransition *)fallback;
@end
@interface NSSymbolAutomaticContentTransition : NSSymbolContentTransition
+ (instancetype)transition;
@end

@interface NSSymbolEffectOptionsRepeatBehavior : NSObject <NSCopying>
+ (instancetype)behaviorPeriodic;
+ (instancetype)behaviorPeriodicWithCount:(NSInteger)count;
+ (instancetype)behaviorPeriodicWithDelay:(double)delay;
+ (instancetype)behaviorPeriodicWithCount:(NSInteger)count delay:(double)delay;
+ (instancetype)behaviorContinuous;
@end
@interface NSSymbolEffectOptions : NSObject <NSCopying>
+ (instancetype)options;
+ (instancetype)optionsWithRepeating;
- (instancetype)optionsWithRepeating;
+ (instancetype)optionsWithNonRepeating;
- (instancetype)optionsWithNonRepeating;
+ (instancetype)optionsWithRepeatCount:(NSInteger)count;
- (instancetype)optionsWithRepeatCount:(NSInteger)count;
+ (instancetype)optionsWithSpeed:(double)speed;
- (instancetype)optionsWithSpeed:(double)speed;
+ (instancetype)optionsWithRepeatBehavior:(NSSymbolEffectOptionsRepeatBehavior *)behavior;
- (instancetype)optionsWithRepeatBehavior:(NSSymbolEffectOptionsRepeatBehavior *)behavior;
@end

@interface UISymbolEffectCompletionContext : NSObject
@property(nonatomic, readonly, getter=isFinished) BOOL finished;
@property(nullable, nonatomic, weak, readonly) id sender;
@property(nullable, nonatomic, readonly) NSSymbolEffect *effect;
@property(nullable, nonatomic, readonly) NSSymbolContentTransition *contentTransition;
@end
typedef void (^UISymbolEffectCompletion)(UISymbolEffectCompletionContext *context);

@interface UIImageView (NSSymbolEffect)
- (void)addSymbolEffect:(NSSymbolEffect *)effect;
- (void)addSymbolEffect:(NSSymbolEffect *)effect options:(NSSymbolEffectOptions *)options;
- (void)addSymbolEffect:(NSSymbolEffect *)effect options:(NSSymbolEffectOptions *)options animated:(BOOL)animated;
- (void)addSymbolEffect:(NSSymbolEffect *)effect options:(NSSymbolEffectOptions *)options animated:(BOOL)animated completion:(nullable UISymbolEffectCompletion)completion;
- (void)removeSymbolEffectOfType:(NSSymbolEffect *)effect;
- (void)removeSymbolEffectOfType:(NSSymbolEffect *)effect options:(NSSymbolEffectOptions *)options;
- (void)removeSymbolEffectOfType:(NSSymbolEffect *)effect options:(NSSymbolEffectOptions *)options animated:(BOOL)animated;
- (void)removeSymbolEffectOfType:(NSSymbolEffect *)effect options:(NSSymbolEffectOptions *)options animated:(BOOL)animated completion:(nullable UISymbolEffectCompletion)completion;
- (void)removeAllSymbolEffects;
- (void)removeAllSymbolEffectsWithOptions:(NSSymbolEffectOptions *)options;
- (void)removeAllSymbolEffectsWithOptions:(NSSymbolEffectOptions *)options animated:(BOOL)animated;
- (void)setSymbolImage:(UIImage *)symbolImage withContentTransition:(NSSymbolContentTransition *)transition;
- (void)setSymbolImage:(UIImage *)symbolImage withContentTransition:(NSSymbolContentTransition *)transition options:(NSSymbolEffectOptions *)options;
- (void)setSymbolImage:(UIImage *)symbolImage withContentTransition:(NSSymbolContentTransition *)transition options:(NSSymbolEffectOptions *)options completion:(nullable UISymbolEffectCompletion)completion;
@end
NS_ASSUME_NONNULL_END
#endif
