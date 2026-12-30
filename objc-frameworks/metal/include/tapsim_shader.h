// What a compiled shader library and Metal.m share. A library is a shared object that exports tapsim_metal_functions.
#pragma once
#include <stddef.h>
#include <stdint.h>

enum { TMBuffers = 31, TMTextures = 128, TMSamplers = 16, TMConstants = 64, TMLevels = 15, TMVersion = 2 };
typedef struct {
  uint8_t *bytes[TMLevels];
  uint32_t width[TMLevels], height[TMLevels];
  size_t stride[TMLevels];
  uint32_t levels, format;  // an MTLPixelFormat
} TMTexture;
// Address modes, filters and border colours have the values of Metal's enums.
typedef struct { uint8_t s, t, mag, min, mip, pixels, border; } TMSampler;
typedef struct {
  void *buffers[TMBuffers];
  const TMTexture *textures[TMTextures];
  const TMSampler *samplers[TMSamplers];
  const void *constants[TMConstants];     // function constants that are set, by index
  void *vertices[TMBuffers];              // for [[stage_in]] of a vertex function: attributes as four floats each
  size_t threadgroup[TMBuffers];          // bytes of threadgroup memory
  uint32_t vertexBase, instanceBase;
  void (*fibers)(void (*body)(void *context, uint32_t i), void *context, uint32_t count);  // runs `count` bodies that may call yield
  void (*yield)(void);                                                                      // until all have come here
} TMArguments;

// One row of a triangle, point or line. The weights are those of the three vertices at (x + 0.5, y + 0.5), divided by w.
typedef struct {
  const void *vertices[3];
  float weight[3], weightX[3], weightY[3], z, zX, zY, w, wX, wY;  // the X and Y ones are the change per pixel; w is 1 / w
  int32_t x, y, count;
  uint8_t front;
  float pointX, pointY, pointSize;  // the top left corner
  uint32_t primitive;
} TMSpan;

// SwiftUI's shader effects: one row of pixels. A parameter after the position takes the next value.
typedef struct {
  const void *data;  // floats, also for half4, or the bytes of Shader.Argument.data. At least 16 bytes can be read.
  int32_t count;     // for the integer parameter that follows a pointer
  const TMTexture *texture;
} TMValue;
typedef struct {
  const TMValue *values;  // the first one is skipped where the function is given a color or the layer
  const float *colors;    // `count` colors for the first parameter, or NULL
  const TMTexture *layer;
  float layerX, layerY, scale;      // where the user space's origin is in the layer's pixels, and pixels per point
  float originX, originY;           // the user space's position of pixel (0, 0)'s corner
  int32_t x, y, count;
} TMEffectSpan;

enum { TMVertex = 1, TMFragment = 2, TMKernel = 3, TMEffect = 4 };
typedef struct {
  const char *name;
  uint32_t kind;
  // Vertex: the size of its result, and where the position and point size are in it (-1: none)
  uint32_t resultSize;
  int32_t position, pointSize;
  void (*vertex)(const TMArguments *a, uint32_t vertex, uint32_t instance, void *result);
  // Fragment: writes targets * 4 floats per pixel, the depth where writesDepth, and 0 to `live` where the pixel is discarded.
  uint32_t targets, writesDepth;
  void (*fragment)(const TMArguments *a, const TMSpan *span, float *colors, float *depths, uint8_t *live);
  // Kernel: runs one threadgroup. `threads` is the size of the whole grid.
  void (*kernel)(const TMArguments *a, const uint32_t group[3], const uint32_t groupSize[3], const uint32_t groups[3], const uint32_t threads[3]);
  // Effect: writes four floats per pixel, a premultiplied color, or a position in the first two where `moves`.
  uint32_t values, takesLayer, takesColor, moves;  // `values` counts the parameters after the position that take one. takesColor: the first is a half4
  void (*effect)(const TMEffectSpan *span, float *out);
} TMFunction;
typedef const TMFunction *(*TMFunctions)(uint32_t version, uint32_t *count);  // named tapsim_metal_functions
