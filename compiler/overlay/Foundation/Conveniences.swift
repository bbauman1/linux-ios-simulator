// Functions and methods that Apple's Foundation adds for Swift.

public func NSLocalizedString(_ key: String, tableName: String? = nil, bundle: Bundle = .main, value: String = "", comment: String) -> String {
  Translations.plain(key, tableName, bundle, value)
}
extension NSLocking {
  public func withLock<R>(_ body: () throws -> R) rethrows -> R {
    lock()
    defer { unlock() }
    return try body()
  }
}
extension NSPredicate {
  public convenience init(format: String, _ arguments: any CVarArg...) { self.init(format: format, argumentArray: arguments.map { $0 as Any }) }
}

extension ProcessInfo {
  /// Seconds since the machine started.
  public var systemUptime: TimeInterval {
    var t = timespec()
    clock_gettime(CLOCK_MONOTONIC, &t)
    return TimeInterval(t.tv_sec) + TimeInterval(t.tv_nsec) / 1e9
  }
}
