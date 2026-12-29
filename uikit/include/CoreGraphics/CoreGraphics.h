// Clean-room subset of CoreGraphics, written from public documentation.
// CGFloat, CGPoint, CGSize and CGRect come from Foundation.
#pragma once
#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
#include <math.h>

// Foundation macros GNUstep doesn't define.
#ifndef NS_TYPED_ENUM
#define NS_TYPED_ENUM __attribute__((swift_wrapper(enum)))
#define NS_TYPED_EXTENSIBLE_ENUM __attribute__((swift_wrapper(struct)))
#endif
#ifndef NS_STRING_ENUM
#define NS_STRING_ENUM NS_TYPED_ENUM
#endif
#undef NS_UNAVAILABLE  // GNUstep defines it as nothing
#define NS_UNAVAILABLE __attribute__((unavailable))
#ifndef NS_DESIGNATED_INITIALIZER
#define NS_DESIGNATED_INITIALIZER __attribute__((objc_designated_initializer))
#endif
#ifndef NS_NOESCAPE
#define NS_NOESCAPE __attribute__((noescape))
#endif
typedef double CFTimeInterval;

#ifdef __cplusplus
#define CG_EXTERN extern "C"
#else
#define CG_EXTERN extern
#endif
#define CG_INLINE static inline

NS_ASSUME_NONNULL_BEGIN

CG_EXTERN const CGPoint CGPointZero;
CG_EXTERN const CGSize CGSizeZero;
CG_EXTERN const CGRect CGRectZero;
CG_EXTERN const CGRect CGRectNull;

CG_INLINE CGPoint CGPointMake(CGFloat x, CGFloat y) { CGPoint p; p.x = x; p.y = y; return p; }
CG_INLINE CGSize CGSizeMake(CGFloat w, CGFloat h) { CGSize s; s.width = w; s.height = h; return s; }
CG_INLINE CGRect CGRectMake(CGFloat x, CGFloat y, CGFloat w, CGFloat h) {
  CGRect r; r.origin = CGPointMake(x, y); r.size = CGSizeMake(w, h); return r;
}
CG_INLINE bool CGPointEqualToPoint(CGPoint a, CGPoint b) { return a.x == b.x && a.y == b.y; }
CG_INLINE bool CGSizeEqualToSize(CGSize a, CGSize b) { return a.width == b.width && a.height == b.height; }

CG_EXTERN CGRect CGRectStandardize(CGRect r);
CG_EXTERN CGFloat CGRectGetMinX(CGRect r);
CG_EXTERN CGFloat CGRectGetMidX(CGRect r);
CG_EXTERN CGFloat CGRectGetMaxX(CGRect r);
CG_EXTERN CGFloat CGRectGetMinY(CGRect r);
CG_EXTERN CGFloat CGRectGetMidY(CGRect r);
CG_EXTERN CGFloat CGRectGetMaxY(CGRect r);
CG_EXTERN CGFloat CGRectGetWidth(CGRect r);
CG_EXTERN CGFloat CGRectGetHeight(CGRect r);
CG_EXTERN bool CGRectIsNull(CGRect r);
CG_EXTERN bool CGRectIsEmpty(CGRect r);
CG_EXTERN bool CGRectEqualToRect(CGRect a, CGRect b);
CG_EXTERN bool CGRectContainsPoint(CGRect r, CGPoint p);
CG_EXTERN bool CGRectContainsRect(CGRect a, CGRect b);
CG_EXTERN bool CGRectIntersectsRect(CGRect a, CGRect b);
CG_EXTERN CGRect CGRectIntersection(CGRect a, CGRect b);
CG_EXTERN CGRect CGRectUnion(CGRect a, CGRect b);
CG_EXTERN CGRect CGRectInset(CGRect r, CGFloat dx, CGFloat dy);
CG_EXTERN CGRect CGRectOffset(CGRect r, CGFloat dx, CGFloat dy);
CG_EXTERN CGRect CGRectIntegral(CGRect r);

// CGAffineTransform comes from Foundation too.
CG_EXTERN const CGAffineTransform CGAffineTransformIdentity;
CG_EXTERN CGAffineTransform CGAffineTransformMake(CGFloat a, CGFloat b, CGFloat c, CGFloat d, CGFloat tx, CGFloat ty);
CG_EXTERN CGAffineTransform CGAffineTransformMakeTranslation(CGFloat tx, CGFloat ty);
CG_EXTERN CGAffineTransform CGAffineTransformMakeScale(CGFloat sx, CGFloat sy);
CG_EXTERN CGAffineTransform CGAffineTransformMakeRotation(CGFloat angle);
CG_EXTERN CGAffineTransform CGAffineTransformTranslate(CGAffineTransform t, CGFloat tx, CGFloat ty);
CG_EXTERN CGAffineTransform CGAffineTransformScale(CGAffineTransform t, CGFloat sx, CGFloat sy);
CG_EXTERN CGAffineTransform CGAffineTransformRotate(CGAffineTransform t, CGFloat angle);
/// The result applies t1 first, then t2.
CG_EXTERN CGAffineTransform CGAffineTransformConcat(CGAffineTransform t1, CGAffineTransform t2);
/// Returns t unchanged when it has no inverse.
CG_EXTERN CGAffineTransform CGAffineTransformInvert(CGAffineTransform t);
CG_EXTERN bool CGAffineTransformIsIdentity(CGAffineTransform t);
CG_EXTERN bool CGAffineTransformEqualToTransform(CGAffineTransform a, CGAffineTransform b);
CG_EXTERN CGPoint CGPointApplyAffineTransform(CGPoint p, CGAffineTransform t);
CG_EXTERN CGSize CGSizeApplyAffineTransform(CGSize s, CGAffineTransform t);
CG_EXTERN CGRect CGRectApplyAffineTransform(CGRect r, CGAffineTransform t);

/// sRGB colour. Reference counted; an Objective-C object underneath.
typedef struct CGColor *CGColorRef;
CG_EXTERN CGColorRef CGColorCreateSRGB(CGFloat r, CGFloat g, CGFloat b, CGFloat a);
CG_EXTERN CGColorRef _Nullable CGColorRetain(CGColorRef _Nullable c);
CG_EXTERN void CGColorRelease(CGColorRef _Nullable c);
CG_EXTERN size_t CGColorGetNumberOfComponents(CGColorRef _Nullable c);
CG_EXTERN const CGFloat *_Nullable CGColorGetComponents(CGColorRef _Nullable c);
CG_EXTERN CGFloat CGColorGetAlpha(CGColorRef _Nullable c);
CG_EXTERN bool CGColorEqualToColor(CGColorRef _Nullable a, CGColorRef _Nullable b);

// Paths and contexts are the renderer's own objects.
typedef const struct SrPath *CGPathRef;
typedef struct SrPath *CGMutablePathRef;
typedef struct SrContext *CGContextRef;
typedef NS_ENUM(int32_t, CGLineCap) { kCGLineCapButt, kCGLineCapRound, kCGLineCapSquare };
typedef NS_ENUM(int32_t, CGLineJoin) { kCGLineJoinMiter, kCGLineJoinRound, kCGLineJoinBevel };
CG_EXTERN CGPathRef _Nullable CGPathRetain(CGPathRef _Nullable p);
CG_EXTERN void CGPathRelease(CGPathRef _Nullable p);
CG_EXTERN void CGContextSaveGState(CGContextRef c);
CG_EXTERN void CGContextRestoreGState(CGContextRef c);
CG_EXTERN void CGContextTranslateCTM(CGContextRef c, CGFloat tx, CGFloat ty);
CG_EXTERN void CGContextScaleCTM(CGContextRef c, CGFloat sx, CGFloat sy);
CG_EXTERN void CGContextRotateCTM(CGContextRef c, CGFloat angle);
CG_EXTERN void CGContextConcatCTM(CGContextRef c, CGAffineTransform t);
CG_EXTERN void CGContextClipToRect(CGContextRef c, CGRect r);
CG_EXTERN void CGContextSetFillColorWithColor(CGContextRef c, CGColorRef _Nullable color);
CG_EXTERN void CGContextSetStrokeColorWithColor(CGContextRef c, CGColorRef _Nullable color);
CG_EXTERN void CGContextSetLineWidth(CGContextRef c, CGFloat w);
CG_EXTERN void CGContextSetLineCap(CGContextRef c, CGLineCap cap);
CG_EXTERN void CGContextSetLineJoin(CGContextRef c, CGLineJoin join);
CG_EXTERN void CGContextSetAlpha(CGContextRef c, CGFloat a);
CG_EXTERN void CGContextFillRect(CGContextRef c, CGRect r);
CG_EXTERN void CGContextStrokeRect(CGContextRef c, CGRect r);
CG_EXTERN void CGContextClearRect(CGContextRef c, CGRect r);
CG_EXTERN void CGContextFillEllipseInRect(CGContextRef c, CGRect r);
CG_EXTERN void CGContextStrokeEllipseInRect(CGContextRef c, CGRect r);

NS_ASSUME_NONNULL_END
