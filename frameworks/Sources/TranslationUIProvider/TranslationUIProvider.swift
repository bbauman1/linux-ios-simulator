// The names of Apple's TranslationUIProvider, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("TranslationUIProvider: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol TranslationUIProviderContext {
  var allowsReplacement: Bool { get }
  var inputText: AttributedString? { get }
  func expandSheet()
  func finish(translation: AttributedString?)
}
extension TranslationUIProviderContext {
  public var allowsReplacement: Bool { false }
  public var inputText: AttributedString? { nil }
  public func expandSheet() {  }
  public func finish(translation: AttributedString?) {  }
}
public protocol TranslationUIProviderExtension {
  associatedtype Body
  var body: Self.Body { get }
}
public protocol TranslationUIProviderExtensionScene {
}
public struct TranslationProviderUIExtensionConfiguration: @unchecked Sendable {
  public init(_ a: any TranslationUIProviderExtension) {  }
  init() {}
}
public struct TranslationUIProviderSelectedTextScene: @unchecked Sendable {
  init() {}
}
