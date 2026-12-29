// Private. The renderer handle behind a CALayer, and whole-tree passes.
#pragma once
#import <QuartzCore/QuartzCore.h>
#import "SIMBridge.h"

/// Goes up whenever a layer becomes dirty, to notice layout that causes more.
extern NSUInteger SIMLayoutStamp;
/// Running animations that will end by themselves.
extern NSInteger SIMFiniteAnimations;

@interface CALayer ()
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
- (void)simDisplayTree;
@end
