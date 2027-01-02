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
  float4 viewportSize;  // in pixels, and 1 / that
  float4x4 inverseProjectionTransform, inverseViewProjectionTransform;
  float2 inverseResolution;
};
struct scn_node_t {
  float4x4 modelTransform, inverseModelTransform, modelViewTransform, inverseModelViewTransform, normalTransform, modelViewProjectionTransform, inverseModelViewProjectionTransform;
  float2x3 boundingBox, worldBoundingBox;
};
struct scn_place { float4x4 view, normal; };  // of one node, where many are drawn at once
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
constant bool kToned = (kFlags & 8192) != 0;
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

vertex scn_fragment_in scn_vertex(uint i [[vertex_id]], constant SCNSceneBuffer &scn_frame [[buffer(0)]],
#ifdef SCN_MODIFIED
    constant scn_node_t &scn_node [[buffer(1)]],
#else
    const device scn_place *places [[buffer(1)]], uint node [[instance_id]],
#endif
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
  float4 v = places[node].view * float4(points[i].xyz, 1);
  out.normal = (places[node].normal * float4(normals[i].xyz, 0)).xyz; out.picture = pictures[i]; out.color = kColors ? colors[i] : float4(1);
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
static float3 scn_encoded(float3 c) { c = max(c, 0.0f); return float3(c.x <= 0.0031308f ? c.x * 12.92f : 1.055f * pow(c.x, 1 / 2.4f) - 0.055f, c.y <= 0.0031308f ? c.y * 12.92f : 1.055f * pow(c.y, 1 / 2.4f) - 0.055f, c.z <= 0.0031308f ? c.z * 12.92f : 1.055f * pow(c.z, 1 / 2.4f) - 0.055f); }
static float2 scn_moved(scn_property p, float2 at) { float3 h = float3(at, 1); return float2(dot(p.x.xyz, h), dot(p.y.xyz, h)); }

// What is around, in a direction of the world
static float2 scn_panorama(float3 d) { return float2(0.75f + atan2(d.x, -d.z) * 0.15915494f, acos(clamp(d.y, -1.0f, 1.0f)) * 0.31830989f); }
static float2 scn_ball(float3 s) { float m = 2 * sqrt(s.x * s.x + s.y * s.y + (s.z + 1) * (s.z + 1)); return m > 0 ? float2(s.x / m + 0.5f, 0.5f - s.y / m) : float2(0.5f); }

static float scn_cover(depth2d<float> map, constant scn_lamp &lamp, float3 place, float3 n, float slope) {
  float4 c = lamp.shadow * float4(place, 1);
  float radius = lamp.cone.z > 1 ? lamp.map.y : 0, size = lamp.map.x;
  c = lamp.shadow * float4(place + n * ((lamp.map.z + lamp.map.w * c.w) * (0.1f + slope * (0.8f + max(radius, 1.0f) * (lamp.cone.z > 1 ? 1 : 0)))), 1);   // a place of the map is a step on what faces the light at a slant
  if (c.w <= 0) return 0;
  float x = (c.x / c.w * 0.5f + 0.5f) * size - 0.5f, y = (0.5f - c.y / c.w * 0.5f) * size - 0.5f, z = c.z / c.w - 0.00025f;
  if (x <= 0 || y <= 0 || x >= size || y >= size || z >= 1) return 0;
  if (lamp.cone.z <= 1) return map.read(uint2(x + 0.5f, y + 0.5f)) < z ? 1 : 0;
  float step = max(radius * 0.5f, 0.5f), hit = 0;
  for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
    float u = floor(x + 0.5f + i * step), v = floor(y + 0.5f + j * step);
    if (u >= 0 && v >= 0 && u < size && v < size && map.read(uint2(u, v)) < z) hit += (3 - abs(i)) * (3 - abs(j));
  }
  return hit / 81;
}

// How much a physically based surface reflects of what is around it: fitted to the sum over all directions, and to what Apple's simulator gives, which is half of that for rough surfaces.
static float3 scn_reflects(float3 f0, float r, float facing) {
  float c = 1 - facing, r2 = r * r, c2 = c * c, c4 = c2 * c2;
  float edge = max(1.1023f - 2.5827f * r + 1.5285f * r2, 0.0f) * pow(c, 4 - 0.5f * r);
  float all = 1 + r2 * (0.154f - 3.595f * r + 2.608f * r2) + c * (1.082f * r + r2 * (-8.535f + 16.763f * r - 9.312f * r2)) + c2 * r2 * (2.465f - 8.902f * r + 6.67f * r2) + c4 * r * (-1.848f + 6.833f * r - 4.953f * r2);
  return f0 * max(all - edge, 0.0f) + edge;
}
static float3 scn_softly(constant float4 *s, float3 w) {
  return max(s[0].rgb + s[1].rgb * w.x + s[2].rgb * w.y + s[3].rgb * w.z + s[4].rgb * (w.x * w.y) + s[5].rgb * (w.y * w.z) + s[6].rgb * (w.x * w.z) + s[7].rgb * (3 * w.z * w.z - 1) + s[8].rgb * (w.x * w.x - w.y * w.y), 0.0f);
}

#define SCN_AT(p, name) (scn_picture_##name.sample(scn_sampler_##name, p) * float4(float3(scn_material.name.x.w), 1))

fragment float4 scn_fragment(scn_fragment_in in [[stage_in]], bool scn_front [[front_facing]],
    constant SCNSceneBuffer &scn_frame [[buffer(0)]],
#ifdef SCN_MODIFIED
    constant scn_node_t &scn_node [[buffer(1)]],
#endif
    constant scn_material_t &scn_material [[buffer(2)]], constant scn_stage &scn_lights [[buffer(3)]], constant scn_lamp *scn_lamps [[buffer(4)]], constant float4 *scn_soft [[buffer(5)]],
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
    texturecube<float> scn_around_cube [[texture(12), function_constant(kAroundCube)]],   // blurred more from level to level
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
  if (!scn_front && !kCorners && scn_material.numbers.w > 0) scn_n = -scn_n;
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
  _surface.reflective = scn_material.reflective.color; _surface.shininess = scn_material.numbers.x; _surface.fresnel = scn_material.numbers.z > 0 ? scn_material.numbers.z : 1; _surface.clearCoat = 0; _surface.clearCoatRoughness = 0;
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

  float alpha = _surface.diffuse.a; float3 thin = float3(1);
  if (kHasTransparent) { if (kRGBZero) { thin = 1 - clamp(scn_encoded(_surface.transparent.rgb), 0.0f, 1.0f); alpha *= dot(thin, float3(0.212671f, 0.71516f, 0.072169f)); } else alpha *= _surface.transparent.a; }
  SCNShaderOutput _output; float3 out;
  if (kModel == 0) out = _surface.diffuse.rgb + _surface.emission.rgb;
  else {
    float3 n = _surface.normal, v = _surface.view, base = _surface.diffuse.rgb;
    bool physical = kModel == 4;
    float metal = clamp(_surface.metalness, 0.0f, 1.0f), rough = physical ? clamp(_surface.roughness, 0.135f, 1.0f) : 1.0f;
    float3 f0 = 0.04f * (1 - metal) + base * metal; float a2 = rough * rough * rough * rough;
    SCNShaderLightingContribution _lightingContribution; _lightingContribution.ambient = scn_frame.ambientLightingColor.rgb;
    // Without any light but ambient ones, surfaces that aren't physically based show their plain color, as measured on Apple's simulator.
    _lightingContribution.diffuse = !physical && scn_lights.count.x == 0 ? 1 : 0; _lightingContribution.specular = 0; _lightingContribution.modulate = 1;
    float dark = 0, later = 0; float3 dark_tint = 0, later_tint = 0;
    for (int i = 0; i < scn_lights.count.x; i++) {
      if ((scn_material.lights.x & (1 << i)) == 0) continue;
      constant scn_lamp &lamp = scn_lamps[i];
      float3 l = -lamp.way.xyz; float power = 1, far = 0;
      if (lamp.light.w != 1) {
        float3 d = lamp.place.xyz - in.place; far = length(d); l = d / max(far, 1e-9f);
        if (lamp.reach.y > 0) power = far >= lamp.reach.y ? 0 : far <= lamp.reach.x ? 1 : pow((lamp.reach.y - far) / (lamp.reach.y - lamp.reach.x), lamp.reach.z);
        if (kModel == 4) power *= 318.30989f / max(far * far, 1e-4f);   // 1000 lumens give 1000 / pi at a distance of 1
        if (lamp.light.w == 2) power *= clamp((-dot(l, lamp.way.xyz) - lamp.cone.y) / (lamp.cone.x - lamp.cone.y), 0.0f, 1.0f);
      }
      float facing = dot(n, l); float3 color = lamp.light.rgb * power;
      if (kShadows && lamp.map.x > 0) {
        float c = facing <= 0 || power <= 0 ? 0.0f : i == 0 ? scn_cover(scn_shadow_0, lamp, in.place, n, sqrt(max(1 - facing * facing, 0.0f))) : i == 1 ? scn_cover(scn_shadow_1, lamp, in.place, n, sqrt(max(1 - facing * facing, 0.0f)))
          : i == 2 ? scn_cover(scn_shadow_2, lamp, in.place, n, sqrt(max(1 - facing * facing, 0.0f))) : scn_cover(scn_shadow_3, lamp, in.place, n, sqrt(max(1 - facing * facing, 0.0f)));
        c *= lamp.tint.w;
        if (c > dark) { dark = c; dark_tint = lamp.tint.rgb; }
        // As on iOS: only a deferred shadow has a color, laid over the finished surface. The others just hold light back.
        if (lamp.cone.w == 0) color *= 1 - c;
        else if (c > later) { later = c; later_tint = lamp.tint.rgb; }
      }
#ifdef SCN_LIGHTING
      SCNShaderLight _light; _light.intensity = float4(color, 1); _light.direction = l; _light._att = power; _light._spotDirection = lamp.way.xyz; _light._distance = far;
      /*@lighting@*/
#else
      if (kModel == 5) continue;
      float lit = max(facing, 0.0f);
      if (physical) {
        float3 h = normalize(l + v); float nh = max(dot(n, h), 0.0f), nv = max(fabs(dot(n, v)), 1e-3f), e = nh * nh * (a2 - 1) + 1;
        float t = 1 - max(dot(h, v), 0.0f), t2 = t * t; float3 f = f0 + (1 - f0) * (t2 * t2 * t);
        float g = 0.5f / max(lit * sqrt(nv * nv * (1 - a2) + a2) + nv * sqrt(lit * lit * (1 - a2) + a2), 1e-6f), d = a2 / (e * e);
        _lightingContribution.diffuse += color * lit * (1 - metal); _lightingContribution.specular += color * lit * f * (d * g);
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
    if (kModel == 5) { out = dark_tint * dark; _output.color = float4(out, dark); }
    else {
      out = base * _lightingContribution.diffuse;
      // Without one of its own the ambient color is the diffuse one.
      out += (physical ? base * (1 - metal) : _surface.ambient.rgb) * _lightingContribution.ambient * open;
      float3 mirrored = reflect(-v, n);
      if (physical && kAround != 0) {
        float nv = max(fabs(dot(n, v)), 1e-3f); float3 w = n, m = 2 * nv * n - v;
        m = normalize(mix(n, m, (1 - rough) * (sqrt(1 - rough) + rough)));   // what a rough surface mirrors is more ahead of it, after Lagarde and de Rousiers, "Moving Frostbite to Physically Based Rendering"
        w = (scn_frame.inverseViewTransform * float4(w, 0)).xyz; m = (scn_frame.inverseViewTransform * float4(m, 0)).xyz;
        float3 back = scn_reflects(f0, rough, nv), ahead = scn_reflects(f0, rough, 1);   // What is mirrored more at the edge than ahead doesn't get into the surface.
        out += base * scn_softly(scn_soft, w) * (1 - max(back - ahead, 0.0f)) * ((1 - metal) * open * (1 - 0.2f * rough * rough));
        float3 seen = kAroundCube ? scn_around_cube.sample(scn_smooth, float3(m.x, m.y, -m.z), level(clamp(_surface.roughness, 0.0f, 1.0f) * scn_lights.around.y)).rgb * scn_lights.around.x : scn_softly(scn_soft, m);
        out += seen * back * open;
      }
      if (kMirror != 0) {
        float part = scn_material.numbers.z > 0 || _surface.fresnel != 1 ? pow(1 - max(dot(n, v), 0.0f), _surface.fresnel) : 1; float3 m = (scn_frame.inverseViewTransform * float4(mirrored, 0)).xyz;
        float3 seen = kMirrorCube ? scn_mirror_cube.sample(scn_smooth, float3(m.x, m.y, -m.z), level(0)).rgb * scn_material.reflective.x.w : kMirror == 2 ? scn_mirror_flat.sample(scn_wide, scn_panorama(m), level(0)).rgb * scn_material.reflective.x.w
          : kMirror == 3 ? scn_mirror_flat.sample(scn_smooth, scn_ball(mirrored), level(0)).rgb * scn_material.reflective.x.w : _surface.reflective.rgb;
        out += seen * part;
      }
      if (physical) out += _lightingContribution.specular;
#ifdef SCN_LIGHTING
      else out += _lightingContribution.specular * _surface.specular.rgb;
#else
      else if (kHasSpecular) out += _lightingContribution.specular * _surface.specular.rgb;
#endif
      if (kHasGlow || kGlow) out += base * _surface.selfIllumination.rgb;
      out += _surface.emission.rgb;
      out = mix(out, later_tint, later);
    }
  }
  if (kModel != 5) {
    if (kHasMultiply || kMultiply) out *= _surface.multiply.rgb;
    if (kHasFog) { float f = pow(clamp(1 - (length(in.place) * scn_frame.fogParameters.x + scn_frame.fogParameters.y), 0.0f, 1.0f), scn_frame.fogParameters.z); out = mix(out, scn_frame.fogColor.rgb, f); }
    if (kToned) { out = max(out, 0.0f); out = out / (1 + 0.5f * out); }   // RealityKit's bright colors get duller, measured on a picture of a RealityKit app
    _output.color = float4(out * thin * (kRGBZero && kHasTransparent ? _surface.diffuse.a : alpha), alpha);
  }
  /*@fragment@*/
#ifndef SCN_MODIFIED
  if (kSolid) _output.color.a = 1;
#endif
  return _output.color * scn_material.numbers.y;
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

// A picture over what is there, premultiplied
fragment float4 scn_over(scn_sky_in in [[stage_in]], texture2d<float> flat [[texture(0)]]) { constexpr sampler s(filter::linear, address::clamp_to_edge); return flat.sample(s, in.at); }

// One side of a cube with what is around, as a surface of some roughness reflects it. The spots are directions around the way it faces, and how detailed the picture is read there.
fragment float4 scn_rough(scn_sky_in in [[stage_in]], constant int4 &side [[buffer(0)]], constant float4 *spots [[buffer(1)]], texturecube<float> cube [[texture(12), function_constant(kAroundCube)]], texture2d<float> wide [[texture(12), function_constant(kAroundFlat)]]) {
  constexpr sampler scn_smooth(filter::linear, mip_filter::linear, address::clamp_to_edge), scn_wide(filter::linear, mip_filter::linear, s_address::repeat, t_address::clamp_to_edge);
  float u = in.at.x * 2 - 1, v = in.at.y * 2 - 1; int f = side.x;
  float3 n = normalize(f == 0 ? float3(1, -v, -u) : f == 1 ? float3(-1, -v, u) : f == 2 ? float3(u, 1, v) : f == 3 ? float3(u, -1, -v) : f == 4 ? float3(u, -v, 1) : float3(-u, -v, -1));
  float3 x = normalize(cross(f == 2 || f == 3 ? float3(1, 0, 0) : float3(0, 1, 0), n)), y = cross(n, x), sum = float3(0); float all = 0;
  for (int i = 0; i < side.y; i++) {
    float3 d = x * spots[i].x + y * spots[i].y + n * spots[i].z;
    sum += (kAroundCube ? cube.sample(scn_smooth, d, level(spots[i].w)).rgb : wide.sample(scn_wide, scn_panorama(float3(d.x, d.y, -d.z)), level(spots[i].w)).rgb) * spots[i].z; all += spots[i].z;
  }
  return float4(sum / all, 1);
}

// What a camera does with the finished picture. All of it works on linear, premultiplied colors.
struct scn_effects {
  float4 tone;      // exposure, 1 / the brightest white squared, whether there is a curve, how much of the bloom is added
  float4 grade;     // saturation, contrast, vignetting: strength and power
  float4 fringe;    // strength, share, width / height, whether there is a table of colors
  float4 focus;     // blur for each unit of 1 - focus / distance in pixels, focus, the largest blur, samples
  float4 lens;      // to a distance from a depth: a / (b - depth), or a + b * depth where the third is 1
  float4 size;      // of the picture, and 1 / that
};
static float scn_blurriness(constant scn_effects &fx, float depth) {
  float away = fx.lens.z > 0 ? fx.lens.x + fx.lens.y * depth : fx.lens.x / max(fx.lens.y - depth, 1e-6f);
  float blur = fx.focus.x * (1 - fx.focus.y / max(away, 1e-4f));
  return blur / (1 + fabs(blur) / fx.focus.z);   // it nears the largest blur softly
}
// Half as large, with how blurred each place is where the opacity was
fragment float4 scn_far(scn_sky_in in [[stage_in]], constant scn_effects &fx [[buffer(0)]], texture2d<float> picture [[texture(0)]], depth2d<float> depths [[texture(1)]]) {
  constexpr sampler s(filter::linear, address::clamp_to_edge);
  return float4(picture.sample(s, in.at).rgb, scn_blurriness(fx, depths.read(uint2(clamp(in.at * fx.size.xy, float2(0), fx.size.xy - 1)))));
}
// Every place gathers the ones whose blur reaches it. `spots` are places on the open lens.
fragment float4 scn_gather(scn_sky_in in [[stage_in]], constant scn_effects &fx [[buffer(0)]], constant float4 *spots [[buffer(1)]], texture2d<float> picture [[texture(0)]]) {
  constexpr sampler s(filter::linear, address::clamp_to_edge);
  float4 middle = picture.sample(s, in.at);
  float own = fabs(middle.a), widest = fx.focus.z; float3 sum = middle.rgb; float all = 1;
  for (int i = 0; i < int(fx.focus.w); i++) {
    float4 c = picture.sample(s, in.at + spots[i].xy * widest * fx.size.zw);
    float theirs = fabs(c.a), reach = c.a > middle.a ? min(theirs, own) : theirs;   // what lies behind doesn't spread over what is sharp before it
    float share = clamp(reach - spots[i].z * widest + 1, 0.0f, 1.0f);
    sum += c.rgb * share; all += share;
  }
  return float4(sum / all, own);
}
fragment float4 scn_near(scn_sky_in in [[stage_in]], constant scn_effects &fx [[buffer(0)]], texture2d<float> picture [[texture(0)]], texture2d<float> soft [[texture(1)]], depth2d<float> depths [[texture(2)]]) {
  constexpr sampler s(filter::linear, address::clamp_to_edge);
  float4 sharp = picture.sample(s, in.at), blurred = soft.sample(s, in.at);
  float own = max(fabs(scn_blurriness(fx, depths.read(uint2(clamp(in.at * fx.size.xy, float2(0), fx.size.xy - 1))))), blurred.a);
  return float4(mix(sharp.rgb, blurred.rgb, clamp(own - 0.5f, 0.0f, 1.0f)), sharp.a);
}
// How bright the picture is, in a few places
fragment float4 scn_small(scn_sky_in in [[stage_in]], texture2d<float> picture [[texture(0)]]) {
  constexpr sampler s(filter::linear, address::clamp_to_edge); float3 sum = float3(0);
  for (int y = -1; y < 3; y++) for (int x = -1; x < 3; x++) sum += picture.sample(s, in.at + (float2(x, y) - 0.5f) / 64).rgb;
  return float4(sum / 16, 1);
}
// What is brighter than the bloom's threshold
fragment float4 scn_bright(scn_sky_in in [[stage_in]], constant float4 &numbers [[buffer(0)]], texture2d<float> picture [[texture(0)]]) {
  constexpr sampler s(filter::linear, address::clamp_to_edge);
  float3 c = max(picture.sample(s, in.at).rgb, 0.0f); float gray = dot(c, float3(0.2126f, 0.7152f, 0.0722f)), over = max(gray - numbers.x, 0.0f);
  float k = 1 / (1 + 0.4f * over); k = k * k * k * k * k;   // fitted to Apple's: a little light shines most, and none more than 1
  return float4(c * ((1 - k) / max(gray, 1e-6f)), 1);
}
fragment float4 scn_blur(scn_sky_in in [[stage_in]], constant float4 *taps [[buffer(0)]], constant int4 &count [[buffer(1)]], texture2d<float> picture [[texture(0)]]) {
  constexpr sampler s(filter::linear, address::clamp_to_edge);
  float4 sum = float4(0);
  for (int i = 0; i < count.x; i++) sum += picture.sample(s, in.at + taps[i].xy) * taps[i].z;
  return sum;
}
fragment float4 scn_finish(scn_sky_in in [[stage_in]], constant scn_effects &fx [[buffer(0)]], texture2d<float> picture [[texture(0)]], texture2d<float> glow [[texture(1)]], texture2d<float> table [[texture(2)]]) {
  constexpr sampler s(filter::linear, address::clamp_to_edge);
  float4 c = picture.sample(s, in.at);
  float2 out = (in.at - 0.5f) * 2;
  if (fx.fringe.x > 0) {
    float2 step = float2(out.x * length(out) * fx.fringe.x * 0.0203f, 0);
    c.rgb = mix(c.rgb, float3(picture.sample(s, in.at - step).r, c.g, picture.sample(s, in.at + step).b), fx.fringe.y);
  }
  if (fx.tone.w > 0) c.rgb += glow.sample(s, in.at).rgb * fx.tone.w;
  if (fx.tone.z > 0) { float3 x = c.rgb * fx.tone.x; c.rgb = x * (1 + x * fx.tone.y) / (1 + x); }
  if (fx.grade.z > 0) c.rgb *= max(1 - fx.grade.z * (1 - pow(max((1 - out.x * out.x) * (1 - out.y * out.y), 0.0f), fx.grade.w)), 0.0f);
  float gray = dot(c.rgb, float3(0.2126f, 0.7152f, 0.0722f));
  c.rgb = max(mix(float3(gray), c.rgb, fx.grade.x), 0.0f);
  if (fx.grade.y != 0) { float3 x = clamp(c.rgb, 0.0f, 1.0f); c.rgb = mix(x, x * x * (3 - 2 * x), fx.grade.y * 0.5f); }
  if (fx.fringe.w > 0) {   // a strip of squares: red goes across, green down, blue from square to square
    float n = fx.fringe.w; float3 g = clamp(c.rgb, 0.0f, 1.0f) * n; float b = clamp(g.b - 0.5f, 0.0f, n - 1), low = floor(b);
    float2 one = float2(clamp(g.r, 0.5f, n - 0.5f) / (n * n), g.g / n);
    c.rgb = mix(table.sample(s, one + float2(low / n, 0)).rgb, table.sample(s, one + float2(min(low + 1, n - 1) / n, 0)).rgb, b - low);
  }
  return c;
}
#endif
