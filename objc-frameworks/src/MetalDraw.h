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
  uint32_t reference;
  double viewport[6];     // x, y, width, height, near, far
  uint32_t scissor[4];
  uint8_t cull, winding, primitive;
  float blend[4];
  // Attributes of [[stage_in]] in the vertex function
  struct { uint8_t used, buffer, floats; uint32_t offset, stride, step, rate; } attributes[TMBuffers];
} TMDraw;
/// `indices` holds `count` vertex numbers, or is NULL for start, start + 1 and so on.
void tm_draw(const TMDraw *d, const uint32_t *indices, uint32_t start, uint32_t count, uint32_t instances);
void tm_dispatch(const TMFunction *f, TMArguments *a, const uint32_t groups[3], const uint32_t size[3], const uint32_t threads[3]);
/// Halves a level into the next.
void tm_mipmap(const TMTexture *t, uint32_t level);
/// The average of the samples of a multisampled texture.
void tm_resolve(const TMTexture *planes, uint32_t samples, const TMTexture *out, uint32_t level);
void tm_clear(const TMTexture *t, uint32_t level, const double color[4]);
#ifdef __cplusplus
}
#endif
