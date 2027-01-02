// Private. The renderer handle behind a CALayer, and whole-tree passes.
#pragma once
#import <QuartzCore/QuartzCore.h>
#import "SIMBridge.h"

/// Goes up whenever a layer becomes dirty, to notice layout that causes more.
extern NSUInteger SIMLayoutStamp;
@interface CALayer (SIMFilters)
- (void)simKeepFilters:(NSArray *)f;  // stores them without drawing them
@end
@interface CABackdropLayer : CALayer
@property(nonatomic) CGFloat scale;
@property(nonatomic, copy) NSString *groupName;
@property(nonatomic, readonly) BOOL simOwnFilters;  // set by the app, which ends the system's material
- (void)simOfferFilters;                            // those of a blur effect, for apps that pick some of them
@end
/// Running animations that will end by themselves.
extern void SIMAfterLayout(dispatch_block_t block);
extern NSInteger SIMFiniteAnimations;
/// Set while animations are added that say themselves when they begin. All others begin with the frame that shows them first.
extern BOOL SIMAnimationsStartExactly;
extern void SIMStartFreshAnimations(void);
// Contents whose pixels change by themselves, such as an IOSurface that Metal draws into. A layer shows what is in them when a frame ends.
@protocol SIMLiveContents <NSObject>
- (uint64_t)simChanges;                      // another number after each change
- (CGImageRef)simCopyImageIn:(CGRect)unit;   // the part that a contentsRect names
@end
extern void SIMRefreshLiveContents(void);
/// For who keeps the time of animations that were just added: tells how much later they started.
extern void SIMWhenFreshAnimationsStart(void (^clock)(double later));

/// First in the root classes whose objects live as long as someone holds their Swift half: see so_share in uikit-bridge/.
/// Always NULL for apps that don't use that module.
#define SIM_SWIFT_HALF @package void *_simSwift; @private

/// What a layer's filters take from its sublayers. See CAFilter.m.
@interface SIMFilterSources : NSObject
- (instancetype)initWithNames:(NSSet *)names;
- (void)hideIn:(CALayer *)layer;
- (void)maskIn:(CALayer *)layer;
- (void)end;
@end

/// What CAMetalLayer, which is written in Swift, answers to.
@protocol SIMShowsDrawables
- (void)simShowsDrawables;
@end

@interface CALayer ()
@property(nonatomic, strong, nullable) SIMFilterSources *simFilterSources;
/// Set on layers that belong to views: they animate only as part of a UIView animation, never by themselves.
@property(nonatomic) BOOL simFollowsViews;
/// A layer that UIKit adds to a view's for itself, and that apps' indexes don't count.
@property(nonatomic) BOOL simInternal;
@property(nonatomic, readonly) NSArray<CALayer *> *_Nonnull simSublayers;  // with those
/// Animations added with addAnimation:forKey:, by key.
@property(nonatomic, strong) NSMutableDictionary *simRecords;
/// Set while animations of the app's own properties have the layer drawn in every frame.
@property(nonatomic, strong) id simRedraw;
/// Adds to the renderer's layer. `begin` is on the layer's clock.
- (void)simRun:(SrAnimation *_Nonnull)a key:(const char *_Nonnull)key begin:(double)begin finite:(BOOL)finite
        states:(NSArray<SIMAnimationState *> *_Nullable)states done:(void (^_Nullable)(BOOL finished))done;
/// Set on a window's layer while the window is showing.
@property(nonatomic) BOOL simIsScreenRoot;
@property(nonatomic, readonly) BOOL simOnScreen;
+ (SrLayerKind)simLayerKind;
@property(nonatomic, readonly) SrLayer *_Nonnull srLayer;
/// Set a renderer property, animating it inside a UIView animation block.
- (void)simSet:(SrLayerProperty)p values:(const double *_Nonnull)v count:(int32_t)n;
- (void)simSet:(SrLayerProperty)p number:(double)v;
- (void)simSet:(SrLayerProperty)p color:(CGColorRef _Nullable)c;
- (double)simNumber:(SrLayerProperty)p;
- (void)simLayoutTree;
@property(nonatomic, readonly) BOOL simIsLayingOut;  // in its own `layoutSublayers`
@property(nonatomic, readonly) BOOL simRestless;  // the last layout asked for another one each time
- (void)simDisplayTree;
@end

@interface CALayer (SIMLeaving)
/// What happens to a layer's animations when it leaves the screen: all but those that are meant to stay end.
- (void)simRemovePassingAnimations;
@end
@interface CALayer (SIMOwnProperties)
@property(nonatomic, readonly) BOOL simOwnMoves;
/// Gives `shown` what animations make of the app's own properties at that time.
- (void)simPutOwnInto:(CALayer *)shown at:(double)now;
@end
@interface CABasicAnimation ()
@property(nonatomic, strong, nullable) id simModelPath;
@end
@interface CAKeyframeAnimation ()
@property(nonatomic) int simPart;  // which number of its points it moves; -1: all
@end
@interface CASpringAnimation ()
- (double)simDamping;
@end
extern void SIMSpringFor(double duration, double bounce, double *_Nonnull stiffness, double *_Nonnull damping);
extern NSString *_Nullable SIMNameOfProperty(SrLayerProperty p);
/// The counters of open CATransactions that have a completion block.
extern NSArray *_Nullable SIMTransactionStates(void);
extern void SIMEndImplicitTransaction(void);

/// What a layer shows, without its own transform and opacity. +1.
extern SrImage *_Nullable SIMCopyLayerImage(CALayer *_Nonnull layer);
extern void SIMDrawLayer(CALayer *_Nonnull layer, SrContext *_Nonnull c);  // the same as shapes and text
typedef NS_ENUM(int, SIMTransitionKind) {
  SIMTransitionFade,
  SIMTransitionPushFromRight, SIMTransitionPushFromLeft, SIMTransitionPushFromTop, SIMTransitionPushFromBottom,
  SIMTransitionMoveInFromRight, SIMTransitionMoveInFromLeft, SIMTransitionMoveInFromTop, SIMTransitionMoveInFromBottom,
  SIMTransitionRevealFromRight, SIMTransitionRevealFromLeft, SIMTransitionRevealFromTop, SIMTransitionRevealFromBottom,
  SIMTransitionFlipFromLeft, SIMTransitionFlipFromRight, SIMTransitionFlipFromTop, SIMTransitionFlipFromBottom,
};
/// Goes from a picture of the layer before `changes` to one after it.
extern void SIMTransitionLayer(CALayer *_Nonnull layer, SIMTransitionKind kind, SIMAnimationState *_Nonnull state, void (^_Nonnull changes)(void));
extern void SIMRunTransition(CALayer *_Nonnull layer, CATransition *_Nonnull t);
