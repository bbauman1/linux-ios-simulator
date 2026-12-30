// What the Metal module calls in the engine of objc-frameworks/. The long C arrays in its structs are clumsy in Swift, so these fill them.
#pragma once
#include "../../../objc-frameworks/src/MetalDraw.h"
#include "../../../objc-frameworks/src/MetalBlocks.h"
#include <stdlib.h>
#include <stddef.h>
#include <string.h>
#include <math.h>

#ifdef __cplusplus
extern "C" {
#endif
void cm_rows(float *y, const float *x, ptrdiff_t step, const float *a, ptrdiff_t aStep, ptrdiff_t rows, ptrdiff_t n);  // numbers.cpp
float cm_dot(const float *a, const float *b, ptrdiff_t n);
void cm_pairs(float *o, const float *a, const float *b, int what, int one, ptrdiff_t n);
#ifdef __cplusplus
}
#endif
static inline void cm_level(TMTexture *t, uint32_t level, uint8_t *bytes, uint32_t width, uint32_t height, size_t stride) {
  t->bytes[level] = bytes, t->width[level] = width, t->height[level] = height, t->stride[level] = stride;
}
static inline uint8_t *cm_bytes(const TMTexture *t, uint32_t level) { return t->bytes[level]; }
static inline size_t cm_stride(const TMTexture *t, uint32_t level) { return t->stride[level]; }
static inline uint32_t cm_width(const TMTexture *t, uint32_t level) { return t->width[level]; }
static inline uint32_t cm_height(const TMTexture *t, uint32_t level) { return t->height[level]; }
// One level of one slice or depth plane, as level 0. What follows it are the other slices or planes.
static inline TMTexture cm_picture(const TMTexture *t, uint32_t level, uint32_t slice) {
  TMTexture o = {0};
  size_t step = t->volume ? t->stride[level] * t->height[level] : t->slice;
  o.levels = 1, o.format = t->format, o.slices = 1, o.samples = 1, o.depth = 1, o.slice = step;
  o.bytes[0] = t->bytes[level] + slice * step, o.width[0] = t->width[level], o.height[0] = t->height[level], o.stride[0] = t->stride[level];
  return o;
}
static inline void cm_halve(const TMTexture *t, uint32_t slice, uint32_t level) {
  TMTexture o = *t;
  for (uint32_t l = 0; l < t->levels; l++) o.bytes[l] = t->bytes[l] + slice * t->slice;
  tm_mipmap(&o, level);
}
static inline void cm_average(const TMTexture *from, uint32_t level, uint32_t slice, uint32_t samples, const TMTexture *to, uint32_t toLevel, uint32_t toSlice) {
  TMTexture planes[TMSamples], out = cm_picture(to, toLevel, toSlice);
  for (uint32_t s = 0; s < samples && s < TMSamples; s++) planes[s] = cm_picture(from, level, slice * samples + s);
  tm_resolve(planes, samples, &out, 0);
}

// Arguments
static inline void cm_buffer(TMArguments *a, uint32_t i, void *p) { a->buffers[i] = p; }
static inline void cm_texture(TMArguments *a, uint32_t i, const TMTexture *t) { a->textures[i] = t; }
static inline void cm_sampler(TMArguments *a, uint32_t i, const TMSampler *s) { a->samplers[i] = s; }
static inline void cm_threadgroup(TMArguments *a, uint32_t i, size_t n) { a->threadgroup[i] = n; }
static inline void cm_constants(TMArguments *a, const void *const *c) { if (c) memcpy(a->constants, c, sizeof a->constants); else memset(a->constants, 0, sizeof a->constants); }
static inline TMSampler cm_make_sampler(uint32_t s, uint32_t t, uint32_t r, uint32_t mag, uint32_t min, uint32_t mip, uint32_t pixels, uint32_t border, uint32_t compare, float low, float high) {
  TMSampler o = {0};
  o.s = s, o.t = t, o.r = r, o.mag = mag, o.min = min, o.mip = mip, o.pixels = pixels, o.border = border, o.compare = compare;
  o.lodMin = (uint64_t)((low < 0 ? 0 : low > 31 ? 31 : low) * 128), o.lodMax = high < 31 ? (uint64_t)((high < 0 ? 0 : high) * 128) + 1 : 0;
  return o;
}

// Drawing
static inline void cm_target(TMDraw *d, uint32_t k, const TMTexture *t, uint32_t level, uint32_t slice) {
  for (uint32_t s = 0; s < d->samples; s++) d->targets[k].planes[s] = cm_picture(t, level, slice * d->samples + s);
}
static inline void cm_depth(TMDraw *d, const TMTexture *t, uint32_t level, uint32_t slice, uint8_t pixel) {
  for (uint32_t s = 0; s < d->samples; s++) { TMTexture p = cm_picture(t, level, slice * d->samples + s); d->depth[s] = p.bytes[0], d->depthStride = p.stride[0], d->depthSlice = p.slice; }
  d->depthPixel = pixel;
}
static inline void cm_stencil(TMDraw *d, const TMTexture *t, uint32_t level, uint32_t slice, uint8_t pixel) {
  for (uint32_t s = 0; s < d->samples; s++) { TMTexture p = cm_picture(t, level, slice * d->samples + s); d->stencil[s] = p.bytes[0], d->stencilStride = p.stride[0], d->stencilSlice = p.slice; }
  d->stencilPixel = pixel, d->stencilAt = pixel == 8 ? 4 : 0;
}
static inline void cm_clear(TMDraw *d, uint32_t k, const double color[4]) {
  for (uint32_t s = 0; s < d->samples; s++) for (uint32_t l = 0; l < d->layers || !l; l++) {
    TMTexture t = d->targets[k].planes[s];
    t.bytes[0] += l * t.slice;
    tm_clear(&t, 0, color);
  }
}
static inline void cm_clear_depth(TMDraw *d, double depth) {
  for (uint32_t s = 0; s < d->samples; s++) for (uint32_t l = 0; l < d->layers || !l; l++) for (uint32_t y = 0; y < d->height; y++) {
    uint8_t *p = d->depth[s] + l * d->depthSlice + y * d->depthStride;
    if (d->depthPixel == 2) { uint16_t v = (uint16_t)(depth * 65535 + .5); for (uint32_t x = 0; x < d->width; x++) ((uint16_t *)p)[x] = v; }
    else { float v = (float)depth; for (uint32_t x = 0; x < d->width; x++, p += d->depthPixel) *(float *)p = v; }
  }
}
static inline void cm_clear_stencil(TMDraw *d, uint8_t v) {
  for (uint32_t s = 0; s < d->samples; s++) for (uint32_t l = 0; l < d->layers || !l; l++) for (uint32_t y = 0; y < d->height; y++) {
    uint8_t *p = d->stencil[s] + l * d->stencilSlice + y * d->stencilStride + d->stencilAt;
    for (uint32_t x = 0; x < d->width; x++, p += d->stencilPixel) *p = v;
  }
}
static inline void cm_blend(TMDraw *d, uint32_t k, uint8_t blends, uint8_t writes, uint8_t rs, uint8_t rd, uint8_t ro, uint8_t as, uint8_t ad, uint8_t ao) {
  TMTarget *t = &d->targets[k];
  t->blends = blends, t->writes = writes, t->rgbSource = rs, t->rgbDestination = rd, t->rgbOperation = ro, t->alphaSource = as, t->alphaDestination = ad, t->alphaOperation = ao;
}
static inline void cm_attribute(TMDraw *d, uint32_t i, uint8_t format, uint8_t buffer, uint32_t offset, uint32_t stride, uint32_t step, uint32_t rate) {
  d->attributes[i].used = 1, d->attributes[i].format = format, d->attributes[i].buffer = buffer, d->attributes[i].offset = offset;
  d->attributes[i].stride = stride, d->attributes[i].step = step, d->attributes[i].rate = rate;
}
static inline void cm_attribute_stride(TMDraw *d, uint32_t buffer, uint32_t stride) { for (int i = 0; i < TMBuffers; i++) if (d->attributes[i].used && d->attributes[i].buffer == buffer) d->attributes[i].stride = stride; }
// What a pipeline sets, from one that holds only that
static inline void cm_pipeline(TMDraw *d, const TMDraw *p) {
  d->vertex = p->vertex, d->fragment = p->fragment;
  memcpy(d->attributes, p->attributes, sizeof d->attributes);
  for (int i = 0; i < TMTargets; i++) memcpy(&d->targets[i].blends, &p->targets[i].blends, 8);
}
static inline void cm_view(TMDraw *d, const double view[6], const uint32_t scissor[4], const float blend[4]) {
  memcpy(d->viewport, view, sizeof d->viewport), memcpy(d->scissor, scissor, sizeof d->scissor), memcpy(d->blend, blend, sizeof d->blend);
}
// Indices as 32-bit numbers. 0xffff starts a new strip.
static inline uint32_t *cm_indices(const void *from, size_t count, int small, int32_t base) {
  uint32_t *o = (uint32_t *)malloc(count * 4 + 4);
  if (o) for (size_t i = 0; i < count; i++) {
    uint32_t v = small ? ((const uint16_t *)from)[i] : ((const uint32_t *)from)[i];
    o[i] = v == (small ? 0xffffu : 0xffffffffu) ? 0xffffffffu : v + (uint32_t)base;
  }
  return o;
}
static inline void cm_dispatch(const TMFunction *f, TMArguments *a, uint32_t gx, uint32_t gy, uint32_t gz, uint32_t sx, uint32_t sy, uint32_t sz, uint32_t tx, uint32_t ty, uint32_t tz) {
  const uint32_t g[3] = {gx, gy, gz}, s[3] = {sx, sy, sz}, t[3] = {tx, ty, tz};
  tm_dispatch(f, a, g, s, t);
}

// A row of a drawable for the screen: 8 bits, red first
static inline int cm_shows(uint32_t format) { return format == 70 || format == 71 || format == 80 || format == 81 || format == 90 || format == 94 || format == 115 || (format >= 552 && format <= 555); }
static inline uint8_t cm_byte(float v) { return v <= 0 ? 0 : v >= 1 ? 255 : (uint8_t)(v * 255 + 0.5f); }  // not a number is 0
static inline float cm_encoded(float v) { return v <= 0.0031308f ? v * 12.92f : 1.055f * powf(v, 1 / 2.4f) - 0.055f; }
static inline void cm_show(uint32_t format, const uint8_t *from, uint8_t *to, size_t n, int opaque, int linear) {
  uint32_t *out = (uint32_t *)to, full = opaque ? 0xff000000u : 0;
  const uint32_t *in = (const uint32_t *)from;
  if (format == 70 || format == 71) for (size_t i = 0; i < n; i++) out[i] = in[i] | full;
  else if (format == 80 || format == 81) for (size_t i = 0; i < n; i++) out[i] = (in[i] & 0xff00ff00u) | (in[i] >> 16 & 0xff) | (in[i] & 0xff) << 16 | full;
  else if (format == 90 || format == 94) {
    unsigned r = format == 90 ? 0 : 20, b = 20 - r;
    for (size_t i = 0; i < n; i++) out[i] = ((in[i] >> r & 1023) * 255 + 511) / 1023 | ((in[i] >> 10 & 1023) * 255 + 511) / 1023 << 8 | ((in[i] >> b & 1023) * 255 + 511) / 1023 << 16 | (in[i] >> 30) * 85u << 24 | full;
  } else if (format == 115) {
    const __fp16 *h = (const __fp16 *)from;
    for (size_t i = 0; i < n; i++, to += 4, h += 4) {
      for (int k = 0; k < 3; k++) to[k] = cm_byte(linear ? cm_encoded(h[k]) : h[k]);
      to[3] = opaque ? 255 : cm_byte(h[3]);
    }
  } else for (size_t i = 0; i < n; i++, to += 4) {  // extended range: 384 is black, 894 is white
    uint64_t v = format == 554 || format == 555 ? in[i] : ((const uint64_t *)from)[i];
    unsigned s = format == 554 || format == 555 ? 10 : 16, d = s == 16 ? 6 : 0;
    for (int k = 0; k < 3; k++) to[2 - k] = cm_byte(((float)(v >> (s * k + d) & 1023) - 384) / 510);
    to[3] = 255;
  }
}
