@_implementationOnly import CLocalized
import Foundation
import Glibc

// Linux Foundation posts UserDefaults.didChangeNotification only when a whole domain changes. Its methods can't be replaced from outside, so this puts
// functions of our own in their places in the class's table of methods, when the library is loaded. Each does what the old one did and
// then posts, on the same thread. Linux also writes nothing to disk unless an app calls synchronize(), which apps no longer do, so changes
// are saved here a moment later. A subclass of UserDefaults that an app makes has a table of its own and stays silent.

private final class Saver: @unchecked Sendable {
  static let shared = Saver()
  private let lock = NSLock(), writing = NSLock()
  private var changed: [ObjectIdentifier: UserDefaults] = [:]
  private let queue = DispatchQueue(label: "sim.defaults")
  func add(_ defaults: UserDefaults) {
    lock.lock()
    let first = changed.isEmpty
    changed[ObjectIdentifier(defaults)] = defaults
    lock.unlock()
    if first { queue.asyncAfter(deadline: .now() + 0.1) { self.save() } }
  }
  func save() {
    writing.lock(); defer { writing.unlock() }
    lock.lock()
    let all = changed.values.map { $0 }
    changed = [:]
    lock.unlock()
    for defaults in all { defaults.synchronize() }
  }
}
/// Before the app ends, for what changed in the last moment
@_cdecl("sim_save_defaults") public func _saveDefaults() { Saver.shared.save() }

extension UserDefaults {
  @_silgen_name("$s10Foundation12UserDefaultsC3set_6forKeyyypSg_SStF") private func oldSet(_ value: Any?, forKey key: String)
  @_silgen_name("$s10Foundation12UserDefaultsC12removeObject6forKeyySS_tF") private func oldRemove(forKey key: String)
  @_silgen_name("$s10Foundation12UserDefaultsC8register8defaultsySDySSypG_tF") private func oldRegister(defaults: [String: Any])
  @_silgen_name("$s10Foundation12UserDefaultsC19setPersistentDomain_7forNameySDySSypG_SStF") private func oldSetDomain(_ domain: [String: Any], forName name: String)
  @_silgen_name("$s10Foundation12UserDefaultsC22removePersistentDomain7forNameySS_tF") private func oldRemoveDomain(forName name: String)

  /// Not for the steps inside a change of a domain, which Linux posts itself
  private func tell() { if sim_quiet(0) == 0 { NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: self) } }
  @_silgen_name("sim_defaults_set") public func _newSet(_ value: Any?, forKey key: String) { oldSet(value, forKey: key); Saver.shared.add(self); tell() }
  @_silgen_name("sim_defaults_remove") public func _newRemove(forKey key: String) { oldRemove(forKey: key); Saver.shared.add(self); tell() }
  @_silgen_name("sim_defaults_register") public func _newRegister(defaults: [String: Any]) { oldRegister(defaults: defaults); tell() }
  @_silgen_name("sim_defaults_set_domain") public func _newSetDomain(_ domain: [String: Any], forName name: String) { sim_quiet(1); oldSetDomain(domain, forName: name); sim_quiet(-1); Saver.shared.add(self) }
  @_silgen_name("sim_defaults_remove_domain") public func _newRemoveDomain(forName name: String) { sim_quiet(1); oldRemoveDomain(forName: name); sim_quiet(-1); Saver.shared.add(self) }
}

/// localized.c calls this when the library is loaded. If Foundation looks different one day, it changes nothing.
@_cdecl("sim_watch_defaults") public func _watchDefaults() {
  let pairs = [("3set_6forKeyyypSg_SStF", "set"), ("12removeObject6forKeyySS_tF", "remove"), ("8register8defaultsySDySSypG_tF", "register"),
               ("19setPersistentDomain_7forNameySDySSypG_SStF", "set_domain"), ("22removePersistentDomain7forNameySS_tF", "remove_domain")]
  let table = unsafeBitCast(UserDefaults.self as AnyClass, to: UnsafeMutableRawPointer.self)
  let size = Int(table.load(fromByteOffset: 32, as: UInt32.self)) - Int(table.load(fromByteOffset: 36, as: UInt32.self))
  guard size > 0, size < 4096 else { return }
  let slots = table.assumingMemoryBound(to: UnsafeMutableRawPointer?.self)
  for (old, new) in pairs {
    guard let from = dlsym(nil, "$s10Foundation12UserDefaultsC" + old), let to = dlsym(nil, "sim_defaults_" + new) else { continue }
    for slot in 5..<(size / 8) where slots[slot] == from { slots[slot] = to }
  }
  atexit { _saveDefaults() }
}
