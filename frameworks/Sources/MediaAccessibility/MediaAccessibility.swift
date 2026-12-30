// Caption settings are in Captions.swift. The rest are names that do nothing, or that say no.
@_exported import Foundation
@_exported import CoreGraphics
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("MediaAccessibility: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public enum MACaptionAppearanceDomain: CFIndex, Sendable {
  case `default`
  case user
  case videoConferencing
}
public enum MACaptionAppearanceDisplayType: CFIndex, Sendable {
  case forcedOnly
  case automatic
  case alwaysOn
}
public enum MACaptionAppearanceBehavior: CFIndex, Sendable {
  case useValue
  case useContentIfAvailable
}
public enum MACaptionAppearanceFontStyle: CFIndex, Sendable {
  case `default`
  case monospacedWithSerif
  case proportionalWithSerif
  case monospacedWithoutSerif
  case proportionalWithoutSerif
  case casual
  case cursive
  case smallCapital
}
public enum MACaptionAppearanceTextEdgeStyle: CFIndex, Sendable {
  case undefined
  case none
  case raised
  case depressed
  case uniform
  case dropShadow
}
open class MAFlashingLightsProcessor: NSObject, @unchecked Sendable {
}
extension MAFlashingLightsProcessor { public struct Result: @unchecked Sendable {
  public var surfaceProcessed: Bool = false
  public var intensityLevel: Float = 0
  public var mitigationLevel: Float = 0
  init() {}
} }
extension MAFlashingLightsProcessor { public struct OptionKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
open class MAMusicHapticsManager: NSObject, @unchecked Sendable {
  public static let shared: MAMusicHapticsManager = MAMusicHapticsManager()
  open var isActive: Bool = false
  public static var activeStatusDidChangeNotification: NSNotification.Name { Notification.Name("activeStatusDidChangeNotification") }
  open func checkHapticTrackAvailabilityForMedia(matchingCode: String, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
  @discardableResult open func addStatusObserver(_ a: @escaping (String, Bool) -> Void) -> (any NSCopying)? { a("", false); return nil }
  open func removeStatusObserver(_ a: any NSCopying) {  }
  @discardableResult open func checkHapticTrackAvailabilityForMedia(matchingCode: String) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in checkHapticTrackAvailabilityForMedia(matchingCode: matchingCode, completionHandler: { x in done.resume(returning: x) }) } }
}
public struct MAMusicHaptics: @unchecked Sendable {
  public static var enabledStatusDidChangeNotification: Notification.Name { Notification.Name("enabledStatusDidChangeNotification") }
  public init() {  }
}
nonisolated(unsafe) public let kMACaptionAppearanceSettingsChangedNotification: CFString = "kMACaptionAppearanceSettingsChangedNotification"
public func MACaptionAppearanceDidDisplayCaptions(_ a: CFArray) {  }
public func MAImageCaptioningCopyCaption(_ a: CFURL, _ b: UnsafeMutablePointer<CFError?>?) -> CFString? { nil }
public func MAImageCaptioningSetCaption(_ a: CFURL, _ b: CFString?, _ c: UnsafeMutablePointer<CFError?>?) -> Bool { false }
public func MAImageCaptioningCopyMetadataTagPath() -> CFString { "MAImageCaptioningCopyMetadataTagPath" as NSString }
nonisolated(unsafe) public let kMAAudibleMediaSettingsChangedNotification: CFString = "kMAAudibleMediaSettingsChangedNotification"
nonisolated(unsafe) public let MAMediaCharacteristicDescribesVideoForAccessibility: CFString = "MAMediaCharacteristicDescribesVideoForAccessibility"
nonisolated(unsafe) public let MAMediaCharacteristicDescribesMusicAndSoundForAccessibility: CFString = "MAMediaCharacteristicDescribesMusicAndSoundForAccessibility"
nonisolated(unsafe) public let MAMediaCharacteristicTranscribesSpokenDialogForAccessibility: CFString = "MAMediaCharacteristicTranscribesSpokenDialogForAccessibility"
public func MADimFlashingLightsEnabled() -> Bool { false }
nonisolated(unsafe) public let kMADimFlashingLightsChangedNotification: CFString = "kMADimFlashingLightsChangedNotification"
