#include <metal_stdlib>
using namespace metal;

// How SceneKit's surfaces are drawn. It is built once for materials without shader modifiers, and again with an app's own
// lines in place of the comments that begin with "@". Places and directions are in the camera's space, as shader modifiers expect them.
// The structs have the layout of the ones in Drawing.swift.

struct SCNSceneBuffer {
  float4x4 viewTransform, inverseViewTransform, projectionTransform, viewProjectionTransform, viewToCubeTransform;
  float4 ambientLightingColor, fogColor;
  float3 fogParameters;  // how clear it is: x * distance + y. z is the power
  float time, sinTime, cosTime, random01;
  float4 size;  // of the picture, in pixels
};
struct scn_node_t {
  float4x4 modelTransform, inverseModelTransform, modelViewTransform, inverseModelViewTransform, normalTransform, modelViewProjectionTransform, inverseModelViewProjectionTransform;
  float2x3 boundingBox, worldBoundingBox;
};
struct scn_property { float4 color, x, y; };  // x and y: how a place in the picture follows from texture coordinates. x.w is the strength.
struct scn_material_t {
  scn_property diffuse, ambient, specular, emission, transparent, reflective, multiply, normal, metalness, roughness, occlusion, glow;
  float4 numbers;  // shininess, opacity, fresnel exponent, share of a mirror ball's side
  int4 lights;     // which lights shine on it, as bits
};
struct scn_lamp {
  float4 light;    // w: 0 all round, 1 straight, 2 a cone
  float4 place, way, reach, cone;  // reach: start, end, power. cone: cosines inside and outside
  float4 tint, map;  // of its shadow. map: size, radius, and how wide one place is: always, and for each unit of distance
  float4x4 shadow;
};
struct scn_stage { int4 count; float4 around; };  // around: strength, the blurriest level

// What a pipeline is made for
constant int kModel [[function_constant(0)]];      // 0 constant, 1 Lambert, 2 Blinn, 3 Phong, 4 physical, 5 shadows only
constant int kPictures [[function_constant(1)]];   // a bit for each property that has one
constant int kFlags [[function_constant(2)]];
constant int kAround [[function_constant(3)]];     // the scene's own light: 0 none, 1 cube, 2 panorama, 3 ball
constant int kMirror [[function_constant(4)]];     // the material's reflection: the same, and 4 for one color
constant bool kDiffuse = (kPictures & 1) != 0;
constant bool kAmbient = (kPictures & 2) != 0;
constant bool kSpecular = (kPictures & 4) != 0;
constant bool kEmission = (kPictures & 8) != 0;
constant bool kTransparent = (kPictures & 16) != 0;
constant bool kMultiply = (kPictures & 64) != 0;
constant bool kNormal = (kPictures & 128) != 0;
constant bool kMetal = (kPictures & 256) != 0;
constant bool kRough = (kPictures & 512) != 0;
constant bool kOcclusion = (kPictures & 1024) != 0;
constant bool kGlow = (kPictures & 2048) != 0;
constant bool kPlaces = kPictures != 0;
constant bool kHasSpecular = (kFlags & 1) != 0;
constant bool kHasFog = (kFlags & 2) != 0;
constant bool kHasAmbient = (kFlags & 4) != 0;
constant bool kHasMultiply = (kFlags & 8) != 0;
constant bool kHasTransparent = (kFlags & 16) != 0;
constant bool kRGBZero = (kFlags & 32) != 0;
constant bool kHasOcclusion = (kFlags & 64) != 0;
constant bool kHasGlow = (kFlags & 128) != 0;
constant bool kColors = (kFlags & 256) != 0;
constant bool kShadows = (kFlags & 512) != 0;
constant bool kSolid = (kFlags & 1024) != 0;
constant bool kCorners = (kFlags & 4096) != 0;
constant bool kAroundCube = kAround == 1;
constant bool kAroundFlat = kAround == 2 || kAround == 3;
constant bool kMirrorCube = kMirror == 1;
constant bool kMirrorFlat = kMirror == 2 || kMirror == 3;

struct SCNShaderGeometry { float4 position; float3 normal; float4 tangent; float4 color; float2 texcoords[8]; float pointSize; };
struct SCNShaderSurface {
  float3 view, position, normal, geometryNormal, tangent, bitangent, _normalTS;
  float4 ambient, diffuse, specular, emission, selfIllumination, multiply, transparent, reflective;
  float2 ambientTexcoord, diffuseTexcoord, specularTexcoord, emissionTexcoord, selfIlluminationTexcoord, multiplyTexcoord, transparentTexcoord, normalTexcoord, metalnessTexcoord, roughnessTexcoord, ambientOcclusionTexcoord;
  float ambientOcclusion, shininess, fresnel, metalness, roughness, clearCoat, clearCoatRoughness;
};
struct SCNShaderLight { float4 intensity; float3 direction; float _att; float3 _spotDirection; float _distance; };
struct SCNShaderLightingContribution { float3 ambient, diffuse, specular, modulate; };
struct SCNShaderOutput { float4 color; };

/*@globals@*/

struct scn_fragment_in {
  float4 position [[position]];
  float3 place;   // in the camera's space
  float3 normal;
  float2 picture;
  float4 color;
#ifdef SCN_MODIFIED
  float4 tangent;
  float2 picture1;
  /*@varyings@*/
#endif
};

vertex scn_fragment_in scn_vertex(uint i [[vertex_id]], constant SCNSceneBuffer &scn_frame [[buffer(0)]], constant scn_node_t &scn_node [[buffer(1)]],
    const device float4 *points [[buffer(2)]], const device float4 *normals [[buffer(3)]], const device float2 *pictures [[buffer(4)]], const device float4 *colors [[buffer(5), function_constant(kColors)]]
#ifdef SCN_MODIFIED
    , const device float4 *tangents [[buffer(6)]], const device float2 *pictures1 [[buffer(7)]], constant float4 *scn_arguments [[buffer(8)]]
    /*@pictures@*/
#endif
    ) {
  scn_fragment_in out;
#ifdef SCN_MODIFIED
  SCNShaderGeometry _geometry;
  _geometry.position = float4(points[i].xyz, 1); _geometry.normal = normals[i].xyz; _geometry.tangent = tangents[i]; _geometry.color = kColors ? colors[i] : float4(1); _geometry.pointSize = 1;
  _geometry.texcoords[0] = pictures[i]; for (int k = 1; k < 8; k++) _geometry.texcoords[k] = pictures1[i];
  /*@geometry@*/
  float4 v = scn_node.modelViewTransform * float4(_geometry.position.xyz, 1);
  out.normal = (scn_node.normalTransform * float4(_geometry.normal, 0)).xyz; out.picture = _geometry.texcoords[0]; out.color = _geometry.color;
  out.tangent = float4((scn_node.modelViewTransform * float4(_geometry.tangent.xyz, 0)).xyz, _geometry.tangent.w); out.picture1 = _geometry.texcoords[1];
#else
  float4 v = scn_node.modelViewTransform * float4(points[i].xyz, 1);
  out.normal = (scn_node.normalTransform * float4(normals[i].xyz, 0)).xyz; out.picture = pictures[i]; out.color = kColors ? colors[i] : float4(1);
#endif
  out.position = scn_frame.projectionTransform * v; out.place = v.xyz;
  return out;
}

// Lines and points come with corners of their own.
struct scn_corner { float4 clip, place, normal, picture, color; };
vertex scn_fragment_in scn_corners(uint i [[vertex_id]], const device scn_corner *corners [[buffer(2)]]) {
  scn_fragment_in out; scn_corner c = corners[i];
  out.position = c.clip; out.place = c.place.xyz; out.normal = c.normal.xyz; out.picture = c.picture.xy; out.color = c.color;
#ifdef SCN_MODIFIED
  out.tangent = float4(1, 0, 0, 1); out.picture1 = c.picture.xy;
#endif
  return out;
}

#ifdef SCN_MODIFIED   // OpenGL's functions, for older modifiers
static float scn_mod(float a, float b) { return a - b * floor(a / b); }
static float2 scn_mod(float2 a, float2 b) { return a - b * floor(a / b); }
static float3 scn_mod(float3 a, float3 b) { return a - b * floor(a / b); }
static float4 scn_mod(float4 a, float4 b) { return a - b * floor(a / b); }
static float4 scn_texture(texture2d<float> t, float2 at) { constexpr sampler s(filter::linear, mip_filter::linear, address::repeat); return t.sample(s, at); }
static float4 scn_texture(texturecube<float> t, float3 at) { constexpr sampler s(filter::linear, mip_filter::linear); return t.sample(s, at); }
#endif
static float2 scn_moved(scn_property p, float2 at) { float3 h = float3(at, 1); return float2(dot(p.x.xyz, h), dot(p.y.xyz, h)); }

// What is around, in a direction of the world
static float2 scn_panorama(float3 d) { return float2(0.5f + atan2(d.x, -d.z) * 0.15915494f, acos(clamp(d.y, -1.0f, 1.0f)) * 0.31830989f); }
static float2 scn_ball(float3 s) { float m = 2 * sqrt(s.x * s.x + s.y * s.y + (s.z + 1) * (s.z + 1)); return m > 0 ? float2(s.x / m + 0.5f, 0.5f - s.y / m) : float2(0.5f); }

static float scn_cover(depth2d<float> map, constant scn_lamp &lamp, float3 place, float3 n, float slope) {
  float4 c = lamp.shadow * float4(place, 1);
  float radius = lamp.map.y, size = lamp.map.x;
  c = lamp.shadow * float4(place + n * ((lamp.map.z + lamp.map.w * c.w) * (0.5f + slope) * (2 + radius)), 1);
  if (c.w <= 0) return 0;
  float x = (c.x / c.w * 0.5f + 0.5f) * size - 0.5f, y = (0.5f - c.y / c.w * 0.5f) * size - 0.5f, z = c.z / c.w - 0.00025f;
  if (x <= 0 || y <= 0 || x >= size || y >= size || z >= 1) return 0;
  float step = max(radius * 0.5f, 0.5f), hit = 0;
  for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
    float u = floor(x + 0.5f + i * step), v = floor(y + 0.5f + j * step);
    if (u >= 0 && v >= 0 && u < size && v < size && map.read(uint2(u, v)) < z) hit += 1;
  }
  return hit * 0.04f;
}

// How much a physically based surface reflects of what is around it, after Karis, "Physically Based Shading on Mobile"
static float3 scn_reflects(float3 f0, float rough, float facing) {
  float4 r = float4(-1, -0.0275f, -0.572f, 0.022f) * rough + float4(1, 0.0425f, 1.04f, -0.04f);
  float a = min(r.x * r.x, exp2(-9.28f * facing)) * r.x + r.y;
  return f0 * (-1.04f * a + r.z) + (1.04f * a + r.w);
}

#define SCN_AT(p, name) (scn_picture_##name.sample(scn_sampler_##name, p) * float4(float3(scn_material.name.x.w), 1))

fragment float4 scn_fragment(scn_fragment_in in [[stage_in]], bool scn_front [[front_facing]],
    constant SCNSceneBuffer &scn_frame [[buffer(0)]], constant scn_node_t &scn_node [[buffer(1)]], constant scn_material_t &scn_material [[buffer(2)]], constant scn_stage &scn_lights [[buffer(3)]], constant scn_lamp *scn_lamps [[buffer(4)]], constant float4 *scn_soft [[buffer(5)]],
    texture2d<float> scn_picture_diffuse [[texture(0), function_constant(kDiffuse)]], sampler scn_sampler_diffuse [[sampler(0), function_constant(kDiffuse)]],
    texture2d<float> scn_picture_ambient [[texture(1), function_constant(kAmbient)]], sampler scn_sampler_ambient [[sampler(1), function_constant(kAmbient)]],
    texture2d<float> scn_picture_specular [[texture(2), function_constant(kSpecular)]], sampler scn_sampler_specular [[sampler(2), function_constant(kSpecular)]],
    texture2d<float> scn_picture_emission [[texture(3), function_constant(kEmission)]], sampler scn_sampler_emission [[sampler(3), function_constant(kEmission)]],
    texture2d<float> scn_picture_transparent [[texture(4), function_constant(kTransparent)]], sampler scn_sampler_transparent [[sampler(4), function_constant(kTransparent)]],
    texture2d<float> scn_picture_multiply [[texture(6), function_constant(kMultiply)]], sampler scn_sampler_multiply [[sampler(6), function_constant(kMultiply)]],
    texture2d<float> scn_picture_normal [[texture(7), function_constant(kNormal)]], sampler scn_sampler_normal [[sampler(7), function_constant(kNormal)]],
    texture2d<float> scn_picture_metalness [[texture(8), function_constant(kMetal)]], sampler scn_sampler_metalness [[sampler(8), function_constant(kMetal)]],
    texture2d<float> scn_picture_roughness [[texture(9), function_constant(kRough)]], sampler scn_sampler_roughness [[sampler(9), function_constant(kRough)]],
    texture2d<float> scn_picture_occlusion [[texture(10), function_constant(kOcclusion)]], sampler scn_sampler_occlusion [[sampler(10), function_constant(kOcclusion)]],
    texture2d<float> scn_picture_glow [[texture(11), function_constant(kGlow)]], sampler scn_sampler_glow [[sampler(11), function_constant(kGlow)]],
    texturecube<float> scn_around_cube [[texture(12), function_constant(kAroundCube)]], texture2d<float> scn_around_flat [[texture(12), function_constant(kAroundFlat)]],
    texturecube<float> scn_mirror_cube [[texture(13), function_constant(kMirrorCube)]], texture2d<float> scn_mirror_flat [[texture(13), function_constant(kMirrorFlat)]],
    depth2d<float> scn_shadow_0 [[texture(14), function_constant(kShadows)]], depth2d<float> scn_shadow_1 [[texture(15), function_constant(kShadows)]],
    depth2d<float> scn_shadow_2 [[texture(16), function_constant(kShadows)]], depth2d<float> scn_shadow_3 [[texture(17), function_constant(kShadows)]]
#ifdef SCN_MODIFIED
    , constant float4 *scn_arguments [[buffer(8)]]
    /*@pictures@*/
#endif
    ) {
  constexpr sampler scn_smooth(filter::linear, mip_filter::linear, address::clamp_to_edge), scn_wide(filter::linear, mip_filter::linear, s_address::repeat, t_address::clamp_to_edge);
  SCNShaderSurface _surface;
  _surface.position = in.place;
  _surface.view = normalize(-in.place);
  float3 scn_n = dot(in.normal, in.normal) > 0 ? normalize(in.normal) : in.normal;
  if (!scn_front && !kCorners) scn_n = -scn_n;
  _surface.normal = scn_n; _surface.geometryNormal = scn_n; _surface._normalTS = float3(0, 0, 1); _surface.tangent = float3(1, 0, 0); _surface.bitangent = float3(0, 1, 0);

  _surface.diffuseTexcoord = scn_moved(scn_material.diffuse, in.picture);
  _surface.diffuse = kDiffuse ? SCN_AT(_surface.diffuseTexcoord, diffuse) : scn_material.diffuse.color;
  _surface.diffuse *= in.color;
  _surface.transparentTexcoord = scn_moved(scn_material.transparent, in.picture);
  _surface.transparent = kTransparent ? SCN_AT(_surface.transparentTexcoord, transparent) : scn_material.transparent.color;
  _surface.emissionTexcoord = scn_moved(scn_material.emission, in.picture);
  _surface.emission = kEmission ? SCN_AT(_surface.emissionTexcoord, emission) : scn_material.emission.color;
  _surface.multiplyTexcoord = scn_moved(scn_material.multiply, in.picture);
  _surface.multiply = kMultiply ? SCN_AT(_surface.multiplyTexcoord, multiply) : scn_material.multiply.color;
  _surface.specularTexcoord = scn_moved(scn_material.specular, in.picture);
  _surface.specular = kSpecular ? SCN_AT(_surface.specularTexcoord, specular) : scn_material.specular.color;
  _surface.ambientTexcoord = scn_moved(scn_material.ambient, in.picture);
  _surface.ambient = kAmbient ? SCN_AT(_surface.ambientTexcoord, ambient) : kHasAmbient ? scn_material.ambient.color : _surface.diffuse;
  _surface.selfIlluminationTexcoord = scn_moved(scn_material.glow, in.picture);
  _surface.selfIllumination = kGlow ? SCN_AT(_surface.selfIlluminationTexcoord, glow) : scn_material.glow.color;
  _surface.metalnessTexcoord = scn_moved(scn_material.metalness, in.picture);
  _surface.metalness = kModel != 4 ? 0 : kMetal ? SCN_AT(_surface.metalnessTexcoord, metalness).x : scn_material.metalness.color.x;
  _surface.roughnessTexcoord = scn_moved(scn_material.roughness, in.picture);
  _surface.roughness = kModel != 4 ? 1 : kRough ? SCN_AT(_surface.roughnessTexcoord, roughness).x : scn_material.roughness.color.x;
  _surface.ambientOcclusionTexcoord = scn_moved(scn_material.occlusion, in.picture);
  _surface.ambientOcclusion = kOcclusion ? SCN_AT(_surface.ambientOcclusionTexcoord, occlusion).x : kHasOcclusion ? scn_material.occlusion.color.x : 1;
  _surface.reflective = scn_material.reflective.color; _surface.shininess = scn_material.numbers.x; _surface.fresnel = scn_material.numbers.z; _surface.clearCoat = 0; _surface.clearCoatRoughness = 0;
  _surface.normalTexcoord = scn_moved(scn_material.normal, in.picture);
  if (kNormal) {
    // Which way the picture's sides run on the surface, from how both change between pixels
    float3 e1 = dfdx(in.place), e2 = dfdy(in.place); float2 d1 = dfdx(in.picture), d2 = dfdy(in.picture);
    float det = d1.x * d2.y - d2.x * d1.y;
    float3 x = (e1 * d2.y - e2 * d1.y) * (det < 0 ? -1.0f : 1.0f), y0 = (e1 * d2.x - e2 * d1.x) * (det < 0 ? -1.0f : 1.0f);  // y0 points to smaller v, which is up in the picture
    x -= scn_n * dot(scn_n, x);
    if (det != 0 && dot(x, x) > 0) {
      x = normalize(x); float3 y = cross(scn_n, x); if (dot(y, y0) < 0) y = -y;
      _surface._normalTS = SCN_AT(_surface.normalTexcoord, normal).xyz * 2 - 1; _surface.tangent = x; _surface.bitangent = y;
      _surface.normal = normalize(x * _surface._normalTS.x + y * _surface._normalTS.y + scn_n * _surface._normalTS.z);
    }
  }
#ifdef SCN_MODIFIED
  if (dot(in.tangent.xyz, in.tangent.xyz) > 0 && !kNormal) { _surface.tangent = normalize(in.tangent.xyz); _surface.bitangent = cross(_surface.normal, _surface.tangent) * in.tangent.w; }
#endif
  /*@surface@*/

  float alpha = scn_material.numbers.y * _surface.diffuse.a;
  if (kHasTransparent) alpha *= kRGBZero ? 1 - dot(_surface.transparent.rgb, float3(0.212671f, 0.71516f, 0.072169f)) : _surface.transparent.a;
  SCNShaderOutput _output; float3 out;
  if (kModel == 0) out = _surface.diffuse.rgb + _surface.emission.rgb;
  else {
    float3 n = _surface.normal, v = _surface.view, base = _surface.diffuse.rgb;
    bool physical = kModel == 4;
    float metal = clamp(_surface.metalness, 0.0f, 1.0f), rough = physical ? clamp(_surface.roughness, 0.045f, 1.0f) : 1.0f;
    float3 f0 = 0.04f * (1 - metal) + base * metal; float a2 = rough * rough * rough * rough;
    SCNShaderLightingContribution _lightingContribution; _lightingContribution.ambient = scn_frame.ambientLightingColor.rgb; _lightingContribution.diffuse = 0; _lightingContribution.specular = 0; _lightingContribution.modulate = 1;
    float dark = 0; float3 dark_tint = 0;
    for (int i = 0; i < scn_lights.count.x; i++) {
      if ((scn_material.lights.x & (1 << i)) == 0) continue;
      constant scn_lamp &lamp = scn_lamps[i];
      float3 l = -lamp.way.xyz; float power = 1, far = 0;
      if (lamp.light.w != 1) {
        float3 d = lamp.place.xyz - in.place; far = length(d); l = d / max(far, 1e-9f);
        if (lamp.reach.y > 0) power = far >= lamp.reach.y ? 0 : far <= lamp.reach.x ? 1 : pow((lamp.reach.y - far) / (lamp.reach.y - lamp.reach.x), lamp.reach.z);
        if (lamp.light.w == 2) power *= smoothstep(lamp.cone.y, lamp.cone.x, -dot(l, lamp.way.xyz));
      }
      float facing = dot(n, l); float3 color = lamp.light.rgb * power;
      if (kShadows && lamp.map.x > 0) {
        float c = facing <= 0 || power <= 0 ? 0.0f : i == 0 ? scn_cover(scn_shadow_0, lamp, in.place, n, 1 - facing) : i == 1 ? scn_cover(scn_shadow_1, lamp, in.place, n, 1 - facing)
          : i == 2 ? scn_cover(scn_shadow_2, lamp, in.place, n, 1 - facing) : scn_cover(scn_shadow_3, lamp, in.place, n, 1 - facing);
        c *= lamp.tint.w;
        if (c > dark) { dark = c; dark_tint = lamp.tint.rgb; }
        color = color * (1 - c) + lamp.tint.rgb * color * c;
      }
#ifdef SCN_LIGHTING
      SCNShaderLight _light; _light.intensity = float4(color, 1); _light.direction = l; _light._att = power; _light._spotDirection = lamp.way.xyz; _light._distance = far;
      /*@lighting@*/
#else
      if (kModel == 5) continue;
      float lit = max(facing, 0.0f);
      if (physical) {
        float3 h = normalize(l + v); float nh = max(dot(n, h), 0.0f), nv = max(dot(n, v), 1e-3f), k = rough * rough * 0.5f, e = nh * nh * (a2 - 1) + 1;
        float t = 1 - max(dot(h, v), 0.0f), t2 = t * t; float3 f = f0 + (1 - f0) * (t2 * t2 * t);
        float g = 1 / ((lit * (1 - k) + k) * (nv * (1 - k) + k)), d = a2 / (e * e);
        _lightingContribution.diffuse += color * lit * (1 - f) * (1 - metal); _lightingContribution.specular += color * lit * f * (d * g * 0.25f);
      } else {
        _lightingContribution.diffuse += color * lit;
        if (kHasSpecular && (kModel == 2 || kModel == 3)) {
          float s = kModel == 2 ? dot(n, normalize(l + v)) : dot(2 * facing * n - l, v);
          _lightingContribution.specular += facing > 0 && s > 0 ? color * pow(s, _surface.shininess) : float3(0);
        }
      }
#endif
    }
    float open = _surface.ambientOcclusion;
    if (kModel == 5) { out = dark_tint * dark; alpha = scn_material.numbers.y; float4 c = float4(out, dark) * alpha; _output.color = c; }
    else {
      out = base * _lightingContribution.diffuse;
      out += (kHasAmbient || kAmbient ? _surface.ambient.rgb : base * (1 - metal)) * _lightingContribution.ambient * open;
      float3 mirrored = reflect(-v, n);
      if (physical && kAround != 0) {
        float nv = max(dot(n, v), 1e-3f); float3 w = (scn_frame.inverseViewTransform * float4(n, 0)).xyz, m = (scn_frame.inverseViewTransform * float4(mirrored, 0)).xyz;
        float3 soft = scn_soft[0].rgb + scn_soft[1].rgb * w.x + scn_soft[2].rgb * w.y + scn_soft[3].rgb * w.z + scn_soft[4].rgb * (w.x * w.y) + scn_soft[5].rgb * (w.y * w.z) + scn_soft[6].rgb * (w.x * w.z) + scn_soft[7].rgb * (3 * w.z * w.z - 1) + scn_soft[8].rgb * (w.x * w.x - w.y * w.y);
        out += base * max(soft, 0.0f) * ((1 - metal) * open);
        float deep = rough * scn_lights.around.y;
        float3 seen = kAroundCube ? scn_around_cube.sample(scn_smooth, float3(m.x, m.y, -m.z), level(deep)).rgb : kAround == 2 ? scn_around_flat.sample(scn_wide, scn_panorama(m), level(deep)).rgb : kAround == 3 ? scn_around_flat.sample(scn_smooth, scn_ball(mirrored), level(deep)).rgb : float3(0);
        out += seen * scn_lights.around.x * scn_reflects(f0, rough, nv) * open;
      }
      if (kMirror != 0) {
        float part = _surface.fresnel > 0 ? pow(1 - max(dot(n, v), 0.0f), _surface.fresnel) : 1; float3 m = (scn_frame.inverseViewTransform * float4(mirrored, 0)).xyz;
        float3 seen = kMirrorCube ? scn_mirror_cube.sample(scn_smooth, float3(m.x, m.y, -m.z), level(0)).rgb * scn_material.reflective.x.w : kMirror == 2 ? scn_mirror_flat.sample(scn_wide, scn_panorama(m), level(0)).rgb * scn_material.reflective.x.w
          : kMirror == 3 ? scn_mirror_flat.sample(scn_smooth, scn_ball(mirrored), level(0)).rgb * scn_material.reflective.x.w : _surface.reflective.rgb;
        out += seen * part;
      }
      if (physical) out += _lightingContribution.specular + _lightingContribution.ambient * f0 * open;
#ifdef SCN_LIGHTING
      else out += _lightingContribution.specular * _surface.specular.rgb;
#else
      else if (kHasSpecular) out += _lightingContribution.specular * _surface.specular.rgb;
#endif
      if (kHasGlow || kGlow) out += base * _surface.selfIllumination.rgb;
      out += _surface.emission.rgb;
    }
  }
  if (kModel != 5) {
    if (kHasMultiply || kMultiply) out *= _surface.multiply.rgb;
    if (kHasFog) { float f = pow(clamp(1 - (length(in.place) * scn_frame.fogParameters.x + scn_frame.fogParameters.y), 0.0f, 1.0f), scn_frame.fogParameters.z); out = mix(out, scn_frame.fogColor.rgb, f); }
    _output.color = float4(out * alpha, alpha);
  }
  /*@fragment@*/
  if (kSolid) _output.color.a = 1;
  return _output.color;
}

#ifndef SCN_MODIFIED
// Only how far away something is, for shadows
vertex float4 scn_depth(uint i [[vertex_id]], constant float4x4 &all [[buffer(0)]], const device float4 *points [[buffer(2)]]) { return all * float4(points[i].xyz, 1); }

// The background: a picture over the whole view, or what is around the camera
struct scn_sky_in { float4 position [[position]]; float2 at; };
vertex scn_sky_in scn_sky_vertex(uint i [[vertex_id]]) { float2 p = float2(i == 1 ? 3 : -1, i == 2 ? -3 : 1); return {float4(p, 1, 1), float2(p.x * 0.5f + 0.5f, 0.5f - p.y * 0.5f)}; }
fragment float4 scn_sky(scn_sky_in in [[stage_in]], constant float4x4 &back [[buffer(0)]], constant float4 &numbers [[buffer(1)]], constant scn_property &moved [[buffer(2)]], sampler chosen [[sampler(0), function_constant(kDiffuse)]],
    texture2d<float> flat [[texture(0), function_constant(kDiffuse)]], texturecube<float> cube [[texture(12), function_constant(kAroundCube)]], texture2d<float> wide [[texture(12), function_constant(kAroundFlat)]]) {
  constexpr sampler scn_smooth(filter::linear, address::clamp_to_edge), scn_wide(filter::linear, s_address::repeat, t_address::clamp_to_edge);
  if (kDiffuse) { float4 c = flat.sample(chosen, scn_moved(moved, in.at)); return float4(c.rgb * numbers.x * c.a, c.a); }
  // Two places on the way to a pixel give its direction, whatever the lens.
  float2 p = float2(in.at.x * 2 - 1, 1 - in.at.y * 2); float4 a = back * float4(p, 0, 1), b = back * float4(p, 0.9f, 1);
  float3 d = normalize(b.xyz * a.w - a.xyz * b.w) * (a.w * b.w < 0 ? -1.0f : 1.0f);
  return float4((kAroundCube ? cube.sample(scn_smooth, float3(d.x, d.y, -d.z), level(0)).rgb : wide.sample(scn_wide, scn_panorama(d), level(0)).rgb) * numbers.x, 1);
}
#endif
