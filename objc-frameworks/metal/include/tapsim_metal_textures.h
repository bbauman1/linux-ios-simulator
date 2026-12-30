// The texture types of Metal's shading language. Included by tapsim_metal_stdlib.h, inside namespace metal.
// In memory each is a pointer to what it reads, so an argument buffer can hold it.
#pragma once

// How a coordinate is looked up: what the arguments after it say
struct tm_how {
  float lod = 0, bias_ = 0, least = 0;
  bool given = false, slopes = false;
  float3 x = 0, y = 0;
  int3 offset = 0;
  void set(level l) { lod = l.v, given = true; }
  void set(bias b) { bias_ = b.v; }
  void set(min_lod_clamp m) { least = m.v; }
  void set(gradient2d g) { x = {g.x.x, g.x.y, 0}, y = {g.y.x, g.y.y, 0}, slopes = true; }
  void set(gradient3d g) { x = g.x, y = g.y, slopes = true; }
  void set(gradientcube g) { x = g.x, y = g.y, slopes = true; }
  void set(int o) { offset = {o, 0, 0}; }
  void set(int2 o) { offset = {o.x, o.y, 0}; }
  void set(int3 o) { offset = o; }
  template <class... A> tm_how(const A &...a) { (set(a), ...); }
};
static float4 tm_look(const TMTexture *t, const TMSampler &s, float3 at, uint32_t slice, float lod, int3 offset);  // 3D where the texture is
static float tm_look_compare(const TMTexture *t, const TMSampler &s, float2 at, uint32_t slice, float lod, int3 offset, float reference);
static float4 tm_look_gather(const TMTexture *t, const TMSampler &s, float2 at, uint32_t slice, int3 offset, int component);
static float4 tm_look_gather_compare(const TMTexture *t, const TMSampler &s, float2 at, uint32_t slice, int3 offset, float reference);
static uint32_t tm_cube(float3 way, float2 &at);  // the face, and where on it
// The level of detail, which needs the pixels beside this one. They run only where it matters: see tm_now.levels.
inline float tm_detail(const TMTexture *t, const TMSampler &s, float3 at, const tm_how &h) {
  if (h.given) return metal::max(h.lod, h.least);
  float3 x = h.x, y = h.y;
  if (!h.slopes) {
    if (!tm_now.levels) return metal::max(h.bias_, h.least);
    x = tm_derivative(at, 1), y = tm_derivative(at, 2);
  }
  if (!t) return 0;
  if (!s.pixels) { float3 size = {(float)t->width[0], (float)t->height[0], t->volume ? (float)t->depth : 0.f}; x *= size, y *= size; }
  return metal::max(0.5f * __builtin_log2f(metal::max(metal::max(dot(x, x), dot(y, y)), 1e-12f)) + h.bias_, h.least);
}

template <class T> struct tm_texture {
  typedef T T4 __attribute__((ext_vector_type(4)));
  typedef int tm_is_texture;
  const TMTexture *t;
  static T4 convert(float4 c) { return __builtin_convertvector(c, T4); }
  uint width(uint l) const { return t && l < t->levels ? t->width[l] : 0; }
  uint height(uint l) const { return t && l < t->levels ? t->height[l] : 0; }
  uint depth(uint l) const { return t && l < t->levels ? metal::max(1u, t->depth >> l) : 0; }
  uint slices() const { return t ? metal::max(1u, t->slices) : 0; }
  uint get_num_mip_levels() const { return t ? t->levels : 0; }
  uint8_t *row(uint x, uint y, uint z, uint slice, uint l) const {
    if (!t || l >= t->levels || x >= t->width[l] || y >= t->height[l] || z >= depth(l) || slice >= slices()) return nullptr;
    return t->bytes[l] + slice * t->slice + ((size_t)z * t->height[l] + y) * t->stride[l];
  }
  // 32-bit integers don't fit in a float.
  static bool whole(uint32_t f) { return f == 53 || f == 54 || f == 103 || f == 104 || f == 123 || f == 124; }
  static int numbers(uint32_t f) { return f < 60 ? 1 : f < 110 ? 2 : 4; }
  T4 load(uint x, uint y, uint z, uint slice, uint l) const {
    const uint8_t *p = row(x, y, z, slice, l);
    if (!p) return convert(0);
    if constexpr ((T)0.5f == (T)0) if (whole(t->format)) {
      T4 c = {0, 0, 0, 1};
      const int n = numbers(t->format);
      for (int i = 0; i < n; i++) c[i] = (T)((const uint32_t *)p)[x * n + i];
      return c;
    }
    return convert(tm_swizzle(t, tm_load(p, t->format, (int)x)));
  }
  void store(T4 c, uint x, uint y, uint z, uint slice, uint l) const {
    uint8_t *p = row(x, y, z, slice, l);
    if (!p) return;
    if constexpr ((T)0.5f == (T)0) if (whole(t->format)) {
      const int n = numbers(t->format);
      for (int i = 0; i < n; i++) ((uint32_t *)p)[x * n + i] = (uint32_t)c[i];
      return;
    }
    tm_store(p, t->format, (int)x, __builtin_convertvector(c, float4));
  }
  T4 look(const sampler &s, float3 at, uint slice, const tm_how &h) const { return convert(tm_look(t, s.v, at, metal::min(slice, metal::max(slices(), 1u) - 1), tm_detail(t, s.v, at, h), h.offset)); }
  T4 around(const sampler &s, float3 way, uint cube, const tm_how &h) const {
    float2 at;
    uint face = tm_cube(way, at);
    float lod = metal::max(h.given ? h.lod : h.bias_, h.least);
    if (!h.given && (tm_now.levels || h.slopes)) {  // how far the direction turns, as a share of the face
      float3 x = h.slopes ? h.x : tm_derivative(way, 1), y = h.slopes ? h.y : tm_derivative(way, 2);
      float most = metal::max(metal::max(__builtin_fabsf(way.x), __builtin_fabsf(way.y)), metal::max(__builtin_fabsf(way.z), 1e-12f)), size = t ? t->width[0] * 0.5f / most : 0;
      lod = metal::max(0.5f * __builtin_log2f(metal::max(metal::max(dot(x, x), dot(y, y)) * size * size, 1e-12f)) + h.bias_, h.least);
    }
    return convert(tm_look(t, s.v, float3{at.x, at.y, 0}, cube * 6 + face, lod, h.offset));
  }
  T compare(const sampler &s, float2 at, uint slice, float reference, const tm_how &h) const { return (T)tm_look_compare(t, s.v, at, slice, h.given ? h.lod : 0, h.offset, reference); }
  // What waits for writes to be seen: nothing here, as every write is seen at once
  void fence() const {}
};

template <class T, access A = access::sample> struct texture2d : tm_texture<T> {
  using B = tm_texture<T>;
  using typename B::T4;
  T4 sample(const sampler &s, float2 at) const { return tm_now.levels || (this->t && this->t->swizzled) ? B::look(s, {at.x, at.y, 0}, 0, {}) : B::convert(tm_sample(this->t, s.v, at, 0)); }
  template <class O, class... More> T4 sample(const sampler &s, float2 at, O o, More... more) const { return B::look(s, {at.x, at.y, 0}, 0, {o, more...}); }
  T4 gather(const sampler &s, float2 at, int2 offset = 0, component c = component::x) const { return B::convert(tm_look_gather(this->t, s.v, at, 0, int3{offset.x, offset.y, 0}, (int)c)); }
  T4 read(uint2 p, uint l = 0) const { return B::load(p.x, p.y, 0, 0, l); }
  T4 read(ushort2 p, ushort l = 0) const { return B::load(p.x, p.y, 0, 0, l); }
  void write(T4 c, uint2 p, uint l = 0) const { B::store(c, p.x, p.y, 0, 0, l); }
  void write(T4 c, ushort2 p, ushort l = 0) const { B::store(c, p.x, p.y, 0, 0, l); }
  uint get_width(uint l = 0) const { return B::width(l); }
  uint get_height(uint l = 0) const { return B::height(l); }
};
template <class T, access A = access::sample> struct texture2d_array : tm_texture<T> {
  using B = tm_texture<T>;
  using typename B::T4;
  template <class... O> T4 sample(const sampler &s, float2 at, uint slice, O... o) const { return B::look(s, {at.x, at.y, 0}, slice, {o...}); }
  T4 gather(const sampler &s, float2 at, uint slice, int2 offset = 0, component c = component::x) const { return B::convert(tm_look_gather(this->t, s.v, at, slice, int3{offset.x, offset.y, 0}, (int)c)); }
  T4 read(uint2 p, uint slice, uint l = 0) const { return B::load(p.x, p.y, 0, slice, l); }
  T4 read(ushort2 p, ushort slice, ushort l = 0) const { return B::load(p.x, p.y, 0, slice, l); }
  void write(T4 c, uint2 p, uint slice, uint l = 0) const { B::store(c, p.x, p.y, 0, slice, l); }
  void write(T4 c, ushort2 p, ushort slice, ushort l = 0) const { B::store(c, p.x, p.y, 0, slice, l); }
  uint get_width(uint l = 0) const { return B::width(l); }
  uint get_height(uint l = 0) const { return B::height(l); }
  uint get_array_size() const { return B::slices(); }
};
template <class T, access A = access::sample> struct texture1d : tm_texture<T> {
  using B = tm_texture<T>;
  using typename B::T4;
  T4 sample(const sampler &s, float at) const { return B::look(s, {at, 0.5f, 0}, 0, level(0)); }
  T4 read(uint x, uint = 0) const { return B::load(x, 0, 0, 0, 0); }
  void write(T4 c, uint x, uint = 0) const { B::store(c, x, 0, 0, 0, 0); }
  uint get_width(uint = 0) const { return B::width(0); }
};
template <class T, access A = access::sample> struct texture1d_array : tm_texture<T> {
  using B = tm_texture<T>;
  using typename B::T4;
  T4 sample(const sampler &s, float at, uint slice) const { return B::look(s, {at, 0.5f, 0}, slice, level(0)); }
  T4 read(uint x, uint slice, uint = 0) const { return B::load(x, 0, 0, slice, 0); }
  void write(T4 c, uint x, uint slice, uint = 0) const { B::store(c, x, 0, 0, slice, 0); }
  uint get_width(uint = 0) const { return B::width(0); }
  uint get_array_size() const { return B::slices(); }
};
template <class T, access A = access::sample> struct texture3d : tm_texture<T> {
  using B = tm_texture<T>;
  using typename B::T4;
  template <class... O> T4 sample(const sampler &s, float3 at, O... o) const { return B::look(s, at, 0, {o...}); }
  T4 read(uint3 p, uint l = 0) const { return B::load(p.x, p.y, p.z, 0, l); }
  T4 read(ushort3 p, ushort l = 0) const { return B::load(p.x, p.y, p.z, 0, l); }
  void write(T4 c, uint3 p, uint l = 0) const { B::store(c, p.x, p.y, p.z, 0, l); }
  void write(T4 c, ushort3 p, ushort l = 0) const { B::store(c, p.x, p.y, p.z, 0, l); }
  uint get_width(uint l = 0) const { return B::width(l); }
  uint get_height(uint l = 0) const { return B::height(l); }
  uint get_depth(uint l = 0) const { return B::depth(l); }
};
template <class T, access A = access::sample> struct texturecube : tm_texture<T> {
  using B = tm_texture<T>;
  using typename B::T4;
  template <class... O> T4 sample(const sampler &s, float3 way, O... o) const { return B::around(s, way, 0, {o...}); }
  T4 read(uint2 p, uint face, uint l = 0) const { return B::load(p.x, p.y, 0, face, l); }
  T4 read(ushort2 p, ushort face, ushort l = 0) const { return B::load(p.x, p.y, 0, face, l); }
  void write(T4 c, uint2 p, uint face, uint l = 0) const { B::store(c, p.x, p.y, 0, face, l); }
  void write(T4 c, ushort2 p, ushort face, ushort l = 0) const { B::store(c, p.x, p.y, 0, face, l); }
  uint get_width(uint l = 0) const { return B::width(l); }
  uint get_height(uint l = 0) const { return B::height(l); }
};
template <class T, access A = access::sample> struct texturecube_array : tm_texture<T> {
  using B = tm_texture<T>;
  using typename B::T4;
  template <class... O> T4 sample(const sampler &s, float3 way, uint cube, O... o) const { return B::around(s, way, cube, {o...}); }
  T4 read(uint2 p, uint face, uint cube, uint l = 0) const { return B::load(p.x, p.y, 0, cube * 6 + face, l); }
  void write(T4 c, uint2 p, uint face, uint cube, uint l = 0) const { B::store(c, p.x, p.y, 0, cube * 6 + face, l); }
  uint get_width(uint l = 0) const { return B::width(l); }
  uint get_height(uint l = 0) const { return B::height(l); }
  uint get_array_size() const { return B::slices() / 6; }
};
template <class T, access A = access::read> struct texture2d_ms : tm_texture<T> {
  using B = tm_texture<T>;
  using typename B::T4;
  T4 read(uint2 p, uint sample) const { return B::load(p.x, p.y, 0, sample, 0); }
  T4 read(ushort2 p, ushort sample) const { return B::load(p.x, p.y, 0, sample, 0); }
  uint get_width() const { return B::width(0); }
  uint get_height() const { return B::height(0); }
  uint get_num_samples() const { return this->t ? this->t->samples : 0; }
};
template <class T, access A = access::read> struct texture_buffer : tm_texture<T> {
  using B = tm_texture<T>;
  using typename B::T4;
  T4 read(uint x) const { return B::load(x, 0, 0, 0, 0); }
  void write(T4 c, uint x) const { B::store(c, x, 0, 0, 0, 0); }
  uint get_width() const { return B::width(0); }
};
// Depth textures give one number.
template <class T, access A = access::sample> struct depth2d : tm_texture<T> {
  using B = tm_texture<T>;
  using typename B::T4;
  template <class... O> T sample(const sampler &s, float2 at, O... o) const { return B::look(s, {at.x, at.y, 0}, 0, {o...}).x; }
  template <class... O> T sample_compare(const sampler &s, float2 at, float reference, O... o) const { return B::compare(s, at, 0, reference, {o...}); }
  T4 gather(const sampler &s, float2 at, int2 offset = 0) const { return B::convert(tm_look_gather(this->t, s.v, at, 0, int3{offset.x, offset.y, 0}, 0)); }
  T4 gather_compare(const sampler &s, float2 at, float reference, int2 offset = 0) const { return B::convert(tm_look_gather_compare(this->t, s.v, at, 0, int3{offset.x, offset.y, 0}, reference)); }
  T read(uint2 p, uint l = 0) const { return B::load(p.x, p.y, 0, 0, l).x; }
  T read(ushort2 p, ushort l = 0) const { return B::load(p.x, p.y, 0, 0, l).x; }
  uint get_width(uint l = 0) const { return B::width(l); }
  uint get_height(uint l = 0) const { return B::height(l); }
};
template <class T, access A = access::sample> struct depth2d_array : tm_texture<T> {
  using B = tm_texture<T>;
  using typename B::T4;
  T4 gather(const sampler &s, float2 at, uint slice, int2 offset = 0) const { return B::convert(tm_look_gather(this->t, s.v, at, slice, int3{offset.x, offset.y, 0}, 0)); }
  T4 gather_compare(const sampler &s, float2 at, uint slice, float reference, int2 offset = 0) const { return B::convert(tm_look_gather_compare(this->t, s.v, at, slice, int3{offset.x, offset.y, 0}, reference)); }
  template <class... O> T sample(const sampler &s, float2 at, uint slice, O... o) const { return B::look(s, {at.x, at.y, 0}, slice, {o...}).x; }
  template <class... O> T sample_compare(const sampler &s, float2 at, uint slice, float reference, O... o) const { return B::compare(s, at, slice, reference, {o...}); }
  T read(uint2 p, uint slice, uint l = 0) const { return B::load(p.x, p.y, 0, slice, l).x; }
  uint get_width(uint l = 0) const { return B::width(l); }
  uint get_height(uint l = 0) const { return B::height(l); }
  uint get_array_size() const { return B::slices(); }
};
template <class T, access A = access::sample> struct depthcube : tm_texture<T> {
  using B = tm_texture<T>;
  template <class... O> T sample(const sampler &s, float3 way, O... o) const { return B::around(s, way, 0, {o...}).x; }
  template <class... O> T sample_compare(const sampler &s, float3 way, float reference, O... o) const { float2 at; uint face = tm_cube(way, at); return B::compare(s, at, face, reference, {o...}); }
  T read(uint2 p, uint face, uint l = 0) const { return B::load(p.x, p.y, 0, face, l).x; }
  uint get_width(uint l = 0) const { return B::width(l); }
  uint get_height(uint l = 0) const { return B::height(l); }
};
template <class T, access A = access::read> struct depth2d_ms : tm_texture<T> {
  using B = tm_texture<T>;
  T read(uint2 p, uint sample) const { return B::load(p.x, p.y, 0, sample, 0).x; }
  uint get_width() const { return B::width(0); }
  uint get_height() const { return B::height(0); }
  uint get_num_samples() const { return this->t ? this->t->samples : 0; }
};
template <class X, class = typename X::tm_is_texture> bool is_null_texture(const X &t) { return !t.t; }
