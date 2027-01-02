// For C and C++ that includes this header without using any of it, as code that came from a larger project often does.
// Without Objective-C, CoreGraphics itself is only there for Swift. C gets the shapes, for constants such as FSPagerView's.
#pragma once
#include <Foundation/Foundation.h>

typedef double CGFloat _SIM_FOR_C(CGFloat);
#define CGFLOAT_IS_DOUBLE 1
#define CGFLOAT_MAX __DBL_MAX__
#define CGFLOAT_MIN __DBL_MIN__
struct _SIM_FOR_C(CGPoint) CGPoint { CGFloat x, y; };
struct _SIM_FOR_C(CGSize) CGSize { CGFloat width, height; };
struct _SIM_FOR_C(CGRect) CGRect { struct CGPoint origin; struct CGSize size; };
struct _SIM_FOR_C(CGVector) CGVector { CGFloat dx, dy; };
typedef struct CGPoint CGPoint;
typedef struct CGSize CGSize;
typedef struct CGRect CGRect;
typedef struct CGVector CGVector;
