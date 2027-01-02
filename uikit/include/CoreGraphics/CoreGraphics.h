// Clean-room subset of CoreGraphics, written from public documentation.
// CGFloat, CGPoint, CGSize and CGRect come from Foundation.
#pragma once
#import <CoreGraphics/SIMAppleMacros.h>
#ifdef __OBJC__
#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
#else  // Plain C has no Foundation, and gets everything here but the functions with strings and data in CGBitmap.h.
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
typedef double CGFloat;
#define CGFLOAT_IS_DOUBLE 1
#define CGFLOAT_MIN __DBL_MIN__
#define CGFLOAT_MAX __DBL_MAX__
typedef struct CGPoint { CGFloat x, y; } CGPoint;
typedef struct CGSize { CGFloat width, height; } CGSize;
typedef struct CGVector { CGFloat dx, dy; } CGVector;
typedef struct CGRect { CGPoint origin; CGSize size; } CGRect;
typedef struct CGAffineTransform { CGFloat a, b, c, d, tx, ty; } CGAffineTransform;
#ifndef NS_ENUM
#define NS_ENUM(type, name) type name; enum
#endif
#ifndef NS_ASSUME_NONNULL_BEGIN
#define NS_ASSUME_NONNULL_BEGIN _Pragma("clang assume_nonnull begin")
#define NS_ASSUME_NONNULL_END _Pragma("clang assume_nonnull end")
#endif
#endif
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
typedef double CFTimeInterval;
// These types are Objective-C objects underneath, so they can go in arrays.
#define SIM_BRIDGED __attribute__((objc_bridge(id)))

#ifdef __cplusplus
#define CG_EXTERN extern "C"
#else
#define CG_EXTERN extern
#endif
#define CG_INLINE static inline

NS_ASSUME_NONNULL_BEGIN
#pragma clang arc_cf_code_audited begin  // Swift gets the objects themselves, not Unmanaged ones

CG_EXTERN const CGPoint CGPointZero;
CG_EXTERN const CGSize CGSizeZero;
CG_EXTERN const CGRect CGRectZero;
CG_EXTERN const CGRect CGRectNull;
CG_EXTERN const CGRect CGRectInfinite;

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
CG_EXTERN bool CGRectIsInfinite(CGRect r);
CG_EXTERN bool CGRectIsEmpty(CGRect r);
CG_EXTERN bool CGRectEqualToRect(CGRect a, CGRect b);
CG_EXTERN bool CGRectContainsPoint(CGRect r, CGPoint p);
CG_EXTERN bool CGRectContainsRect(CGRect a, CGRect b);
CG_EXTERN bool CGRectIntersectsRect(CGRect a, CGRect b);
CG_EXTERN CGRect CGRectIntersection(CGRect a, CGRect b);
CG_EXTERN CGRect CGRectUnion(CGRect a, CGRect b);
CG_EXTERN CGRect CGRectInset(CGRect r, CGFloat dx, CGFloat dy);
#ifndef __swift__  // divided(atDistance:from:) there
typedef uint32_t CGRectEdge;  // its names come with Core Foundation
CG_EXTERN void CGRectDivide(CGRect r, CGRect *_Nullable slice, CGRect *_Nullable remainder, CGFloat amount, CGRectEdge edge);
#endif
CG_EXTERN CGRect CGRectOffset(CGRect r, CGFloat dx, CGFloat dy);
CG_EXTERN CGRect CGRectIntegral(CGRect r);

// CGAffineTransform comes from Foundation too.
CG_EXTERN const CGAffineTransform CGAffineTransformIdentity;
static inline CGVector CGVectorMake(CGFloat dx, CGFloat dy) { CGVector v = {dx, dy}; return v; }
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
typedef struct SIM_BRIDGED CGColor *CGColorRef;
CG_EXTERN CGColorRef CGColorCreateSRGB(CGFloat r, CGFloat g, CGFloat b, CGFloat a);
CG_EXTERN CGColorRef _Nullable CGColorRetain(CGColorRef _Nullable c);
CG_EXTERN void CGColorRelease(CGColorRef _Nullable c);
CG_EXTERN size_t CGColorGetNumberOfComponents(CGColorRef _Nullable c);
CG_EXTERN const CGFloat *_Nullable CGColorGetComponents(CGColorRef _Nullable c);
CG_EXTERN CGFloat CGColorGetAlpha(CGColorRef _Nullable c);
CG_EXTERN bool CGColorEqualToColor(CGColorRef _Nullable a, CGColorRef _Nullable b);

typedef const struct SIM_BRIDGED CGPath *CGPathRef;
typedef struct SIM_BRIDGED CGPath *CGMutablePathRef;
typedef struct SIM_BRIDGED CGContext *CGContextRef;
typedef struct SIM_BRIDGED CGImage *CGImageRef;
typedef uint32_t CGImageByteOrderInfo __attribute__((swift_private));  // Swift has an enum of this name
typedef struct SIM_BRIDGED CGGradient *CGGradientRef;
typedef NS_ENUM(int32_t, CGLineCap) { kCGLineCapButt, kCGLineCapRound, kCGLineCapSquare };
typedef NS_ENUM(int32_t, CGLineJoin) { kCGLineJoinMiter, kCGLineJoinRound, kCGLineJoinBevel };
typedef NS_ENUM(int32_t, CGPathDrawingMode) { kCGPathFill, kCGPathEOFill, kCGPathStroke, kCGPathFillStroke, kCGPathEOFillStroke };
typedef NS_ENUM(int32_t, CGBlendMode) {
  kCGBlendModeNormal, kCGBlendModeMultiply, kCGBlendModeScreen, kCGBlendModeOverlay, kCGBlendModeDarken, kCGBlendModeLighten,
  kCGBlendModeColorDodge, kCGBlendModeColorBurn, kCGBlendModeSoftLight, kCGBlendModeHardLight, kCGBlendModeDifference,
  kCGBlendModeExclusion, kCGBlendModeHue, kCGBlendModeSaturation, kCGBlendModeColor, kCGBlendModeLuminosity, kCGBlendModeClear,
  kCGBlendModeCopy, kCGBlendModeSourceIn, kCGBlendModeSourceOut, kCGBlendModeSourceAtop, kCGBlendModeDestinationOver,
  kCGBlendModeDestinationIn, kCGBlendModeDestinationOut, kCGBlendModeDestinationAtop, kCGBlendModeXOR, kCGBlendModePlusDarker,
  kCGBlendModePlusLighter,
};

CG_EXTERN CGMutablePathRef CGPathCreateMutable(void);
CG_EXTERN CGPathRef CGPathCreateCopy(CGPathRef p);
CG_EXTERN CGMutablePathRef CGPathCreateMutableCopy(CGPathRef p);
CG_EXTERN CGPathRef CGPathCreateWithRect(CGRect r, const CGAffineTransform *_Nullable m);
CG_EXTERN CGPathRef CGPathCreateWithEllipseInRect(CGRect r, const CGAffineTransform *_Nullable m);
CG_EXTERN CGPathRef CGPathCreateWithRoundedRect(CGRect r, CGFloat cw, CGFloat ch, const CGAffineTransform *_Nullable m);
CG_EXTERN CGPathRef _Nullable CGPathRetain(CGPathRef _Nullable p);
CG_EXTERN void CGPathRelease(CGPathRef _Nullable p);
CG_EXTERN void CGPathMoveToPoint(CGMutablePathRef p, const CGAffineTransform *_Nullable m, CGFloat x, CGFloat y);
CG_EXTERN void CGPathAddLineToPoint(CGMutablePathRef p, const CGAffineTransform *_Nullable m, CGFloat x, CGFloat y);
CG_EXTERN void CGPathAddLines(CGMutablePathRef p, const CGAffineTransform *_Nullable m, const CGPoint *_Nullable points, size_t count);
CG_EXTERN void CGPathAddQuadCurveToPoint(CGMutablePathRef p, const CGAffineTransform *_Nullable m, CGFloat cx, CGFloat cy, CGFloat x, CGFloat y);
CG_EXTERN void CGPathAddCurveToPoint(CGMutablePathRef p, const CGAffineTransform *_Nullable m, CGFloat c1x, CGFloat c1y, CGFloat c2x, CGFloat c2y, CGFloat x, CGFloat y);
CG_EXTERN void CGPathAddRect(CGMutablePathRef p, const CGAffineTransform *_Nullable m, CGRect r);
CG_EXTERN void CGPathAddEllipseInRect(CGMutablePathRef p, const CGAffineTransform *_Nullable m, CGRect r);
CG_EXTERN void CGPathAddRoundedRect(CGMutablePathRef p, const CGAffineTransform *_Nullable m, CGRect r, CGFloat cw, CGFloat ch);
/// In UIKit's flipped coordinates `clockwise` true runs counterclockwise on screen, as on iOS.
CG_EXTERN void CGPathAddArc(CGMutablePathRef p, const CGAffineTransform *_Nullable m, CGFloat x, CGFloat y, CGFloat radius, CGFloat start, CGFloat end, bool clockwise);
CG_EXTERN void CGPathAddArcToPoint(CGMutablePathRef p, const CGAffineTransform *_Nullable m, CGFloat x1, CGFloat y1, CGFloat x2, CGFloat y2, CGFloat radius);
CG_EXTERN void CGPathAddPath(CGMutablePathRef p, const CGAffineTransform *_Nullable m, CGPathRef other);
CG_EXTERN void CGPathCloseSubpath(CGMutablePathRef p);
CG_EXTERN bool CGPathIsEmpty(CGPathRef p);
/// Whether the path is one rectangle with upright sides.
CG_EXTERN bool CGPathIsRect(CGPathRef p, CGRect *_Nullable rect);
CG_EXTERN bool CGPathEqualToPath(CGPathRef _Nullable a, CGPathRef _Nullable b);
CG_EXTERN CGPoint CGPathGetCurrentPoint(CGPathRef p);
CG_EXTERN CGRect CGPathGetBoundingBox(CGPathRef p);
CG_EXTERN CGRect CGPathGetPathBoundingBox(CGPathRef p);
CG_EXTERN bool CGPathContainsPoint(CGPathRef p, const CGAffineTransform *_Nullable m, CGPoint point, bool eoFill);

CG_EXTERN CGImageRef _Nullable CGImageRetain(CGImageRef _Nullable i);
CG_EXTERN void CGImageRelease(CGImageRef _Nullable i);
CG_EXTERN size_t CGImageGetWidth(CGImageRef _Nullable i);
CG_EXTERN size_t CGImageGetHeight(CGImageRef _Nullable i);

CG_EXTERN void CGContextSaveGState(CGContextRef c);
CG_EXTERN void CGContextRestoreGState(CGContextRef c);
CG_EXTERN void CGContextTranslateCTM(CGContextRef c, CGFloat tx, CGFloat ty);
CG_EXTERN void CGContextScaleCTM(CGContextRef c, CGFloat sx, CGFloat sy);
CG_EXTERN void CGContextRotateCTM(CGContextRef c, CGFloat angle);
CG_EXTERN void CGContextConcatCTM(CGContextRef c, CGAffineTransform t);
typedef unsigned short CGGlyph;
typedef NS_ENUM(int32_t, CGTextDrawingMode) { kCGTextFill, kCGTextStroke, kCGTextFillStroke, kCGTextInvisible, kCGTextFillClip, kCGTextStrokeClip, kCGTextFillStrokeClip, kCGTextClip };
/// Core Text follows it. The clipping modes draw without clipping.
CG_EXTERN void CGContextSetTextDrawingMode(CGContextRef c, CGTextDrawingMode mode);
/// Text space has y going up, so in a UIKit context text is upside down until the text matrix or the context is flipped.
CG_EXTERN CGAffineTransform CGContextGetTextMatrix(CGContextRef c);
CG_EXTERN void CGContextSetTextMatrix(CGContextRef c, CGAffineTransform t);
CG_EXTERN CGPoint CGContextGetTextPosition(CGContextRef c);
CG_EXTERN void CGContextSetTextPosition(CGContextRef c, CGFloat x, CGFloat y);
CG_EXTERN CGAffineTransform CGContextGetCTM(CGContextRef c);
/// Device space is the one of pixels.
CG_EXTERN CGAffineTransform CGContextGetUserSpaceToDeviceSpaceTransform(CGContextRef c);
CG_EXTERN CGPoint CGContextConvertPointToDeviceSpace(CGContextRef c, CGPoint p);
CG_EXTERN CGPoint CGContextConvertPointToUserSpace(CGContextRef c, CGPoint p);
CG_EXTERN CGSize CGContextConvertSizeToDeviceSpace(CGContextRef c, CGSize s);
CG_EXTERN CGSize CGContextConvertSizeToUserSpace(CGContextRef c, CGSize s);
CG_EXTERN CGRect CGContextConvertRectToDeviceSpace(CGContextRef c, CGRect r);
CG_EXTERN CGRect CGContextConvertRectToUserSpace(CGContextRef c, CGRect r);
CG_EXTERN void CGContextSetFillColorWithColor(CGContextRef c, CGColorRef _Nullable color);
CG_EXTERN void CGContextSetStrokeColorWithColor(CGContextRef c, CGColorRef _Nullable color);
CG_EXTERN void CGContextSetRGBFillColor(CGContextRef c, CGFloat r, CGFloat g, CGFloat b, CGFloat a);
CG_EXTERN void CGContextSetRGBStrokeColor(CGContextRef c, CGFloat r, CGFloat g, CGFloat b, CGFloat a);
CG_EXTERN void CGContextSetGrayFillColor(CGContextRef c, CGFloat gray, CGFloat a);
CG_EXTERN void CGContextSetGrayStrokeColor(CGContextRef c, CGFloat gray, CGFloat a);
CG_EXTERN void CGContextSetLineWidth(CGContextRef c, CGFloat w);
CG_EXTERN void CGContextSetLineCap(CGContextRef c, CGLineCap cap);
CG_EXTERN void CGContextSetLineJoin(CGContextRef c, CGLineJoin join);
CG_EXTERN void CGContextSetMiterLimit(CGContextRef c, CGFloat limit);
CG_EXTERN void CGContextSetLineDash(CGContextRef c, CGFloat phase, const CGFloat *_Nullable lengths, size_t count);
CG_EXTERN void CGContextSetAlpha(CGContextRef c, CGFloat a);
CG_EXTERN void CGContextSetBlendMode(CGContextRef c, CGBlendMode mode);
CG_EXTERN void CGContextSetShadowWithColor(CGContextRef c, CGSize offset, CGFloat blur, CGColorRef _Nullable color);
CG_EXTERN void CGContextBeginPath(CGContextRef c);
CG_EXTERN void CGContextMoveToPoint(CGContextRef c, CGFloat x, CGFloat y);
CG_EXTERN void CGContextAddLineToPoint(CGContextRef c, CGFloat x, CGFloat y);
CG_EXTERN void CGContextAddLines(CGContextRef c, const CGPoint *_Nullable points, size_t count);
CG_EXTERN void CGContextAddCurveToPoint(CGContextRef c, CGFloat c1x, CGFloat c1y, CGFloat c2x, CGFloat c2y, CGFloat x, CGFloat y);
CG_EXTERN void CGContextAddQuadCurveToPoint(CGContextRef c, CGFloat cx, CGFloat cy, CGFloat x, CGFloat y);
CG_EXTERN void CGContextAddArcToPoint(CGContextRef c, CGFloat x1, CGFloat y1, CGFloat x2, CGFloat y2, CGFloat radius);
CG_EXTERN void CGContextAddArc(CGContextRef c, CGFloat x, CGFloat y, CGFloat radius, CGFloat start, CGFloat end, int clockwise);
CG_EXTERN void CGContextAddRect(CGContextRef c, CGRect r);
CG_EXTERN void CGContextAddEllipseInRect(CGContextRef c, CGRect r);
CG_EXTERN void CGContextAddPath(CGContextRef c, CGPathRef _Nullable p);
CG_EXTERN void CGContextClosePath(CGContextRef c);
CG_EXTERN void CGContextDrawPath(CGContextRef c, CGPathDrawingMode mode);
CG_EXTERN void CGContextFillPath(CGContextRef c);
CG_EXTERN void CGContextEOFillPath(CGContextRef c);
CG_EXTERN void CGContextStrokePath(CGContextRef c);
CG_EXTERN void CGContextClip(CGContextRef c);
CG_EXTERN void CGContextEOClip(CGContextRef c);
CG_EXTERN void CGContextClipToRect(CGContextRef c, CGRect r);
CG_EXTERN void CGContextClipToMask(CGContextRef c, CGRect r, CGImageRef _Nullable mask);
/// Masks from CGContextClipToMask stay in force until the graphics state is restored.
CG_EXTERN void CGContextResetClip(CGContextRef c);
CG_EXTERN void CGContextReplacePathWithStrokedPath(CGContextRef c);
CG_EXTERN bool CGContextIsPathEmpty(CGContextRef c);
CG_EXTERN CGPoint CGContextGetPathCurrentPoint(CGContextRef c);
CG_EXTERN CGRect CGContextGetPathBoundingBox(CGContextRef c);
CG_EXTERN bool CGContextPathContainsPoint(CGContextRef c, CGPoint p, CGPathDrawingMode mode);
CG_EXTERN CGPathRef _Nullable CGContextCopyPath(CGContextRef c);
CG_EXTERN void CGContextFillRect(CGContextRef c, CGRect r);
CG_EXTERN void CGContextFillRects(CGContextRef c, const CGRect *_Nullable rects, size_t count);
CG_EXTERN void CGContextStrokeRect(CGContextRef c, CGRect r);
CG_EXTERN void CGContextStrokeRectWithWidth(CGContextRef c, CGRect r, CGFloat width);
CG_EXTERN void CGContextClearRect(CGContextRef c, CGRect r);
CG_EXTERN void CGContextFillEllipseInRect(CGContextRef c, CGRect r);
CG_EXTERN void CGContextStrokeEllipseInRect(CGContextRef c, CGRect r);
/// Draws as Core Graphics does: upside down in a UIKit context. UIImage's drawInRect: is upright.
CG_EXTERN void CGContextDrawImage(CGContextRef c, CGRect r, CGImageRef _Nullable image);
/// Repeats the image over the whole clip area, with one copy at `r`.
CG_EXTERN void CGContextDrawTiledImage(CGContextRef c, CGRect r, CGImageRef _Nullable image);

#pragma clang arc_cf_code_audited end
NS_ASSUME_NONNULL_END
#ifdef __OBJC__
#import <CoreGraphics/CGBitmap.h>
#endif
