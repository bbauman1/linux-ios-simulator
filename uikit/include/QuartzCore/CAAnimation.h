// Clean-room subset of Core Animation's timing, animations, transactions and display link.
#pragma once
#import <CoreGraphics/CoreGraphics.h>
@class CALayer;
NS_ASSUME_NONNULL_BEGIN

typedef NSString *CAMediaTimingFillMode NS_TYPED_ENUM;
CG_EXTERN CAMediaTimingFillMode const kCAFillModeForwards, kCAFillModeBackwards, kCAFillModeBoth, kCAFillModeRemoved;
@protocol CAMediaTiming
@property(nonatomic) CFTimeInterval beginTime;
@property(nonatomic) CFTimeInterval duration;
@property(nonatomic) float speed;
@property(nonatomic) CFTimeInterval timeOffset;
@property(nonatomic) float repeatCount;
@property(nonatomic) CFTimeInterval repeatDuration;
@property(nonatomic) BOOL autoreverses;
@property(nonatomic, copy) CAMediaTimingFillMode fillMode;
@end

typedef NSString *CAMediaTimingFunctionName NS_TYPED_ENUM;
CG_EXTERN CAMediaTimingFunctionName const kCAMediaTimingFunctionLinear, kCAMediaTimingFunctionEaseIn, kCAMediaTimingFunctionEaseOut,
    kCAMediaTimingFunctionEaseInEaseOut, kCAMediaTimingFunctionDefault;
@interface CAMediaTimingFunction : NSObject <NSCopying>
+ (instancetype)functionWithName:(CAMediaTimingFunctionName)name;
+ (instancetype)functionWithControlPoints:(float)c1x :(float)c1y :(float)c2x :(float)c2y;
- (instancetype)initWithControlPoints:(float)c1x :(float)c1y :(float)c2x :(float)c2y;
- (void)getControlPointAtIndex:(size_t)idx values:(float *)ptr;
@end

@protocol CAAction
- (void)runActionForKey:(NSString *)event object:(id)anObject arguments:(nullable NSDictionary *)dict;
@end
@interface NSNull (CAActionAdditions) <CAAction>
@end

@class CAAnimation;
@protocol CAAnimationDelegate <NSObject>
@optional
- (void)animationDidStart:(CAAnimation *)anim;
- (void)animationDidStop:(CAAnimation *)anim finished:(BOOL)flag;
@end
typedef struct CAFrameRateRange { float minimum, maximum, preferred; } CAFrameRateRange;

@interface CAAnimation : NSObject <NSCopying, CAMediaTiming, CAAction>
+ (instancetype)animation;
@property(nullable, nonatomic, strong) CAMediaTimingFunction *timingFunction;
@property(nullable, nonatomic, strong) id<CAAnimationDelegate> delegate;
@property(nonatomic, getter=isRemovedOnCompletion) BOOL removedOnCompletion;
/// Kept, but not followed: animations run at the screen's 60 frames a second.
@property(nonatomic) CAFrameRateRange preferredFrameRateRange;
@end

typedef NSString *CAValueFunctionName NS_TYPED_ENUM;
extern CAValueFunctionName const kCAValueFunctionRotateX, kCAValueFunctionRotateY, kCAValueFunctionRotateZ;
extern CAValueFunctionName const kCAValueFunctionScale, kCAValueFunctionScaleX, kCAValueFunctionScaleY, kCAValueFunctionScaleZ;
extern CAValueFunctionName const kCAValueFunctionTranslate, kCAValueFunctionTranslateX, kCAValueFunctionTranslateY, kCAValueFunctionTranslateZ;
/// Turns numbers into transforms for an animation of "transform". Those with three numbers, and those along z other than rotation, don't animate yet.
@interface CAValueFunction : NSObject
+ (nullable instancetype)functionWithName:(CAValueFunctionName)name;
@property(nonatomic, readonly) CAValueFunctionName name;
@end
@interface CAPropertyAnimation : CAAnimation
@property(nullable, nonatomic, strong) CAValueFunction *valueFunction;
+ (instancetype)animationWithKeyPath:(nullable NSString *)path;
@property(nullable, nonatomic, copy) NSString *keyPath;
@property(nonatomic, getter=isAdditive) BOOL additive;
@property(nonatomic, getter=isCumulative) BOOL cumulative;
@end

@interface CABasicAnimation : CAPropertyAnimation
@property(nullable, nonatomic, strong) id fromValue, toValue, byValue;
@end

typedef NSString *CAAnimationCalculationMode NS_TYPED_ENUM;
CG_EXTERN CAAnimationCalculationMode const kCAAnimationLinear, kCAAnimationDiscrete, kCAAnimationPaced, kCAAnimationCubic, kCAAnimationCubicPaced;
typedef NSString *CAAnimationRotationMode NS_TYPED_ENUM;
CG_EXTERN CAAnimationRotationMode const kCAAnimationRotateAuto, kCAAnimationRotateAutoReverse;
@interface CAKeyframeAnimation : CAPropertyAnimation
@property(nullable, nonatomic, copy) NSArray *values;
@property(nullable, nonatomic) CGPathRef path;
@property(nullable, nonatomic, copy) NSArray<NSNumber *> *keyTimes;
@property(nullable, nonatomic, copy) NSArray<CAMediaTimingFunction *> *timingFunctions;
@property(nonatomic, copy) CAAnimationCalculationMode calculationMode;
/// Kept, but the layer doesn't turn along its path yet.
@property(nullable, nonatomic, copy) CAAnimationRotationMode rotationMode;
@end

@interface CASpringAnimation : CABasicAnimation
- (instancetype)initWithPerceptualDuration:(CFTimeInterval)perceptualDuration bounce:(CGFloat)bounce;
@property(nonatomic) CGFloat mass, stiffness, damping, initialVelocity;
@property(nonatomic) BOOL allowsOverdamping;
@property(nonatomic, readonly) CFTimeInterval settlingDuration, perceptualDuration;
@property(nonatomic, readonly) CGFloat bounce;
@end

@interface CAAnimationGroup : CAAnimation
@property(nullable, nonatomic, copy) NSArray<CAAnimation *> *animations;
@end

typedef NSString *CATransitionType NS_TYPED_ENUM;
CG_EXTERN CATransitionType const kCATransitionFade, kCATransitionMoveIn, kCATransitionPush, kCATransitionReveal;
typedef NSString *CATransitionSubtype NS_TYPED_ENUM;
CG_EXTERN CATransitionSubtype const kCATransitionFromRight, kCATransitionFromLeft, kCATransitionFromTop, kCATransitionFromBottom;
@interface CATransition : CAAnimation
@property(nonatomic, copy) CATransitionType type;
@property(nullable, nonatomic, copy) CATransitionSubtype subtype;
/// Kept; the whole transition plays.
@property(nonatomic) float startProgress, endProgress;
@end

CG_EXTERN NSString *const kCATransactionAnimationDuration, *const kCATransactionDisableActions, *const kCATransactionAnimationTimingFunction,
    *const kCATransactionCompletionBlock;
@interface CATransaction : NSObject
+ (void)begin;
+ (void)commit;
+ (void)flush;
+ (void)lock;
+ (void)unlock;
+ (CFTimeInterval)animationDuration;
+ (void)setAnimationDuration:(CFTimeInterval)dur;
+ (nullable CAMediaTimingFunction *)animationTimingFunction;
+ (void)setAnimationTimingFunction:(nullable CAMediaTimingFunction *)function;
+ (BOOL)disableActions;
+ (void)setDisableActions:(BOOL)flag;
+ (nullable void (^)(void))completionBlock;
+ (void)setCompletionBlock:(nullable void (^)(void))block;
+ (nullable id)valueForKey:(NSString *)key;
+ (void)setValue:(nullable id)anObject forKey:(NSString *)key;
@end

CG_EXTERN const CAFrameRateRange CAFrameRateRangeDefault;
CG_EXTERN CAFrameRateRange CAFrameRateRangeMake(float minimum, float maximum, float preferred);

@interface CADisplayLink : NSObject
+ (CADisplayLink *)displayLinkWithTarget:(id)target selector:(SEL)sel;
- (void)addToRunLoop:(NSRunLoop *)runloop forMode:(NSRunLoopMode)mode;
- (void)removeFromRunLoop:(NSRunLoop *)runloop forMode:(NSRunLoopMode)mode;
- (void)invalidate;
@property(nonatomic, readonly) CFTimeInterval timestamp, duration, targetTimestamp;
@property(nonatomic, getter=isPaused) BOOL paused;
@property(nonatomic) NSInteger preferredFramesPerSecond;
#ifndef __swift__
/// The older way to say it: every so many of 60 frames.
@property(nonatomic) NSInteger frameInterval;
#endif
@property(nonatomic) CAFrameRateRange preferredFrameRateRange;
@end
NS_ASSUME_NONNULL_END
