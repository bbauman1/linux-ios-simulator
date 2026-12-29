// Compile this file into every Swift module that imports Foundation, next to FoundationAdditions as an implicit import.
// Linux Foundation declares these names too, but they crash or do nothing. A module's own declaration wins over imported ones,
// so with this file the working versions are found.
import Foundation
import FoundationAdditions

public typealias PersonNameComponentsFormatter = FoundationAdditions.PersonNameComponentsFormatter
public typealias NSExpression = FoundationAdditions.NSExpression
public typealias NSComparisonPredicate = FoundationAdditions.NSComparisonPredicate

@usableFromInline
func NSLocalizedString(_ key: String, tableName: String? = nil, bundle: Bundle = Bundle.main, value: String = "", comment: String) -> String {
  simulatorLocalizedString(key, tableName, bundle, value)
}
extension String {
  @usableFromInline
  static func localizedStringWithFormat(_ format: String, _ arguments: any CVarArg...) -> String { simulatorFormat(format, Locale.current, arguments) }
  @usableFromInline
  init(format: __shared String, _ arguments: any CVarArg...) { self = simulatorFormat(format, nil, arguments) }
  @usableFromInline
  init(format: __shared String, locale: __shared Locale?, _ arguments: any CVarArg...) { self = simulatorFormat(format, locale, arguments) }
  @usableFromInline
  init(format: __shared String, arguments: __shared [any CVarArg]) { self = simulatorFormat(format, nil, arguments) }
  @usableFromInline
  init(format: __shared String, locale: __shared Locale?, arguments: __shared [any CVarArg]) { self = simulatorFormat(format, locale, arguments) }
}
extension Bundle {
  @usableFromInline
  func localizedString(forKey key: String, value: String?, table: String?) -> String { simulatorLocalizedString(key, table, self, value ?? "") }
}

// Linux Foundation marks these as unavailable. Its URLSession never asks for them, so code that handles them compiles and does not run.
@usableFromInline let NSURLAuthenticationMethodServerTrust = "NSURLAuthenticationMethodServerTrust"
@usableFromInline let NSURLAuthenticationMethodClientCertificate = "NSURLAuthenticationMethodClientCertificate"
