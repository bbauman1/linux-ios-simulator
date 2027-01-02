#import <Foundation/Foundation.h>
#import <simd/simd.h>
// Swift has structures of its own with these names.
typedef struct { vector_float2 quadMin, quadMax; } _GKQuad;
typedef struct { vector_float3 boxMin, boxMax; } _GKBox;
typedef struct { vector_float3 points[3]; } _GKTriangle;
#ifndef __swift__
typedef _GKQuad GKQuad;
typedef _GKBox GKBox;
typedef _GKTriangle GKTriangle;
#endif
