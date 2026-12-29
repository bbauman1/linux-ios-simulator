import Foundation
@_implementationOnly import CLocalized

/// Takes over a C string that ICU's side allocated.
private func take(_ text: UnsafeMutablePointer<CChar>?) -> String? {
  guard let text else { return nil }
  defer { free(text) }
  return String(cString: text)
}

enum Width: Int32 { case wide, short, narrow }
extension Locale {
  func number(_ value: Double, _ skeleton: String) -> String { take(sim_number(skeleton, identifier, value)) ?? "\(value)" }
  func spelled(_ value: Double) -> String { take(sim_spelled(identifier, value)) ?? "\(value)" }
  func plural(_ value: Double) -> String { take(sim_plural(identifier, value)) ?? "other" }
  enum ListKind: Int32 { case and, or, units }
  func list(_ items: [String], _ kind: ListKind = .and, _ width: Width = .wide) -> String {
    if items.count < 2 { return items.first ?? "" }
    let copies = items.map { strdup($0)! }
    defer { copies.forEach { free($0) } }
    return take(sim_list(identifier, kind.rawValue, width.rawValue, copies.map { UnsafePointer($0) }, items.count)) ?? items.joined(separator: ", ")
  }
  func relative(_ offset: Double, _ unit: Int, named: Bool, _ width: Width) -> String {
    take(sim_relative(identifier, width.rawValue, named, offset, Int32(unit))) ?? "\(offset)"
  }
}
