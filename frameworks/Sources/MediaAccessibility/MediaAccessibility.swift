// The names of Apple's MediaAccessibility, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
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
public func MACaptionAppearanceCopyPreferredCaptioningMediaCharacteristics(_ a: MACaptionAppearanceDomain) -> Unmanaged<CFArray> { .passRetained(NSArray()) }
public func MACaptionAppearanceGetDisplayType(_ a: MACaptionAppearanceDomain) -> MACaptionAppearanceDisplayType { .forcedOnly }
public func MACaptionAppearanceSetDisplayType(_ a: MACaptionAppearanceDomain, _ b: MACaptionAppearanceDisplayType) {  }
public func MACaptionAppearanceAddSelectedLanguage(_ a: MACaptionAppearanceDomain, _ b: CFString) -> Bool { false }
public func MACaptionAppearanceCopySelectedLanguages(_ a: MACaptionAppearanceDomain) -> Unmanaged<CFArray> { .passRetained(NSArray()) }
public func MACaptionAppearanceCopyForegroundColor(_ a: MACaptionAppearanceDomain, _ b: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> Unmanaged<CGColor> { .passRetained(CGColor(red: 1, green: 1, blue: 1, alpha: 1)) }
public func MACaptionAppearanceGetForegroundOpacity(_ a: MACaptionAppearanceDomain, _ b: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> CGFloat { 1 }
public func MACaptionAppearanceGetRelativeCharacterSize(_ a: MACaptionAppearanceDomain, _ b: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> CGFloat { 1 }
public func MACaptionAppearanceGetTextEdgeStyle(_ a: MACaptionAppearanceDomain, _ b: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> MACaptionAppearanceTextEdgeStyle { .none }
public func MACaptionAppearanceCopyBackgroundColor(_ a: MACaptionAppearanceDomain, _ b: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> Unmanaged<CGColor> { .passRetained(CGColor(red: 0, green: 0, blue: 0, alpha: 1)) }
public func MACaptionAppearanceGetBackgroundOpacity(_ a: MACaptionAppearanceDomain, _ b: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> CGFloat { 1 }
public func MACaptionAppearanceCopyWindowColor(_ a: MACaptionAppearanceDomain, _ b: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> Unmanaged<CGColor> { .passRetained(CGColor(red: 1, green: 1, blue: 1, alpha: 1)) }
public func MACaptionAppearanceGetWindowOpacity(_ a: MACaptionAppearanceDomain, _ b: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> CGFloat { 0 }
public func MACaptionAppearanceGetWindowRoundedCornerRadius(_ a: MACaptionAppearanceDomain, _ b: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> CGFloat { 0 }
public func MAImageCaptioningCopyCaption(_ a: CFURL, _ b: UnsafeMutablePointer<CFError?>?) -> CFString? { nil }
public func MAImageCaptioningSetCaption(_ a: CFURL, _ b: CFString?, _ c: UnsafeMutablePointer<CFError?>?) -> Bool { false }
public func MAImageCaptioningCopyMetadataTagPath() -> CFString { "MAImageCaptioningCopyMetadataTagPath" as NSString }
nonisolated(unsafe) public let kMAAudibleMediaSettingsChangedNotification: CFString = "kMAAudibleMediaSettingsChangedNotification"
public func MAAudibleMediaCopyPreferredCharacteristics() -> Unmanaged<CFArray> { .passRetained(NSArray()) }
nonisolated(unsafe) public let MAMediaCharacteristicDescribesVideoForAccessibility: CFString = "MAMediaCharacteristicDescribesVideoForAccessibility"
nonisolated(unsafe) public let MAMediaCharacteristicDescribesMusicAndSoundForAccessibility: CFString = "MAMediaCharacteristicDescribesMusicAndSoundForAccessibility"
nonisolated(unsafe) public let MAMediaCharacteristicTranscribesSpokenDialogForAccessibility: CFString = "MAMediaCharacteristicTranscribesSpokenDialogForAccessibility"
public func MACaptionAppearanceCopyProfileIDs() -> CFArray { NSArray() }
public func MACaptionAppearanceSetActiveProfileID(_ a: CFString) {  }
public func MACaptionAppearanceCopyActiveProfileID() -> CFString { "MACaptionAppearanceCopyActiveProfileID" as NSString }
public func MACaptionAppearanceCopyProfileName(_ a: CFString) -> CFString { "MACaptionAppearanceCopyProfileName" as NSString }
public func MACaptionAppearanceExecuteBlockForProfileID(_ a: CFString, _ b: @escaping () -> Void) { b() }
public func MACaptionAppearanceIsCustomized(_ a: MACaptionAppearanceDomain) -> Bool { false }
public func MADimFlashingLightsEnabled() -> Bool { false }
nonisolated(unsafe) public let kMADimFlashingLightsChangedNotification: CFString = "kMADimFlashingLightsChangedNotification"
