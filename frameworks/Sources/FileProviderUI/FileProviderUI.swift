// The names of Apple's FileProviderUI, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("FileProviderUI: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

@preconcurrency @MainActor open class FPUIActionExtensionViewController: UIViewController, @unchecked Sendable {
  open func prepare(forError: any Error) {  }
}
open class FPUIActionExtensionContext: NSObject, @unchecked Sendable {
  open func completeRequest() {  }
  open func cancelRequest(withError: any Error) {  }
}
public enum FPUIExtensionErrorCode: UInt, Sendable {
  case failed = 1
  case userCancelled = 0
}
public struct FPUIActionIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public let FPUIErrorDomain: String = "com.apple.FileProviderUI"
