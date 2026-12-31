// What a function's arguments are, for reflection and argument buffers: numbers of MTLDataType, MTLTextureType and MTLBindingAccess
// for the types of the shading language. metalc writes the tables that use this.
#pragma once
template <class T> struct tm_kind { enum { type = __is_enum(T) ? 29 : 1 }; };  // an enum or a struct
#define TM_KIND(T, n) template <> struct tm_kind<T> { enum { type = n }; };
#define TM_KINDS(T, n) TM_KIND(T, n) TM_KIND(T##2, n + 1) TM_KIND(T##3, n + 2) TM_KIND(T##4, n + 3) TM_KIND(packed_##T##2, n + 1) TM_KIND(packed_##T##3, n + 2) TM_KIND(packed_##T##4, n + 3)
TM_KINDS(float, 3) TM_KINDS(int, 29) TM_KINDS(uint, 33) TM_KINDS(short, 37) TM_KINDS(ushort, 41) TM_KINDS(char, 45) TM_KINDS(uchar, 49)
TM_KIND(bool, 53) TM_KIND(tm_bool2, 54) TM_KIND(tm_bool3, 55) TM_KIND(tm_bool4, 56) TM_KIND(tm_packed_bool2, 54) TM_KIND(tm_packed_bool3, 55) TM_KIND(tm_packed_bool4, 56) TM_KIND(tm_half, 16) TM_KIND(tm_half2, 17) TM_KIND(tm_half3, 18) TM_KIND(tm_half4, 19) TM_KIND(tm_packed_half2, 17) TM_KIND(tm_packed_half3, 18) TM_KIND(tm_packed_half4, 19)
TM_KIND(float2x2, 7) TM_KIND(float2x3, 8) TM_KIND(float2x4, 9) TM_KIND(float3x2, 10) TM_KIND(float3x3, 11) TM_KIND(float3x4, 12) TM_KIND(float4x2, 13) TM_KIND(float4x3, 14) TM_KIND(float4x4, 15)
TM_KIND(tm_half2x2, 20) TM_KIND(tm_half3x3, 24) TM_KIND(tm_half3x4, 25) TM_KIND(tm_half4x3, 27) TM_KIND(tm_half4x4, 28)
TM_KIND(long, 81) TM_KIND(unsigned long, 85) TM_KIND(metal::sampler, 59)
template <class T> struct tm_kind<metal::atomic<T>> : tm_kind<T> {};

// The fields of a struct: metalc writes a better match for each struct that it knows.
inline const TMField *tm_fields_of(const volatile void *, uint32_t &count) { count = 0; return nullptr; }

template <class T> struct tm_describe {
  static void fill(TMField &f) {
    f.type = tm_kind<T>::type, f.size = sizeof(T), f.align = alignof(T);
    if (f.type == 1) f.fields = tm_fields_of((T *)nullptr, f.fieldCount);
  }
};
template <class T> struct tm_describe<const T> : tm_describe<T> {};
template <class T> struct tm_describe<T *> {
  static void fill(TMField &f) {
    TMField to = {};
    if constexpr (!__is_same(T, void) && !__is_same(T, const void)) tm_describe<T>::fill(to);
    f = to, f.isPointer = 1;  // `type`, `size` and `align` are those of what it points to
    f.access = __is_const(T) ? 0 : 1;
  }
};
template <class T, size_t N> struct tm_describe<T[N]> {
  static void fill(TMField &f) { tm_describe<T>::fill(f); f.count = N, f.stride = sizeof(T), f.size = sizeof(T) * N; }
};
template <class T, size_t N> struct tm_describe<const T[N]> : tm_describe<T[N]> {};
template <class T, size_t N> struct tm_describe<metal::array<T, N>> : tm_describe<T[N]> {};
#define TM_TEXTURE(NAME, KIND, DEPTH) template <class T, metal::access A> struct tm_describe<metal::NAME<T, A>> { \
  static void fill(TMField &f) { f.type = 58, f.size = f.align = 8, f.textureType = KIND, f.textureData = tm_kind<T>::type, f.isDepth = DEPTH, f.access = A == metal::access::write ? 2 : A == metal::access::read_write ? 1 : 0; } };
TM_TEXTURE(texture1d, 0, 0) TM_TEXTURE(texture1d_array, 1, 0) TM_TEXTURE(texture2d, 2, 0) TM_TEXTURE(texture2d_array, 3, 0) TM_TEXTURE(texture2d_ms, 4, 0) TM_TEXTURE(texturecube, 5, 0) TM_TEXTURE(texturecube_array, 6, 0)
TM_TEXTURE(texture3d, 7, 0) TM_TEXTURE(texture_buffer, 9, 0) TM_TEXTURE(depth2d, 2, 1) TM_TEXTURE(depth2d_array, 3, 1) TM_TEXTURE(depthcube, 5, 1) TM_TEXTURE(depth2d_ms, 4, 1)
template <class T> TMField tm_field(const char *name, size_t offset = 0, int32_t id = -1) {
  TMField f = {};
  tm_describe<T>::fill(f);
  f.name = name, f.offset = (uint32_t)offset, f.id = id;
  return f;
}
inline bool tm_leveled(const TMTexture *t) { return t && t->levels > 1; }
template <class... I> constexpr int tm_most(I... n) { int m = -1; ((m = (int)n > m ? (int)n : m), ...); return m; }

// What a target holds, for [[color(n)]] parameters
template <class T> inline T tm_held(const float *f) { T o; if constexpr (tm_traits<T>::N == 1) o = (T)f[0]; else for (int i = 0; i < tm_traits<T>::N; i++) o[i] = (typename tm_traits<T>::T)f[i]; return o; }
