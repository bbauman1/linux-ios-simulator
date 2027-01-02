// The names of Apple's ImagePlayground, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import PencilKit
import PencilKit

func _missing<T>(_ what: String = #function) -> T { fatalError("ImagePlayground: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

@preconcurrency @MainActor open class ImagePlaygroundViewController: UIViewController {
  open weak var delegate: (any ImagePlaygroundViewController.Delegate)? = nil
  private var _selectedGenerationStyle: ImagePlaygroundStyle?; open var selectedGenerationStyle: ImagePlaygroundStyle { get { if let it = _selectedGenerationStyle { return it }; let it: ImagePlaygroundStyle = ImagePlaygroundStyle(); _selectedGenerationStyle = it; return it } set { _selectedGenerationStyle = newValue } }
  open var allowedGenerationStyles: [ImagePlaygroundStyle] = []
  open var personalizationPolicy: ImagePlaygroundPersonalizationPolicy = .automatic
  open var concepts: [ImagePlaygroundConcept] = []
  open var sourceImage: UIImage? = nil
  public static var isAvailable: Bool { false }
  private var _options: ImagePlaygroundOptions?; open var options: ImagePlaygroundOptions { get { if let it = _options { return it }; let it: ImagePlaygroundOptions = ImagePlaygroundOptions(); _options = it; return it } set { _options = newValue } }
  open func viewDidDisappear() {  }
  open func viewWillAppear() {  }
}
extension ImagePlaygroundViewController { public protocol Delegate: NSObjectProtocol {
  func imagePlaygroundViewController(_ a: ImagePlaygroundViewController, didCreateImageAt: URL)
  func imagePlaygroundViewControllerDidCancel(_ a: ImagePlaygroundViewController)
} }
extension ImagePlaygroundViewController.Delegate {
  public func imagePlaygroundViewController(_ a: ImagePlaygroundViewController, didCreateImageAt: URL) {  }
  public func imagePlaygroundViewControllerDidCancel(_ a: ImagePlaygroundViewController) {  }
}
public enum ImagePlaygroundPersonalizationPolicy: String, Sendable {
  case automatic
  case enabled
  case disabled
}
open class ImageCreator: NSObject, @unchecked Sendable {
  open var availableStyles: [ImagePlaygroundStyle] = []
}
extension ImageCreator { public struct CreatedImage: @unchecked Sendable {
  private var _cgImage: CGImage?; public var cgImage: CGImage { get { _cgImage ?? _missing() } set { _cgImage = newValue } }
  init() {}
} }
extension ImageCreator { public enum Error: Swift.Error, Sendable, CaseIterable, LocalizedError {
  case notSupported
  case unavailable
  case creationCancelled
  case faceInImageTooSmall
  case unsupportedLanguage
  case unsupportedInputImage
  case backgroundCreationForbidden
  case creationFailed
  case conceptsRequirePersonIdentity
} }
public struct ImagePlaygroundConcept: @unchecked Sendable {
  init() {}
  public static func text(_ a: String) -> ImagePlaygroundConcept { ImagePlaygroundConcept() }
  public static func extracted(from: String, title: String? = nil) -> ImagePlaygroundConcept { ImagePlaygroundConcept() }
  public static func drawing(_ a: PKDrawing) -> ImagePlaygroundConcept { ImagePlaygroundConcept() }
  public static func image(_ a: CGImage) -> ImagePlaygroundConcept { ImagePlaygroundConcept() }
  public static func image(_ a: URL) -> ImagePlaygroundConcept? { nil }
}
public struct ImagePlaygroundStyle: @unchecked Sendable, Codable, Identifiable {
  private var _which = ""
  public static var animation: ImagePlaygroundStyle { var it = ImagePlaygroundStyle(); it._which = "animation"; return it }
  public static var illustration: ImagePlaygroundStyle { var it = ImagePlaygroundStyle(); it._which = "illustration"; return it }
  public static var sketch: ImagePlaygroundStyle { var it = ImagePlaygroundStyle(); it._which = "sketch"; return it }
  public static var all: [ImagePlaygroundStyle] { [] }
  public var id: String = ""
  public static var `any`: ImagePlaygroundStyle { var it = ImagePlaygroundStyle(); it._which = "any"; return it }
  public static var emoji: ImagePlaygroundStyle { var it = ImagePlaygroundStyle(); it._which = "emoji"; return it }
  public static var externalProvider: ImagePlaygroundStyle { var it = ImagePlaygroundStyle(); it._which = "externalProvider"; return it }
  init() {}
}
public struct ImagePlaygroundOptions: @unchecked Sendable {
  public var creationStrategy: ImagePlaygroundOptions.CreationStrategy = .automatic
  public var creationVariety: ImagePlaygroundOptions.CreationVariety = .automatic
  public var personalization: ImagePlaygroundOptions.Personalization = .automatic
  private var _sizeSpecification: ImagePlaygroundOptions.SizeSpecification?; public var sizeSpecification: ImagePlaygroundOptions.SizeSpecification { get { _sizeSpecification ?? ImagePlaygroundOptions.SizeSpecification() } set { _sizeSpecification = newValue } }
  public init() {  }
}
extension ImagePlaygroundOptions { public struct SizeSpecification: @unchecked Sendable {
  init() {}
  public static func closest(to: CGSize) -> ImagePlaygroundOptions.SizeSpecification { ImagePlaygroundOptions.SizeSpecification() }
} }
extension ImagePlaygroundOptions { public enum CreationStrategy: String, Sendable, Codable {
  case automatic
  case editExisting
  case generateNew
} }
extension ImagePlaygroundOptions { public enum CreationVariety: String, Sendable {
  case automatic
  case high
  case low
} }
extension ImagePlaygroundOptions { public enum Personalization: String, Sendable {
  case automatic
  case disabled
  case enabled
} }
