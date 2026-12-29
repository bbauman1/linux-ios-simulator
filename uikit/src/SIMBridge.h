// Private. Conversions between CoreGraphics types and the renderer's C types,
// and the animation state shared by UIView and CALayer.
#pragma once
#import <CoreGraphics/CoreGraphics.h>
#include "simrender.h"

static inline SrRect SIMRect(CGRect r) { return sr_rect(r.origin.x, r.origin.y, r.size.width, r.size.height); }
static inline SrPoint SIMPoint(CGPoint p) { return sr_point(p.x, p.y); }
static inline SrColor SIMColor(CGColorRef _Nullable c) {
  const CGFloat *k = CGColorGetComponents(c);
  return k ? sr_rgba(k[0], k[1], k[2], k[3]) : sr_rgba(0, 0, 0, 0);
}

/// Parameters in force inside a UIView animation block. nil outside one.
@interface SIMAnimationState : NSObject
@property(nonatomic) double duration, delay;
@property(nonatomic) double c1x, c1y, c2x, c2y;
@property(nonatomic) BOOL spring, beginFromCurrentState, repeats, autoreverses, allowsUserInteraction;
@property(nonatomic) double stiffness, damping, initialVelocity;
@property(nonatomic) NSInteger pending;  // running animations, plus one while the block runs
@property(nonatomic) BOOL allFinished;
@property(nonatomic, copy, nullable) void (^completion)(BOOL finished);
+ (nullable SIMAnimationState *)current;
+ (void)push:(nullable SIMAnimationState *)state;  // nil disables animation until popped
+ (void)pop;
- (void)retainPending;
- (void)releasePendingFinished:(BOOL)finished;
@end

/// The media clock. Real time by default; a test host can take it over.
extern double SIMNow(void);
extern void SIMSetClockOverride(double t);  // NAN returns to real time
