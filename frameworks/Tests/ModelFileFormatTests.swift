import Foundation
import ModelIO
import simd

/// The files in Fixtures/usd and what the library that defines the format makes of them: see make.py there
@main struct ModelFileFormatTests {
  static func main() throws {
    let folder = URL(fileURLWithPath: "Fixtures/usd"), facts = try JSONSerialization.jsonObject(with: Data(contentsOf: folder.appendingPathComponent("facts.json"))) as! [String: [String: Any]], times: [Double?] = [nil, 0, 5, 12.5, 20]
    for name in ["world.usdz", "world.usda"] {
      let s = try _USDStage(url: folder.appendingPathComponent(name)); same(s.upAxis, "Z", "\(name): axis"); same(s.metersPerUnit, 0.5, "\(name): size"); same(s.codesPerSecond, 10, "\(name): speed"); same(s.defaultPrim?.name, "World", "\(name): first thing")
      for (path, fact) in facts.sorted(by: { $0.key < $1.key }) {
        guard let p = s.prim(path) else { check(false, "\(name) lacks \(path)"); continue }
        same(p.children.filter { !$0.isClass }.map(\.name), fact["children"] as? [String] ?? [], "\(name) \(path): what it holds")
        for (key, all) in fact["values"] as! [String: [Any]] {
          for (time, want) in zip(times, all) {
            let value = time.flatMap { p.properties[key]?.value(at: $0) } ?? (time == nil ? p[key] : nil), got = value.map { v in v.floats.isEmpty ? v.ints.map(Double.init) : v.floats.map(Double.init) } ?? []
            if time == nil, want is NSNull, p.properties[key]?.samples != nil { continue }  // Without a time, we give the first one.
            guard let want = want as? [Double] else { check(got.isEmpty, "\(name) \(path).\(key): has \(got.prefix(4)) instead of nothing"); continue }
            let short = got.count <= 16 ? got : [Double(got.count), got.reduce(0, +)] + stride(from: 0, to: got.count, by: max(1, got.count / 9)).map { got[$0] }
            check(short.count == want.count && zip(short, want).allSatisfy { abs($0 - $1) <= max(abs($1) * 1e-4, 2e-3) }, "\(name) \(path).\(key) at \(time ?? -1): \(short.prefix(6)), not \(want.prefix(6))")
          }
        }
        for (time, want) in zip(times.dropFirst(), fact["world"] as? [[Double]] ?? []) {
          func world(_ p: _USDPrim) -> float4x4 { p.parent == nil ? matrix_identity_float4x4 : (p.standsAlone ? matrix_identity_float4x4 : world(p.parent!)) * p.transform(at: time) }
          let m = world(p), got = (0..<16).map { Double(m[$0 / 4][$0 % 4]) }; check(zip(got, want).allSatisfy { abs($0 - $1) < 1e-3 }, "\(name) \(path) stands at \(got) at \(time!), not \(want)")
        }
      }
      let blocked = s.prim("/World/Sheet")!; check(blocked["user:gone"] == nil, "\(name): a blocked value"); same(s.prim("/World/One")?["user:words"]?.words ?? [], ["a", "b"], "\(name): words from a class")
      // The sheet as triangles
      let m = s.mesh(blocked)!; same(m.parts.map(\.name), ["left", "right"], "\(name): parts"); same(m.parts.map(\.indices.count), [24 * 12 * 6, 24 * 12 * 6], "\(name): triangles"); same(m.parts.map { $0.material ?? "" }, ["/World/Looks/Blue", "/World/Looks/Checks"], "\(name): materials")
      check(m.normals.allSatisfy { abs(simd_length($0) - 1) < 1e-3 && $0.z > 0.3 }, "\(name): normals point up"); check(m.places?.allSatisfy { all($0 .>= 0) && all($0 .<= 1) } == true, "\(name): places in the picture")
      let blue = s.material("/World/Looks/Blue")!, checks = s.material("/World/Looks/Checks")!; same(blue.number("roughness"), 0.25, "\(name): roughness"); same(blue.number("opacity"), 0.5, "\(name): opacity")
      let p = checks.picture("diffuseColor"); same(p?.wrapS, "mirror", "\(name): past the edge"); same(p?.size, [2, 3], "\(name): size of the picture"); check(abs((p?.turn ?? 0) - .pi / 2) < 1e-5, "\(name): its turn"); same(p.flatMap { _usdData(at: $0.url) }, try Data(contentsOf: folder.appendingPathComponent("check.png")), "\(name): its bytes")
    }
    // As Model I/O shows it
    let a = MDLAsset(url: folder.appendingPathComponent("world.usdz")); same(a.startTime, 0, "start"); same(a.endTime, 2, "end"); same(a.upAxis, [0, 0, 1], "axis"); same(a.count, 1, "things")
    guard let sheet = a.object(atPath: "/World/Sheet") as? MDLMesh, let mover = a.object(atPath: "/World/Mover"), let ball = a.object(atPath: "/World/Two/Ball") as? MDLMesh else { check(false, "things are missing"); finish("Model files") }
    same((sheet.submeshes as? [MDLSubmesh])?.map { $0.material?.name ?? "" }, ["Blue", "Checks"], "materials"); check(abs(ball.boundingBox.maxBounds.x - 1.25) < 1e-3, "a changed radius: \(ball.boundingBox.maxBounds)")
    let t = mover.transform; same(t?.maximumTime, 2, "its movement ends"); let m = t?.localTransform(atTime: 1) ?? matrix_identity_float4x4; check(simd_length(m.columns.3 - [10, 0, 0, 1]) < 1e-3, "it has moved after a second: \(m.columns.3)")
    check((try? _USDStage(Data("PXR-USDC".utf8), nil)) == nil, "a cut file"); check((try? _USDStage(Data("#usda 1.0\ndef \"a\" {".utf8), nil)) == nil, "text without an end"); finish("Model files")
  }
}
