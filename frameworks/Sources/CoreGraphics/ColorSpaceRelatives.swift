import Foundation

// The same space with straight light, or with colors beyond the usual range
private func relative(_ space: CGColorSpace, linear: Bool?, extended: Bool?) -> CGColorSpace? {
  let name = (space.name as String?) ?? "", family: String
  if name.contains("P3") { family = "DisplayP3" } else if name.contains("2020") { family = "ITUR_2020" }
  else if name.contains("Gray") { family = "Gray" } else if name.contains("RGB") { family = "SRGB" } else { return nil }
  let straight = linear ?? name.contains("Linear"), wide = extended ?? name.contains("Extended")
  return CGColorSpace(name: (family == "Gray" && !straight && !wide ? "kCGColorSpaceGenericGrayGamma2_2" : "kCGColorSpace\(wide ? "Extended" : "")\(straight ? "Linear" : "")\(family)") as NSString)
}
public func CGColorSpaceCreateLinearized(_ space: CGColorSpace) -> CGColorSpace? { relative(space, linear: true, extended: nil) }
public func CGColorSpaceCreateExtended(_ space: CGColorSpace) -> CGColorSpace? { relative(space, linear: nil, extended: true) }
public func CGColorSpaceCreateExtendedLinearized(_ space: CGColorSpace) -> CGColorSpace? { relative(space, linear: true, extended: true) }
public func CGColorSpaceCreateCopyWithStandardRange(_ space: CGColorSpace) -> CGColorSpace { relative(space, linear: nil, extended: false) ?? space }
