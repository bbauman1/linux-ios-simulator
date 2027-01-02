// Private. Conversions between CoreGraphics types and the renderer's C types,
// and the animation state shared by UIView and CALayer.
#pragma once
#pragma clang diagnostic ignored "-Wnullability-completeness"
#import <CoreGraphics/CoreGraphics.h>
#include "simrender.h"

static inline SrRect SIMRect(CGRect r) { return sr_rect(r.origin.x, r.origin.y, r.size.width, r.size.height); }
static inline SrPoint SIMPoint(CGPoint p) { return sr_point(p.x, p.y); }
static inline SrColor SIMColor(CGColorRef _Nullable c) {
  const CGFloat *k = CGColorGetComponents(c);
  return k ? sr_rgba(k[0], k[1], k[2], k[3]) : sr_rgba(0, 0, 0, 0);
}

// The objects behind CGPathRef, CGImageRef and CGContextRef.
// What CFGetTypeID (objc-frameworks) asks objects that aren't Foundation's for. Core Foundation's own numbers are below 100.
enum { SIMTypeColor = 100, SIMTypeColorSpace, SIMTypePath, SIMTypeImage, SIMTypeContext, SIMTypePattern, SIMTypeLayer };
#define SIM_TYPE_ID(n) - (unsigned long)sim_cfTypeID { return n; }

@interface SIMCGColor : NSObject { @public CGFloat c[4]; /* in sRGB */ id _space; CGFloat _own[5]; /* what a color of another space was made from */ }
@end
@interface SIMCGPath : NSObject { @public SrPath *_p; }
- (instancetype)initTaking:(SrPath *)p;
@end
@interface SIMCGImage : NSObject { @public SrImage *_i; BOOL _opaque; /* made without an alpha channel */ BOOL _mask; /* from CGImageMaskCreate; white is where it paints */ BOOL _drawn; /* by UIGraphics, whose pictures have blue first at Apple */
  /* What CGImageCreate was given, which its data provider and the other getters give back. Without it: RGBA with the alpha multiplied in. */
  id _pixels, _space; size_t _stride; uint32_t _info; uint8_t _bits, _pixelBits; }
- (instancetype)initTaking:(SrImage *)i;
@end
@class SIMPatternPaint;
/// What the renderer's own state doesn't hold: the patterns and color spaces to fill [0] and stroke [1] with. Copied before each change.
@interface SIMPaints : NSObject <NSCopying> { @public SIMPatternPaint *_paint[2]; id _space[2]; CGSize _phase; CGFloat _alpha; }
@end
@interface SIMCGContext : NSObject { @public SIMPaints *_paints; /* nil if nothing was set */ NSMutableDictionary<NSNumber *, SIMPaints *> *_savedPaints; /* by the depth of the saved state */ SrContext *_c; SIMCGPath *_path; CGAffineTransform _text; NSMutableArray<NSNumber *> *_textModes; /* one for each saved state */ CGFloat _flipped; /* a bitmap's height: its y axis points up */ CGFloat _pixels; /* of an image's point, 0 for the screen's */ }
- (instancetype)initTaking:(SrContext *)c;
@property(nonatomic, readonly) CGContextRef ref;
@end
extern void SIMForgetPattern(CGContextRef _Nullable c, int i);
extern void SIMPaintsAlpha(CGContextRef _Nonnull c, CGFloat a);
extern uint32_t SIMDrawPatterns(CGContextRef _Nonnull c, SrPath *_Nonnull path, uint32_t mode);
extern SrPath *_Nullable SIMPath(CGPathRef _Nullable p);
extern SrImage *_Nullable SIMImage(CGImageRef _Nullable i);
extern SrContext *_Nullable SIMContext(CGContextRef _Nullable c);
extern CGTextDrawingMode SIMTextMode(CGContextRef _Nonnull c);

/// Parameters in force inside a UIView animation block. nil outside one.
@interface SIMAnimationState : NSObject
@property(nonatomic) double duration, delay;
@property(nonatomic) double c1x, c1y, c2x, c2y;
@property(nonatomic) BOOL spring, beginFromCurrentState, repeats, autoreverses, allowsUserInteraction;
@property(nonatomic) double repeatCount;  // 0 is once
@property(nonatomic) double stiffness, damping, initialVelocity;
@property(nonatomic) NSInteger pending;  // running animations, plus one while the block runs
@property(nonatomic) BOOL allFinished;
@property(nonatomic, copy, nullable) void (^completion)(BOOL finished);
/// Takes changes instead of animating them (keyframe blocks, property animators). Values are arrays of `count` doubles.
@property(nonatomic, copy, nullable) void (^recorder)(id _Nonnull layer, int property, const double *_Nonnull from, const double *_Nonnull to, int count);
+ (nullable SIMAnimationState *)current;
+ (void)push:(nullable SIMAnimationState *)state;  // nil disables animation until popped
+ (void)pop;
- (void)retainPending;
- (void)releasePendingFinished:(BOOL)finished;
@end

/// Stacks that each thread has for itself, so that pictures can be drawn in the background.
typedef NS_ENUM(int, SIMStackKind) { SIMStackContexts, SIMStackImageContexts, SIMStackAnimations, SIMStackTransactions, SIMStackTraits, SIMStackCount };
extern NSMutableArray *_Nonnull SIMThreadStack(SIMStackKind kind);

/// The media clock. Real time by default; a test host can take it over.
extern double SIMNow(void);
extern void SIMSetClockOverride(double t);  // NAN returns to real time
