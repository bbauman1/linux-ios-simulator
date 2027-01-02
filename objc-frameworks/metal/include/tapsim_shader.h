// What a compiled shader library and Metal.m share. A library is a shared object that exports tapsim_metal_functions.
#pragma once
#include <stddef.h>
#include <stdint.h>

enum { TMBuffers = 31, TMTextures = 128, TMSamplers = 16, TMConstants = 64, TMLevels = 15, TMVersion = 3 };
typedef struct {
  uint8_t *bytes[TMLevels];
  uint32_t width[TMLevels], height[TMLevels];
  size_t stride[TMLevels];
  uint32_t levels, format;  // an MTLPixelFormat
  // Slices are layers, faces of cubes, and samples. `bytes` is the first one, and the others follow `slice` bytes apart. A level holds its depth planes one after the other.
  uint32_t slices, samples, depth;  // depth is that of level 0. Zero means one.
  size_t slice;
  uint8_t swizzle[4], swizzled;     // values of MTLTextureSwizzle, used where `swizzled`
  uint8_t volume;                   // 3D: samples between depth planes
} TMTexture;
// Address modes, filters, border colours and comparisons have the values of Metal's enums. All zeros and s, t and so on is what
// `sampler()` gives. Eight bytes, as argument buffers hold samplers by value.
typedef struct {
  uint64_t s : 3, t : 3, r : 3, mag : 1, min : 1, mip : 2, pixels : 1, border : 2, compare : 4;
  uint64_t lodMin : 12, lodMax : 13;  // in 1/128. lodMax is one more, and 0 stands for no limit
} TMSampler;
typedef struct {
  void *buffers[TMBuffers];
  const TMTexture *textures[TMTextures];
  const TMSampler *samplers[TMSamplers];
  const void *constants[TMConstants];     // function constants that are set, see tm_constant_slot
  void *vertices[TMBuffers];              // for [[stage_in]] of a vertex function: attributes as four floats each, or four 32-bit integers
  size_t threadgroup[TMBuffers];          // bytes of threadgroup memory
  uint32_t vertexBase, instanceBase;
  const float *patch;                     // [[position_in_patch]]
  void (*fibers)(void (*body)(void *context, uint32_t i), void *context, uint32_t count);  // runs `count` bodies that may call yield
  void (*yield)(void);                                                                      // until all have come here
} TMArguments;

// Where a function needs its neighbors, it works on blocks of four by two pixels. The lower halves wait here for the next row of the same triangle.
enum { TMPairs = 1024 };
typedef struct {
  uint32_t now, have[TMPairs];      // `now` is another number for each triangle and pair of rows
  uint8_t gone[TMPairs * 4];        // discarded
  float colors[TMPairs * 16];       // of block x / 4, for all targets
} TMPair;
// One row of a triangle, point or line. The weights are those of the three vertices at (x + 0.5, y + 0.5), divided by w.
typedef struct {
  const void *vertices[3];
  float weight[3], weightX[3], weightY[3], z, zX, zY, w, wX, wY;  // the X and Y ones are the change per pixel; w is 1 / w
  int32_t x, y, count;
  uint8_t front;
  float pointX, pointY, pointSize;  // the top left corner
  uint32_t primitive;
  uint32_t sample, layer;           // for [[sample_id]] and [[render_target_array_index]]
  const float *before;              // what the targets hold, as `colors`, for functions that read them
  TMPair *pair;                     // or null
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

// What a function takes, for reflection and argument buffers. `type` and the texture's values are Metal's enums.
typedef struct TMField {
  const char *name;
  uint32_t type, offset, size, align;
  uint32_t count, stride;                   // of an array, whose element has `type`. A count of 0 is no array.
  uint32_t textureType, textureData, access, isDepth, isPointer;
  const struct TMField *fields;             // of a struct, or of the struct that a pointer points to
  uint32_t fieldCount;
  int32_t id;                               // [[id(n)]], or -1
} TMField;
enum { TMTakesBuffer = 0, TMTakesThreadgroup = 1, TMTakesTexture = 2, TMTakesSampler = 3 };
typedef struct { uint32_t kind, index; TMField what; } TMParameter;
typedef struct { const char *name; uint32_t type, index; } TMNamed;  // a function constant, or an attribute of [[stage_in]]
typedef struct {
  const TMParameter *parameters;
  const TMNamed *constants, *attributes;
  uint32_t parameterCount, constantCount, attributeCount;
  int32_t layer, viewport;                  // where [[render_target_array_index]] and [[viewport_array_index]] are in a vertex function's result, or -1
  uint8_t readsTargets, perSample, early, writesMask;
  uint32_t mostThreads;                     // [[max_total_threads_per_threadgroup(n)]], or 0
  uint32_t patch, points;                   // 1 for a triangle, 2 for a quad, and its control points
} TMReflection;
// Where the function constant at `i` of the list is in TMArguments.constants: at its index, or at `i` where the library has an index that is too large for that.
static inline uint32_t tm_constant_slot(const TMReflection *r, uint32_t i) {
  for (uint32_t k = 0; k < r->constantCount; k++) if (r->constants[k].index >= TMConstants) return i;
  return r->constants[i].index;
}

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
  const TMReflection *more;  // vertex, fragment and kernel functions have one
} TMFunction;
typedef const TMFunction *(*TMFunctions)(uint32_t version, uint32_t *count);  // named tapsim_metal_functions
