// What the color spaces of uikit/src/CGBitmap.m need for the shared Spaces.swift: numbers of their own, and the way from them to sRGB.
import CoreGraphics
import Foundation

private final class More: NSObject, @unchecked Sendable {
  let custom: SpaceDefinition?, icc: [UInt8]?
  init(_ custom: SpaceDefinition?, _ icc: [UInt8]?) { self.custom = custom; self.icc = icc }
  override func isEqual(_ other: Any?) -> Bool { (other as? More).map { $0.custom == custom && $0.icc == icc } ?? false }
  override var hash: Int { icc?.count ?? 0 }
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
/// For CGColorSpaceCreateWithICCData in uikit/src/CGBitmap.m
@_cdecl("SIMColorSpaceFromProfile") public func _simSpaceFromProfile(_ bytes: UnsafeRawPointer, _ count: Int) -> UnsafeMutableRawPointer? {
  CGColorSpace(profile: [UInt8](UnsafeRawBufferPointer(start: bytes, count: count))).map { Unmanaged.passRetained($0).toOpaque() }
}
/// For CGColorSpaceCopyICCData in objc-frameworks/src/media/CoreGraphics.m
@_cdecl("SIMColorSpaceCopyProfile") public func _simCopyProfile(_ space: UnsafeRawPointer) -> UnsafeMutableRawPointer? {
  (Unmanaged<CGColorSpace>.fromOpaque(space).takeUnretainedValue().copyICCData() as NSData?).map { Unmanaged.passRetained($0).toOpaque() }
}
extension CGColor {
  /// As in frameworks/Sources/CoreGraphics/Color.swift. Nil only for patterns.
  func _converted(to target: CGColorSpace) -> CGColor? {
    guard let space = colorSpace, let values = components else { return nil }
    if target == space { return self }
    guard target.model != .pattern, space.model != .pattern else { return nil }
    func made(_ numbers: [CGFloat]) -> CGColor? { CGColor(colorSpace: target, components: numbers) }
    let plain = SpaceDefinition.srgb, c = _simComponents.enumerated().map { CGFloat($0 < 3 ? min(max($1, 0), 1) : $1) }
    if target.model == .cmyk { let most = max(c[0], c[1], c[2]); return made(most == 0 ? [0, 0, 0, 1, c[3]] : c[0..<3].map { 1 - $0 / most } + [1 - most, c[3]]) }
    if target.model == .monochrome, target.definition == nil { return made([c[0] * 0.2126 + c[1] * 0.7152 + c[2] * 0.0722, c[3]]) }
    guard let to = target.definition, to.kind != plain.kind || to.curves != plain.curves || to.toXYZ != plain.toXYZ || to.isExtended else { return made(c) }
    // Straight from the first space, so that colors which sRGB can't show stay what they are.
    let from = space.model == .rgb || space.model == .lab || space.model == .XYZ ? space.definition : nil
    let xyz = from?.xyz(values.map(Double.init)) ?? plain.xyz(c.map(Double.init))
    return made(to.values(xyz).map { CGFloat($0) } + [c[3]])
  }
}
