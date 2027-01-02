// Draws and computes with compiled shaders on the processor. Metal.m records what an app encodes and calls these at commit.
#pragma once
#include "../metal/include/tapsim_shader.h"
#ifdef __cplusplus
extern "C" {
#endif
enum { TMTargets = 8, TMSamples = 8 };
typedef struct {
  TMTexture planes[TMSamples];  // one a sample; only level 0 is used
  uint8_t blends, rgbSource, rgbDestination, rgbOperation, alphaSource, alphaDestination, alphaOperation, writes;  // values of Metal's enums
} TMTarget;
typedef struct { uint8_t compare, fail, depthFail, pass; uint8_t read, write; } TMStencil;
/// What a pass clears, row by row where something is drawn for the first time. So rows that stay empty cost next to nothing.
typedef struct TMRows TMRows;
typedef struct {
  const TMFunction *vertex, *fragment;
  const TMArguments *vertexArguments, *fragmentArguments;
  TMTarget targets[TMTargets];
  uint32_t samples, width, height;
  uint8_t *depth[TMSamples], *stencil[TMSamples];
  size_t depthStride, stencilStride;
  uint8_t depthPixel, stencilPixel, stencilAt;  // bytes per pixel, and where the stencil is in them
  uint8_t depthCompare, depthWrites, tests;     // tests: has a stencil state
  TMStencil front, back;
  uint32_t reference, backReference;
  double viewport[6];     // x, y, width, height, near, far
  uint32_t scissor[4];
  uint8_t cull, winding, primitive, lines, clamps;  // lines: triangles as outlines. clamps: depth is clamped, not clipped
  float bias, slopeScale, biasClamp;
  float blend[4];
  uint64_t *visible;      // counts the samples that pass
  uint32_t layers;        // of the targets; the planes are those of the first, and the others follow a slice apart
  size_t depthSlice, stencilSlice;
  TMRows *rows;           // or null: then all is cleared when the pass begins
  uint32_t instanceStart, vertexStart;  // [[base_instance]] and [[base_vertex]]
  // Attributes of [[stage_in]] in the vertex function. `format` is an MTLVertexFormat, `step` an MTLVertexStepFunction
  struct { uint8_t used, buffer, format; uint32_t offset, stride, step, rate; } attributes[TMBuffers];
} TMDraw;
/// `indices` holds `count` vertex numbers, or is NULL for start, start + 1 and so on.
void tm_draw(const TMDraw *d, const uint32_t *indices, uint32_t start, uint32_t count, uint32_t instances);
void tm_dispatch(const TMFunction *f, TMArguments *a, const uint32_t groups[3], const uint32_t size[3], const uint32_t threads[3]);
/// Halves a level into the next.
void tm_mipmap(const TMTexture *t, uint32_t level);
// Part of a row as four floats for each pixel, for work that isn't a shader. The part has to lie inside the texture.
void tm_row(const TMTexture *t, uint32_t level, uint32_t x, uint32_t y, float *rgba, uint32_t count, int write);
/// The average of the samples of a multisampled texture.
void tm_resolve(const TMTexture *planes, uint32_t samples, const TMTexture *out, uint32_t level);
void tm_resolve_target(const TMDraw *d, uint32_t target, const TMTexture *planes, const TMTexture *out);  // with the rows that nothing was drawn in
void tm_clear(const TMTexture *t, uint32_t level, const double color[4]);
void tm_clear_depth(const TMDraw *d, const double *depth, const uint8_t *stencil);  // of all samples and layers; either can be null
/// Once the attachments are set, and before they are cleared with these, or with tm_clear_depth. `tm_rows_end` comes after the last draw
/// and after resolving, with the attachments whose contents stay: a bit for each target, and whether depth and stencil do.
void tm_rows_begin(TMDraw *d);
void tm_clear_target(const TMDraw *d, uint32_t target, const double color[4]);
void tm_rows_end(TMDraw *d, uint32_t targets, int depth);
#ifdef __cplusplus
}
#endif
/// The bytes of one attribute as four floats, or four integers for formats of integers that aren't normalized.
#ifdef __cplusplus
extern "C"
#endif
void tm_attribute_value(uint32_t format, const uint8_t *from, float out[4]);
