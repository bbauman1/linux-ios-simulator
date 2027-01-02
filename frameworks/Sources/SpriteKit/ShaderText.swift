import Foundation

/// An app's fragment shader in OpenGL's language, as text for Metal. All of it becomes the body of a struct, so that its functions see
/// the uniforms and `gl_FragColor` as OpenGL's global names, which Metal doesn't have.
struct ShaderText: Equatable {
  /// The type of a uniform or an attribute, by Metal's name
  struct Value: Hashable { var name: String, type: String, slots: Int }
  var source: String, values: [Value], pictures: [String]

  /// What SpriteKit itself hands over, in the first slots: where a pixel lies, the color, the time, the length of a path and the number of its lines, and which part is drawn.
  static let first = 7
  var usesPath: Bool { source.range(of: "\\b(v_path_distance|v_tex_coord)\\b", options: .regularExpression) != nil }
  var usesTime: Bool { source.range(of: "\\bu_time\\b", options: .regularExpression) != nil }

  private static func replace(_ text: inout String, _ pattern: String, _ with: String) { text = text.replacingOccurrences(of: pattern, with: with, options: .regularExpression) }

  /// Comments become spaces, and lines stay where they are, so that messages name the right ones.
  private static func bare(_ text: String) -> String {
    var out: [UInt8] = [], all = Array(text.utf8), i = 0; all += [0, 0]
    while i < all.count - 2 {
      if all[i] == 47, all[i + 1] == 47 { while i < all.count - 2, all[i] != 10 { i += 1 } }
      else if all[i] == 47, all[i + 1] == 42 {
        i += 2; while i < all.count - 2, !(all[i] == 42 && all[i + 1] == 47) { if all[i] == 10 { out.append(10) }; i += 1 }
        i += 2; out.append(32)
      } else { out.append(all[i]); i += 1 }
    }
    return String(decoding: out, as: UTF8.self)
  }
  /// The text outside of all braces, changed by `change`
  private static func outside(_ text: String, _ change: (inout String) -> Void) -> String {
    var out = "", piece = "", depth = 0
    for c in text {
      if c == "{" { if depth == 0 { change(&piece); out += piece; piece = "" }; depth += 1; out.append(c) }
      else if c == "}" { depth -= 1; out.append(c) }
      else if depth > 0 { out.append(c) } else { piece.append(c) }
    }
    change(&piece); return out + piece
  }

  /// Rewrites every call of these names: `change` gets the name and its arguments.
  private static func calls(_ text: String, _ names: Set<String>, _ change: (String, [String]) -> String?) -> String {
    guard !names.isEmpty else { return text }
    let all = Array(text.utf8); var out: [UInt8] = [], i = 0
    func letter(_ c: UInt8) -> Bool { c == 95 || (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122) }
    while i < all.count {
      guard letter(all[i]) else { out.append(all[i]); i += 1; continue }
      var end = i; while end < all.count, letter(all[end]) { end += 1 }
      let word = String(decoding: all[i..<end], as: UTF8.self); var open = end
      while open < all.count, all[open] == 32 { open += 1 }
      guard names.contains(word), open < all.count, all[open] == 40 else { out += all[i..<end]; i = end; continue }
      var depth = 0, at = open, from = open + 1, parts: [String] = []
      while at < all.count {
        let c = all[at]
        if c == 40 || c == 91 { depth += 1 } else if c == 41 || c == 93 { depth -= 1 }
        if depth == 0 || (depth == 1 && c == 44) { parts.append(String(decoding: all[from..<at], as: UTF8.self)); from = at + 1 }
        if depth == 0 { break }
        at += 1
      }
      guard at < all.count else { out += all[i..<end]; i = end; continue }
      parts = parts.map { calls($0, names, change) }
      out += Array((change(word, parts) ?? word + "(" + parts.joined(separator: ",") + ")").utf8); i = at + 1
    }
    return String(decoding: out, as: UTF8.self)
  }
  private static func matches(_ text: String, _ pattern: String) -> [[String]] {
    let all = text as NSString
    return ((try? NSRegularExpression(pattern: pattern))?.matches(in: text, range: NSRange(location: 0, length: all.length)) ?? []).map { m in
      (0..<m.numberOfRanges).map { m.range(at: $0).location == NSNotFound ? "" : all.substring(with: m.range(at: $0)) }
    }
  }
  /// `turn(p.xz, a)` changes two numbers of a vector, which Metal can't pass on. They go over a copy.
  private static func parts(_ s: String) -> String {
    var given: [String: [(type: String, back: Bool)]] = [:], silent: Set<String> = []
    for m in matches(s, "\\b(\\w+)\\s+(\\w+)\\s*\\(([^()]*\\bthread\\s+\\w+\\s*&[^()]*)\\)\\s*\\{") {
      given[m[2]] = m[3].split(separator: ",").map { one in
        let words = one.split(whereSeparator: \.isWhitespace).map(String.init), back = words.first == "thread"; return (back && words.count > 1 ? words[1] : "", back)
      }
      if m[1] == "void" { silent.insert(m[2]) }
    }
    return calls(s, Set(given.keys)) { name, parts in
      guard let wanted = given[name], wanted.count == parts.count else { return nil }
      var before = "", after = "", now = parts
      for (i, part) in parts.enumerated() where wanted[i].back {
        let part = part.trimmingCharacters(in: .whitespaces)
        guard part.range(of: "\\.[xyzwrgbastpq]{1,4}$", options: .regularExpression) != nil else { continue }
        before += "\(wanted[i].type) sk_part\(i) = \(part); "; after += "\(part) = sk_part\(i); "; now[i] = "sk_part\(i)"
      }
      guard !before.isEmpty else { return nil }
      let call = "\(name)(\(now.joined(separator: ",")))"
      return silent.contains(name) ? "({ \(before)\(call); \(after)})" : "({ \(before)auto sk_all = \(call); \(after)sk_all; })"
    }
  }

  /// The app's text with what Metal says differently
  var translated: String {
    var s = Self.bare(source.replacingOccurrences(of: "\r\n", with: "\n"))
    Self.replace(&s, "(?m)^[ \\t]*#[ \\t]*(version|extension|pragma)\\b.*$", "")
    Self.replace(&s, "\\bprecision\\s+\\w+\\s+\\w+\\s*;", "")
    Self.replace(&s, "\\b(highp|mediump|lowp)\\b", "")
    Self.replace(&s, "\\b(uniform|varying|attribute)\\s+[^;{}]*;", "")
    Self.replace(&s, "\\b(?:inout|out)\\s+(?:const\\s+)?(\\w+)\\s+(\\w+)(?=\\s*[,)])", "thread $1 &$2")
    Self.replace(&s, "([(,]\\s*)(?:const\\s+)?in\\s+(?=\\w+\\s+\\w+)", "$1")
    // Names that are free in OpenGL's language and words in Metal's
    Self.replace(&s, "\\b(kernel|vertex|fragment|device|thread(?!\\s+\\w+\\s*&)|threadgroup|constant|sampler|texture|class|template|this|private|public|protected|new|delete|operator|namespace|char|short|long|unsigned|signed|auto|register|static|typename|using|union|enum|friend|virtual|explicit|goto|half|access|metal)\\b", "sk_$1")
    // `vec2[3](a, b, c)` and `vec2[](a, b, c)` are lists.
    Self.replace(&s, "=\\s*\\w+\\s*\\[\\s*\\w*\\s*\\]\\s*\\(((?:[^()]|\\([^()]*\\))*)\\)", "= {$1}")
    s = Self.parts(s)
    s = Self.calls(s, Set(Self.matches(s, "\\bstruct\\s+(\\w+)").map { $0[1] })) { name, parts in "\(name){\(parts.joined(separator: ","))}" }
    return Self.outside(s) { s in
      // A struct doesn't need to know its functions beforehand, and doesn't allow it.
      Self.replace(&s, "(?<=^|;|\\n)\\s*\\w+\\s+\\w+\\s*\\([^;{}()]*\\)\\s*;", "")
      // Whole numbers can be the length of a list.
      Self.replace(&s, "\\bconst\\s+int\\s+(\\w+)\\s*=\\s*([^;,]+);", "enum { $1 = $2 };")
    }
  }

  var metal: String {
    var members = "", fill = "", slot = Self.first
    for v in values {
      members += "  \(v.type) \(v.name);\n"
      let end = ["", ".x", ".xy", ".xyz", ""]
      if v.slots == 1 { fill += "  p.\(v.name) = sk_values[\(slot)]\(v.type == "float" ? ".x" : end[Int(String(v.type.last!)) ?? 4]);\n" }
      else { fill += "  p.\(v.name) = \(v.type)(" + (0..<v.slots).map { "sk_values[\(slot + $0)]\(end[v.slots == 4 ? 4 : v.slots])" }.joined(separator: ", ") + ");\n" }
      slot += v.slots
    }
    var arguments = ""
    for (i, name) in pictures.enumerated() {
      members += "  SKPicture \(name);\n"; fill += "  p.\(name) = {sk_texture\(i + 1), sk_sampler\(i + 1)};\n"
      arguments += ", texture2d<float> sk_texture\(i + 1) [[texture(\(i + 1))]], sampler sk_sampler\(i + 1) [[sampler(\(i + 1))]]"
    }
    return Self.before + """
    struct SKShaderProgram {
      SKPicture u_texture; float2 u_sprite_size; float u_time, u_path_length, v_path_distance; float2 v_tex_coord; float4 v_color_mix, gl_FragCoord, gl_FragColor;
    \(members)  float4 SKDefaultShading() { return texture2D(u_texture, v_tex_coord) * v_color_mix; }
    #line 1 "shader"
    \(translated)
    };
    #line 1 "SpriteKit"
    fragment float4 sk_pixel(SKCorner sk_in [[stage_in]], constant float4 *sk_values [[buffer(0)]], constant float4 *sk_lines [[buffer(1)]], constant float *sk_starts [[buffer(2)]],
                             texture2d<float> sk_texture0 [[texture(0)]], sampler sk_sampler0 [[sampler(0)]]\(arguments)) {
      SKShaderProgram p; float2 at = sk_values[4].xy + sk_in.place * sk_values[4].zw;
      p.u_texture = {sk_texture0, sk_sampler0}; p.v_tex_coord = sk_values[5].xy + at * sk_values[5].zw; p.u_sprite_size = sk_values[6].xy /* Apple's is 0 too, whatever its documentation says */; p.v_color_mix = sk_values[2]; p.u_time = sk_values[3].x; p.u_path_length = sk_values[3].y; p.v_path_distance = 0;
      p.gl_FragCoord = float4(sk_values[0].xy * at.x + sk_values[0].zw * at.y + sk_values[1].xy, 0, 1); p.gl_FragColor = float4(0);
      int lines = int(sk_values[3].z);
      if (lines > 0) {
        float2 here = at * sk_values[1].zw; float best = 1e30;
        for (int i = 0; i < lines; i++) {
          float2 a = sk_lines[i].xy, d = sk_lines[i].zw - a; float l = dot(d, d), t = l > 0 ? saturate(dot(here - a, d) / l) : 0; float2 off = here - a - d * t;
          // Along a line the picture repeats with the line's width, and lies across it from right to left.
          if (dot(off, off) < best) { best = dot(off, off); p.v_path_distance = sk_starts[i] + t * sqrt(l); p.v_tex_coord = float2(p.v_path_distance, (d.x * off.y - d.y * off.x) / max(sqrt(l), 1e-6)) / max(sk_values[6].z, 1e-3) + float2(0, 0.5); }
        }
      }
    \(fill)  p.sk_main();
      return p.gl_FragColor;
    }
    """
  }

  /// OpenGL's names, and its functions that Metal lacks or that take other values there
  private static let before = """
  #include <metal_stdlib>
  using namespace metal;
  #define GL_ES 1
  #define vec2 float2
  #define vec3 float3
  #define vec4 float4
  #define ivec2 int2
  #define ivec3 int3
  #define ivec4 int4
  #define bvec2 bool2
  #define bvec3 bool3
  #define bvec4 bool4
  #define mat2 float2x2
  #define mat3 float3x3
  #define mat4 float4x4
  #define sampler2D SKPicture
  #define inversesqrt rsqrt
  #define dFdx dfdx
  #define dFdy dfdy
  #define discard discard_fragment()
  #define main sk_main
  struct SKPicture { texture2d<float> picture; sampler how; };
  struct SKCorner { float4 position [[position]]; float2 place; };
  vertex SKCorner sk_corner(uint i [[vertex_id]]) { float2 p(i & 1, i >> 1); return {float4(p.x * 2 - 1, p.y * 2 - 1, 0, 1), p}; }
  static inline float4 texture2D(SKPicture t, float2 p) { return t.picture.sample(t.how, float2(p.x, 1 - p.y)); }
  static inline float4 texture2D(SKPicture t, float2 p, float) { return texture2D(t, p); }
  static inline float4 texture2DProj(SKPicture t, float3 p) { return texture2D(t, p.xy / p.z); }
  static inline float4 texture2DProj(SKPicture t, float4 p) { return texture2D(t, p.xy / p.w); }
  static inline float4 texture2DLod(SKPicture t, float2 p, float) { return texture2D(t, p); }
  static inline float mod(float a, float b) { return a - b * floor(a / b); }
  static inline float atan(float a, float b) { return atan2(a, b); }
  static inline float radians(float a) { return a * 0.017453292519943295f; }
  static inline float degrees(float a) { return a * 57.29577951308232f; }
  #define SK_EACH(T, B) \\
  static inline T mod(T a, T b) { return a - b * floor(a / b); } \\
  static inline T mod(T a, float b) { return a - b * floor(a / b); } \\
  static inline T atan(T a, T b) { return atan2(a, b); } \\
  static inline T radians(T a) { return a * 0.017453292519943295f; } \\
  static inline T degrees(T a) { return a * 57.29577951308232f; } \\
  static inline B lessThan(T a, T b) { return a < b; } \\
  static inline B lessThanEqual(T a, T b) { return a <= b; } \\
  static inline B greaterThan(T a, T b) { return a > b; } \\
  static inline B greaterThanEqual(T a, T b) { return a >= b; } \\
  static inline B equal(T a, T b) { return a == b; } \\
  static inline B notEqual(T a, T b) { return a != b; }
  SK_EACH(float2, bool2)
  SK_EACH(float3, bool3)
  SK_EACH(float4, bool4)
  #define SK_MATRIX(V, M) \\
  static inline thread V &operator*=(thread V &a, M b) { a = a * b; return a; } \\
  static inline M matrixCompMult(M a, M b) { for (int i = 0; i < int(sizeof(M) / sizeof(a[0])); i++) a[i] *= b[i]; return a; }
  SK_MATRIX(float2, float2x2)
  SK_MATRIX(float3, float3x3)
  SK_MATRIX(float4, float4x4)

  """
}
