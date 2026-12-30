// What the color spaces of uikit/src/CGBitmap.m need for the shared Spaces.swift: numbers of their own, and the way from them to sRGB.
import CoreGraphics
import Foundation

private final class More: NSObject, @unchecked Sendable {
  let custom: SpaceDefinition?, icc: [UInt8]?
  init(_ custom: SpaceDefinition?, _ icc: [UInt8]?) { self.custom = custom; self.icc = icc }
}
private let wide: SpaceDefinition = { var d = SpaceDefinition.srgb; d.isExtended = true; return d }()
private func make(_ model: CGColorSpaceModel, _ name: String?, _ definition: SpaceDefinition?, _ more: More?) -> CGColorSpace {
  let count = model == .monochrome ? 1 : model == .cmyk ? 4 : 3
  return SIMColorSpaceCreate(model, count, name, more) { k, out in
    out[3] = k[count]
    if model == .cmyk { for i in 0..<3 { out[i] = (1 - k[i]) * (1 - k[3]) }; return }
    if model == .monochrome {
      let gray = definition.map { CGFloat(SpaceDefinition.Curve.srgb.value($0.curves[0].light(Double(k[0])))) } ?? k[0]
      for i in 0..<3 { out[i] = gray }; return
    }
    let numbers = (0..<3).map { Double(k[$0]) }, colors = definition.map { wide.values($0.xyz(numbers)) } ?? numbers
    for i in 0..<3 { out[i] = CGFloat(colors[i]) }
  }
}
public func CGColorSpaceCreateDeviceCMYK() -> CGColorSpace { make(.cmyk, nil, nil, nil) }
/// The named spaces that CGColorSpaceCreateWithName doesn't know
func _simSpace(_ name: String) -> CGColorSpace? {
  let prefix = "kCGColorSpace"; guard name.hasPrefix(prefix) else { return nil }
  if name.contains("CMYK") { return make(.cmyk, name, nil, nil) }
  guard let d = SpaceDefinition.named[String(name.dropFirst(prefix.count))] else { return name.contains("Gray") ? make(.monochrome, name, nil, nil) : nil }
  switch d.kind {
  case .rgb: return make(.rgb, name, d, nil)
  case .gray: return make(.monochrome, name, d, nil)
  case .xyz: return make(.xyz, name, d, nil)
  case .lab: return make(.lab, name, d, nil)
  }
}
extension CGColorSpace {
  private var more: More? { SIMColorSpaceGetMore(self) as? More }
  var custom: SpaceDefinition? { more?.custom }
  var icc: [UInt8]? { more?.icc }
  var identifier: String { CGColorSpaceGetName(self) ?? "" }
  var definition: SpaceDefinition? { custom ?? (identifier.isEmpty ? model == .rgb ? .srgb : nil : SpaceDefinition.named[String(identifier.dropFirst("kCGColorSpace".count))]) }
  public var isWideGamutRGB: Bool { identifier.contains("P3") || identifier.contains("2020") }
}
extension _CGColorSpaceMaking where Self: CGColorSpace {
  init(_ model: CGColorSpaceModel, _ custom: SpaceDefinition?, icc: [UInt8]? = nil) { self = unsafeDowncast(make(model, nil, custom, More(custom, icc)), to: Self.self) }
}
