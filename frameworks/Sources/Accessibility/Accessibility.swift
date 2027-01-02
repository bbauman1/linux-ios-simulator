// The names of Apple's Accessibility, as its public documentation lists them. Working.swift and Braille.swift
// hold what does something. No assistive technology runs on Linux, so the settings are those of an iPhone without any.
@_exported import Foundation
@_exported import CoreGraphics

func _missing<T>(_ what: String = #function) -> T { fatalError("Accessibility: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol AXChart {
  var accessibilityChartDescriptor: AXChartDescriptor? { get }
}
extension AXChart {
  public var accessibilityChartDescriptor: AXChartDescriptor? { nil }
}
open class AXChartDescriptor: NSObject, @unchecked Sendable {
  open var title: String? = nil
  open var attributedTitle: NSAttributedString? = nil
  open var summary: String? = nil
  private var _xAxis: (any AXDataAxisDescriptor)?; open var xAxis: any AXDataAxisDescriptor { get { _xAxis ?? _missing() } set { _xAxis = newValue } }
  open var yAxis: AXNumericDataAxisDescriptor? = nil
  open var additionalAxes: [any AXDataAxisDescriptor] = []
  open var series: [AXDataSeriesDescriptor] = []
  open var contentFrame: CGRect = .zero
  open var contentDirection: AXChartDescriptor.ContentDirection = .leftToRight
  public convenience init(title: String? = nil, summary: String? = nil, xAxis: any AXDataAxisDescriptor, yAxis: AXNumericDataAxisDescriptor? = nil, additionalAxes: [any AXDataAxisDescriptor] = [], series: [AXDataSeriesDescriptor]) { self.init(); self.title = title; self.attributedTitle = title.map { NSAttributedString(string: $0) }; self.summary = summary; self.xAxis = xAxis; self.yAxis = yAxis; self.additionalAxes = additionalAxes; self.series = series }
  public convenience init(attributedTitle: NSAttributedString? = nil, summary: String? = nil, xAxis: any AXDataAxisDescriptor, yAxis: AXNumericDataAxisDescriptor? = nil, additionalAxes: [any AXDataAxisDescriptor] = [], series: [AXDataSeriesDescriptor]) { self.init(); self.attributedTitle = attributedTitle; self.title = attributedTitle?.string; self.summary = summary; self.xAxis = xAxis; self.yAxis = yAxis; self.additionalAxes = additionalAxes; self.series = series }
}
public protocol AXDataAxisDescriptor {
  var title: String { get }
  var attributedTitle: NSAttributedString { get }
}
extension AXDataAxisDescriptor {
  public var title: String { "" }
  public var attributedTitle: NSAttributedString { NSAttributedString(string: "") }
}
open class AXDataSeriesDescriptor: NSObject, @unchecked Sendable {
  open var name: String? = nil
  open var attributedName: NSAttributedString = NSAttributedString(string: "")
  open var isContinuous: Bool = false
  open var dataPoints: [AXDataPoint] = []
  public convenience init(name: String, isContinuous: Bool, dataPoints: [AXDataPoint]) { self.init(); self.name = name; self.attributedName = NSAttributedString(string: name); self.isContinuous = isContinuous; self.dataPoints = dataPoints }
  public convenience init(attributedName: NSAttributedString, isContinuous: Bool, dataPoints: [AXDataPoint]) { self.init(); self.attributedName = attributedName; self.name = attributedName.string; self.isContinuous = isContinuous; self.dataPoints = dataPoints }
}
open class AXDataPoint: NSObject, @unchecked Sendable {
  open var xValue: AXDataPointValue, yValue: AXDataPointValue?
  open var additionalValues: [AXDataPoint.Value]
  open var label: String?, attributedLabel: NSAttributedString?
  init(_ x: AXDataPointValue, _ y: Double?, _ additional: [AXDataPoint.Value], _ label: String?) {
    (xValue, yValue, additionalValues, self.label) = (x, y.map { AXDataPointValue(number: $0) }, additional, label)
    attributedLabel = label.map { NSAttributedString(string: $0) }
  }
  public convenience init(x: String, y: Double? = nil, additionalValues: [AXDataPoint.Value] = [], label: String? = nil) { self.init(AXDataPointValue(category: x), y, additionalValues, label) }
  public convenience init(x: Double, y: Double? = nil, additionalValues: [AXDataPoint.Value] = [], label: String? = nil) { self.init(AXDataPointValue(number: x), y, additionalValues, label) }
}
open class AXDataPointValue: NSObject, @unchecked Sendable {
  open var number: Double, category: String?
  public init(number: Double) { self.number = number }
  public init(category: String) { (number, self.category) = (0, category) }
}
extension AXDataPoint { public enum Value: Sendable {
  case category(String)
  case number(Double)
} }
extension AXChartDescriptor { public enum ContentDirection: Int, Sendable {
  case leftToRight
  case rightToLeft
  case bottomToTop
  case topToBottom
  case radialClockwise
  case radialCounterClockwise
} }
open class AXCategoricalDataAxisDescriptor: NSObject, AXDataAxisDescriptor, @unchecked Sendable {
  open var title: String, attributedTitle: NSAttributedString, categoryOrder: [String]
  public init(title: String, categoryOrder: [String]) { (self.title, attributedTitle, self.categoryOrder) = (title, NSAttributedString(string: title), categoryOrder) }
  public init(attributedTitle: NSAttributedString, categoryOrder: [String]) { (title, self.attributedTitle, self.categoryOrder) = (attributedTitle.string, attributedTitle, categoryOrder) }
}
open class AXNumericDataAxisDescriptor: NSObject, AXDataAxisDescriptor, @unchecked Sendable {
  open var title: String, attributedTitle: NSAttributedString
  open var range: ClosedRange<Double>, gridlinePositions: [Double], valueDescriptionProvider: (Double) -> String
  open var scaleType: AXNumericDataAxisDescriptor.ScaleType = .linear
  public init(attributedTitle: NSAttributedString, range: ClosedRange<Double>, gridlinePositions: [Double], valueDescriptionProvider: @escaping (Double) -> String) {
    (title, self.attributedTitle, self.range, self.gridlinePositions, self.valueDescriptionProvider) = (attributedTitle.string, attributedTitle, range, gridlinePositions, valueDescriptionProvider)
  }
  public convenience init(title: String, range: ClosedRange<Double>, gridlinePositions: [Double], valueDescriptionProvider: @escaping (Double) -> String) {
    self.init(attributedTitle: NSAttributedString(string: title), range: range, gridlinePositions: gridlinePositions, valueDescriptionProvider: valueDescriptionProvider)
  }
}
extension AXNumericDataAxisDescriptor { public enum ScaleType: Int, Sendable {
  case linear
  case ln
  case log10
} }
open class AXLiveAudioGraph: NSObject, @unchecked Sendable {
  public static func start() {  }
  public static func stop() {  }
  public static func updateValue(_ a: Double) {  }
}
public protocol AXBrailleMapRenderer {
  var accessibilityBrailleMapRenderRegion: CGRect { get }
  var accessibilityBrailleMapRenderer: (AXBrailleMap) -> Void { get }
}
extension AXBrailleMapRenderer {
  public var accessibilityBrailleMapRenderRegion: CGRect { .zero }
}
public struct AXMFiHearingDevice: @unchecked Sendable {
  public static var streamingEarDidChangeNotification: NSNotification.Name { Notification.Name("streamingEarDidChangeNotification") }
  public static var pairedUUIDsDidChangeNotification: NSNotification.Name { Notification.Name("pairedUUIDsDidChangeNotification") }
  init() {}
  public static func streamingEar() -> AXMFiHearingDevice.Ear { [] }
  public static func supportsBidirectionalStreaming() -> Bool { false }
  public static func pairedDeviceIdentifiers() -> [UUID] { [] }
}
extension AXMFiHearingDevice { public struct Ear: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let both = Ear(rawValue: 1 << 0)
  public static let left = Ear(rawValue: 1 << 1)
  public static let right = Ear(rawValue: 1 << 2)
} }
public struct AccessibilitySettings: @unchecked Sendable {
  public static var animatedImagesEnabled: Bool { false }
  public static var animatedImagesEnabledDidChangeNotification: Notification.Name { Notification.Name("animatedImagesEnabledDidChangeNotification") }
  public static var prefersHorizontalTextLayout: Bool { false }
  public static var prefersHorizontalTextLayoutDidChangeNotification: Notification.Name { Notification.Name("prefersHorizontalTextLayoutDidChangeNotification") }
  public static var isAssistiveAccessEnabled: Bool { false }
  public static var prefersHeadAnchorAlternative: Bool { false }
  public static var prefersHeadAnchorAlternativeDidChangeNotification: Notification.Name { Notification.Name("prefersHeadAnchorAlternativeDidChangeNotification") }
  public static var prefersNonBlinkingTextInsertionIndicator: Bool { false }
  public static var prefersNonBlinkingTextInsertionIndicatorDidChangeNotification: NSNotification.Name { Notification.Name("prefersNonBlinkingTextInsertionIndicatorDidChangeNotification") }
  public static var applicationAccessibilityEnabledDidChangeNotification: NSNotification.Name { Notification.Name("applicationAccessibilityEnabledDidChangeNotification") }
  public static var isApplicationAccessibilityEnabled: Bool { false }
  public static var isReduceHighlightingEffectsEnabled: Bool { false }
  public static var prefersActionSliderAlternative: Bool { false }
  public static var prefersActionSliderAlternativeDidChangeNotification: NSNotification.Name { Notification.Name("prefersActionSliderAlternativeDidChangeNotification") }
  public static var reduceHighlightingEffectsEnabledDidChangeNotification: NSNotification.Name { Notification.Name("reduceHighlightingEffectsEnabledDidChangeNotification") }
  public static var showBordersEnabled: Bool { false }
  public static var showBordersEnabledStatusDidChangeNotification: NSNotification.Name { Notification.Name("showBordersEnabledStatusDidChangeNotification") }
  public init() {  }
  public static func openSettings(for a: AccessibilitySettings.Feature) async throws { throw _unavailable() }
  public static func canOpenSettings(for a: AccessibilitySettings.Feature) -> Bool { false }
}
extension AccessibilitySettings { public enum Feature: Int, Sendable {
  case personalVoiceAllowAppsToRequestToUse
  case allowAppsToAddAudioToCalls
  case assistiveTouch
  case assistiveTouchDevices
  case captionStyles
  case dwellControl
} }
extension AccessibilitySettings { public struct ApplicationAccessibilityEnabledDidChangeMessage: @unchecked Sendable {
  public init() {  }
} }
public enum AccessibilityNotification: Sendable {
}
public struct AccessibilityTechnology: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let automation = AccessibilityTechnology(rawValue: "Automation")
  public static let fullKeyboardAccess = AccessibilityTechnology(rawValue: "FullKeyboardAccess")
  public static let hoverText = AccessibilityTechnology(rawValue: "HoverText")
  public static let speakScreen = AccessibilityTechnology(rawValue: "SpeakScreen")
  public static let switchControl = AccessibilityTechnology(rawValue: "SwitchControl")
  public static let voiceControl = AccessibilityTechnology(rawValue: "VoiceControl")
  public static let voiceOver = AccessibilityTechnology(rawValue: "VoiceOver")
  public static let zoom = AccessibilityTechnology(rawValue: "Zoom")
}
open class AccessibilityRequest: NSObject, @unchecked Sendable {
  private var _technology: AccessibilityTechnology?; open var technology: AccessibilityTechnology { get { _technology ?? _missing() } set { _technology = newValue } }
  public static var current: AccessibilityRequest? { nil }
}
extension AXCustomContent { public enum Importance: UInt, Sendable {
  case `default`
  case high
} }
public protocol AXCustomContentProvider {
  var accessibilityCustomContent: [AXCustomContent]! { get }
  var accessibilityCustomContentBlock: AXCustomContentReturnBlock? { get }
}
extension AXCustomContentProvider {
  public var accessibilityCustomContent: [AXCustomContent]! { nil }
  public var accessibilityCustomContentBlock: AXCustomContentReturnBlock? { nil }
}
public typealias AXCustomContentReturnBlock = () -> [AXCustomContent]?
public protocol AXMathExpressionProvider {
  func accessibilityMathExpression() -> AXMathExpression?
}
extension AXMathExpressionProvider {
  public func accessibilityMathExpression() -> AXMathExpression? { nil }
}
extension AXFeatureOverrideSession { public struct Options: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let grayscale = Options(rawValue: 1 << 0)
  public static let invertColors = Options(rawValue: 1 << 1)
  public static let voiceControl = Options(rawValue: 1 << 2)
  public static let voiceOver = Options(rawValue: 1 << 3)
  public static let zoom = Options(rawValue: 1 << 4)
} }
public struct AXFeatureOverrideSessionError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "AXFeatureOverrideSessionErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var appNotEntitled: AXFeatureOverrideSessionError.Code { .appNotEntitled }
  public static var overrideIsAlreadyActive: AXFeatureOverrideSessionError.Code { .overrideIsAlreadyActive }
  public static var overrideNotFoundForUUID: AXFeatureOverrideSessionError.Code { .overrideNotFoundForUUID }
  public static var undefined: AXFeatureOverrideSessionError.Code { .undefined }
}
extension AXFeatureOverrideSessionError { public enum Code: Int, Sendable {
  /// `catch AXFeatureOverrideSessionError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? AXFeatureOverrideSessionError)?.code == code }
  case appNotEntitled
  case overrideIsAlreadyActive
  case overrideNotFoundForUUID
  case undefined
} }
public let AXFeatureOverrideSessionErrorDomain: String = "AXFeatureOverrideSessionErrorDomain"
public func AXAnimatedImagesEnabled() -> Bool { false }
public func AXPrefersHeadAnchorAlternative() -> Bool { false }
public func AXPrefersHorizontalTextLayout() -> Bool { false }
