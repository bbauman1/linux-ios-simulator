import Foundation

// Core Image's older kernel language, which looks like GLSL, becomes Metal here. metalc then makes a program of it.

enum KernelLanguage {
  /// The Metal source, and its kernels' names in order. Nil if there is none.
  static func metal(_ source: String) -> (source: String, kernels: [String])? {
    var t = tokens(source), kernels: [String] = []
    func solid(_ i: Int, _ step: Int = 1) -> Int { var i = i; while i >= 0, i < t.count, isSpace(t[i]) { i += step }; return i }
    func word(_ i: Int) -> String { i >= 0 && i < t.count ? t[i] : "" }
    func closing(_ i: Int) -> Int? {
      var depth = 0
      for k in i..<t.count { if ["(", "{", "["].contains(t[k]) { depth += 1 } else if [")", "}", "]"].contains(t[k]) { depth -= 1; if depth == 0 { return k } } }
      return nil
    }
    // A color kernel's picture is the pixel alone
    var pixels: [(name: String, span: ClosedRange<Int>)] = []
    for k in t.indices where t[k] == "__sample" {
      if let close = t[k...].firstIndex(of: ")"), word(solid(close + 1)) == "{", let end = closing(solid(close + 1)) { pixels.append((word(solid(k + 1)), k...end)) }
    }
    // Words
    var i = 0
    while i < t.count {
      let before = word(solid(i - 1, -1)), next = solid(i + 1), one = t[i]
      if before == "." {
        if one.allSatisfy({ "stpq".contains($0) }) { t[i] = String(one.map { ["s": "x", "t": "y", "p": "z", "q": "w"][$0]! }) }
      } else if let known = words[one] { t[i] = known }
      else if let known = calls[one], word(next) == "(" { t[i] = known }
      else if one == "atan", word(next) == "(", let end = closing(next) {
        var depth = 0
        for k in next...end { if ["(", "["].contains(t[k]) { depth += 1 } else if [")", "]"].contains(t[k]) { depth -= 1 } else if t[k] == ",", depth == 1 { t[i] = "atan2"; break } }
      } else if one == "samplerCoord" || one == "samplerExtent" || one == "samplerOrigin" || one == "samplerSize" || one == "sample" || one == "samplerTransform", word(next) == "(" {
        // Of a plain name it is a method, which the compiler does faster
        let name = solid(next + 1), after = solid(name + 1), method = one == "sample" ? "sample" : one.dropFirst(7).lowercased()
        if word(name).first.map({ $0.isLetter || $0 == "_" }) == true, word(after) == "," || word(after) == ")" {
          if pixels.contains(where: { $0.span.contains(i) && $0.name == word(name) }) { if method == "coord" { t[i] = "destCoord"; t[name] = "" } else { t[i] = method == "transform" ? "ci_transformed" : "ci_pixel" }; i += 1; continue }
          let last = word(after) == ")"; t[i] = "\(t[name]).\(method)("; for k in next...(last ? after - 1 : after) { t[k] = "" }; i = next
        } else { t[i] = "ci_" + method }
      }
      i += 1
    }
    // Functions: which ones need to know the pixel
    struct Function { var name: Int, open: Int, close: Int, end: Int, isKernel: Int?, asks: Bool }
    var functions: [Function] = [], kernel: Int?, k = 0
    while k < t.count {
      if t[k] == "kernel" { kernel = k; t[k] = "extern \"C\"" }
      else if t[k] == "(", let close = closing(k) {
        let body = solid(close + 1)
        if word(body) == "{", let end = closing(body) { functions.append(.init(name: solid(k - 1, -1), open: k, close: close, end: end, isKernel: kernel, asks: t[close...end].contains("destCoord"))); k = end } else { k = close }
        kernel = nil
      } else if t[k] == "{", let end = closing(k) { k = end }
      else if t[k] == "const" { t[k] = "constant" }
      k += 1
    }
    guard functions.contains(where: { $0.isKernel != nil }) else { return nil }
    var changed = true
    while changed {
      changed = false; let asking = Set(functions.filter(\.asks).map { t[$0.name] })
      for n in functions.indices where !functions[n].asks { if (functions[n].close...functions[n].end).contains(where: { asking.contains(t[$0]) && word(solid($0 + 1)) == "(" && word(solid($0 - 1, -1)) != "." }) { functions[n].asks = true; changed = true } }
    }
    let asking = Set(functions.filter(\.asks).map { t[$0.name] })
    for f in functions {
      for k in f.close...f.end {
        if t[k] == "destCoord" { t[k] = "ci_dest.coord" }
        else if asking.contains(t[k]), word(solid(k + 1)) == "(", word(solid(k - 1, -1)) != "." { let open = solid(k + 1); t[open] = word(solid(open + 1)) == ")" ? "(ci_dest" : "(ci_dest, " }
      }
      // `inout float x` is a reference
      var k = f.open
      while k < f.close {
        if ["in", "const"].contains(t[k]) { t[k] = "" }
        if t[k] == "out" || t[k] == "inout" { t[k] = "thread"; let name = solid(solid(k + 1) + 1); t[name] = "&" + t[name] }
        k += 1
      }
      if f.asks { let empty = ["", ")", "void"].contains(word(solid(f.open + 1))); if word(solid(f.open + 1)) == "void" { t[solid(f.open + 1)] = "" }; t[f.open] = empty ? "(coreimage::destination ci_dest" : "(coreimage::destination ci_dest, " }
      if f.isKernel != nil { kernels.append(t[f.name]) } else { t[f.name] = t[f.name] }
    }
    return (start + t.joined() + "\n", kernels)
  }

  /// What a kernel takes, in metalc's letters
  static func letters(_ metal: String, _ name: String) -> [Character]? {
    guard let from = metal.range(of: "extern \"C\""), let call = metal[from.lowerBound...].range(of: #"extern "C"\s+\w+\s+\#(name)\s*\("#, options: .regularExpression), let end = metal[call.upperBound...].firstIndex(of: ")") else { return nil }
    var out: [Character] = metal[call].contains("float2") ? ["w"] : ["c"]
    for part in metal[call.upperBound..<end].split(separator: ",") {
      let w = part.split(whereSeparator: \.isWhitespace).map(String.init)
      guard let kind = w.first(where: { !$0.hasPrefix("//") && $0 != "constant" }) else { continue }
      switch kind {
      case "coreimage::sampler": out.append("s"); case "coreimage::sample_t": out.append("c"); case "coreimage::destination": out.append("d")
      default:
        let n = kind.last.flatMap { "234".contains($0) ? $0 : nil } ?? "1"
        if kind.hasPrefix("float"), !kind.contains("x") { out.append(n) } else if kind.hasPrefix("int") || kind.hasPrefix("bool") { out += ["i", n] } else { return nil }
      }
    }
    return out
  }
  private static func isSpace(_ t: String) -> Bool { t.isEmpty || t.first!.isWhitespace || t.hasPrefix("//") || t.hasPrefix("/*") || t.hasPrefix("#") }
  private static func tokens(_ source: String) -> [String] {
    var out: [String] = []; let s = Array(source.utf8), n = s.count; var i = 0
    func letter(_ c: UInt8) -> Bool { (c | 32) >= 97 && (c | 32) <= 122 || c == 95 }
    func digit(_ c: UInt8) -> Bool { c >= 48 && c <= 57 }
    while i < n {
      let from = i, c = s[i]; i += 1
      if c == 35 { while i < n, s[i] != 10 { i += 1 } }
      else if c == 47, i < n, s[i] == 47 { while i < n, s[i] != 10 { i += 1 } }
      else if c == 47, i < n, s[i] == 42 { i += 1; while i < n, !(s[i] == 47 && s[i - 1] == 42 && i > from + 2) { i += 1 }; i = min(i + 1, n) }
      else if letter(c) { while i < n, letter(s[i]) || digit(s[i]) { i += 1 } }
      else if digit(c) || c == 46 && i < n && digit(s[i]) { while i < n, digit(s[i]) || s[i] == 46 || letter(s[i]) || (s[i] == 43 || s[i] == 45) && s[i - 1] | 32 == 101 { i += 1 } }
      else if c == 32 || c == 9 || c == 10 || c == 13 { while i < n, s[i] == 32 || s[i] == 9 || s[i] == 10 || s[i] == 13 { i += 1 } }
      out.append(String(decoding: s[from..<i], as: UTF8.self))
    }
    return out
  }
  private static let words: [String: String] = {
    var all = ["__color": "float4", "__sample": "coreimage::sample_t", "sampler": "coreimage::sampler", "__table": "", "highp": "", "mediump": "", "lowp": "", "mat2": "float2x2", "mat3": "float3x3", "mat4": "float4x4"]
    for (from, to) in [("vec", "float"), ("ivec", "int"), ("bvec", "bool")] { for n in 2...4 { all["\(from)\(n)"] = "\(to)\(n)" } }
    // Names that mean something in Metal only
    for name in ["half", "constant", "device", "thread", "threadgroup", "vertex", "fragment", "uint", "uchar", "ushort", "short", "texture", "this", "new", "class", "template", "access", "metal"] { all[name] = "ci_\(name)" }
    for kind in ["float", "half", "int", "uint", "bool"] { for n in 2...4 { all["\(kind)\(n)"] = "ci_\(kind)\(n)" } }
    return all
  }()
  private static let calls: [String: String] = {
    var all = ["mod": "ci_mod", "inversesqrt": "rsqrt", "lessThan": "ci_less", "lessThanEqual": "ci_lessEqual", "greaterThan": "ci_greater", "greaterThanEqual": "ci_greaterEqual", "equal": "ci_equal", "notEqual": "ci_notEqual", "not": "ci_not",
      "radians": "ci_radians", "degrees": "ci_degrees", "matrixCompMult": "ci_times", "dFdx": "ci_none", "dFdy": "ci_none"]
    for name in ["premultiply", "unpremultiply", "srgb_to_linear", "linear_to_srgb", "sincos", "cossin", "compare", "cos_", "sin_", "tan_", "cossin_", "sincos_"] { all[name] = "coreimage::\(name)" }
    return all
  }()
  private static let start = {
    var all = "#include <metal_stdlib>\n#include <CoreImage/CoreImage.h>\nusing namespace metal;\n"
    for name in ["coord", "extent", "origin", "size"] { all += "inline \(name == "extent" ? "float4" : "float2") ci_\(name)(coreimage::sampler s) { return s.\(name)(); }\n" }
    all += "inline float4 ci_sample(coreimage::sampler s, float2 p) { return s.sample(p); }\ninline float2 ci_transform(coreimage::sampler s, float2 p) { return p; }\n"
    all += "inline float4 ci_pixel(float4 c, float2 p) { return c; }\ninline float2 ci_transformed(float4 c, float2 p) { return p; }\n"
    for n in ["", "2", "3", "4"] {
      let f = "float\(n)", b = "bool\(n)"
      all += "inline \(f) ci_mod(\(f) a, \(f) b) { return a - b * floor(a / b); }\ninline \(f) ci_radians(\(f) a) { return a * 0.017453292519943295; }\ninline \(f) ci_degrees(\(f) a) { return a * 57.29577951308232; }\ninline \(f) ci_none(\(f) a) { return a * 0.0; }\n"
      if n.isEmpty { continue }
      all += "inline \(f) ci_mod(\(f) a, float b) { return a - b * floor(a / b); }\n"
      for (name, sign) in [("less", "<"), ("lessEqual", "<="), ("greater", ">"), ("greaterEqual", ">="), ("equal", "=="), ("notEqual", "!=")] { all += "inline \(b) ci_\(name)(\(f) a, \(f) b) { return a \(sign) b; }\n" }
      all += "inline \(b) ci_not(\(b) a) { return !a; }\n"
    }
    return all
  }()
}
