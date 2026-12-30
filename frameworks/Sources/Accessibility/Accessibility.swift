// The names of Apple's Accessibility, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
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
open class AXBrailleMap: NSObject, @unchecked Sendable {
  open var dimensions: CGSize = .zero
  open func setHeight(_ a: Float, at: CGPoint) {  }
  open func height(at: CGPoint) -> Float { 0 }
  open func present(_ a: CGImage) {  }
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
extension AccessibilityNotification { public struct Announcement: @unchecked Sendable {
  public init(_ a: String) {  }
  public init(_ a: NSAttributedString) {  }
  public init(_ a: AttributedString) {  }
  /// Nobody listens: no screen reader runs here.
  public func post() {}
  init() {}
} }
extension AccessibilityNotification { public struct LayoutChanged: @unchecked Sendable {
  public init(_ a: Any?) {  }
  /// Nobody listens: no screen reader runs here.
  public func post() {}
  init() {}
} }
extension AccessibilityNotification { public struct ScreenChanged: @unchecked Sendable {
  public init(_ a: Any?) {  }
  /// Nobody listens: no screen reader runs here.
  public func post() {}
  init() {}
} }
extension AccessibilityNotification { public struct PageScrolled: @unchecked Sendable {
  public init(_ a: String) {  }
  public init(_ a: AttributedString) {  }
  public init(_ a: NSAttributedString) {  }
  /// Nobody listens: no screen reader runs here.
  public func post() {}
  init() {}
} }
public struct AccessibilityTechnology: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let automation = AccessibilityTechnology(rawValue: "automation")
  public static let fullKeyboardAccess = AccessibilityTechnology(rawValue: "fullKeyboardAccess")
  public static let hoverText = AccessibilityTechnology(rawValue: "hoverText")
  public static let speakScreen = AccessibilityTechnology(rawValue: "speakScreen")
  public static let switchControl = AccessibilityTechnology(rawValue: "switchControl")
  public static let voiceControl = AccessibilityTechnology(rawValue: "voiceControl")
  public static let voiceOver = AccessibilityTechnology(rawValue: "voiceOver")
  public static let zoom = AccessibilityTechnology(rawValue: "zoom")
}
open class AccessibilityRequest: NSObject, @unchecked Sendable {
  private var _technology: AccessibilityTechnology?; open var technology: AccessibilityTechnology { get { _technology ?? _missing() } set { _technology = newValue } }
  public static var current: AccessibilityRequest? { nil }
}
open class AXCustomContent: NSObject, @unchecked Sendable {
  open var label: String = ""
  open var attributedLabel: NSAttributedString = NSAttributedString(string: "")
  open var value: String = ""
  open var attributedValue: NSAttributedString = NSAttributedString(string: "")
  open var importance: AXCustomContent.Importance = .`default`
  public convenience init(attributedLabel: NSAttributedString, attributedValue: NSAttributedString) { self.init(); self.attributedLabel = attributedLabel; self.attributedValue = attributedValue }
  public convenience init(label: String, value: String) { self.init(); self.label = label; self.value = value }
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
open class AXBrailleTable: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var isEightDot: Bool = false
  private var _language: Locale.Language?; open var language: Locale.Language { get { if let it = _language { return it }; let it: Locale.Language = Locale.current.language; _language = it; return it } set { _language = newValue } }
  open var locales: Set<Locale> = []
  open var localizedName: String = ""
  open var localizedProviderName: String = ""
  open var providerIdentifier: String = ""
  public convenience init?(identifier: String) { self.init(); self.identifier = identifier }
  public static func defaultTable(for a: Locale) -> AXBrailleTable? { nil }
  public static func languageAgnosticTables() -> Set<AXBrailleTable> { [] }
  public static func supportedLocales() -> Set<Locale> { [] }
  public static func tables(for a: Locale) -> Set<AXBrailleTable> { [] }
}
open class AXBrailleTranslator: NSObject, @unchecked Sendable {
  public convenience init(brailleTable: AXBrailleTable) { self.init() }
  open func backTranslateBraille(_ a: String) -> AXBrailleTranslationResult { AXBrailleTranslationResult() }
  open func translatePrintText(_ a: String) -> AXBrailleTranslationResult { AXBrailleTranslationResult() }
}
open class AXBrailleTranslationResult: NSObject, @unchecked Sendable {
  open var resultString: String = ""
  open func inputIndex(forResultIndex: String.Index) -> String.Index? { nil }
}
open class AXMathExpressionNumber: NSObject, @unchecked Sendable {
  open var content: String = ""
  public convenience init(content: String) { self.init(); self.content = content }
}
open class AXMathExpressionIdentifier: NSObject, @unchecked Sendable {
  open var content: String = ""
  public convenience init(content: String) { self.init(); self.content = content }
}
open class AXMathExpressionOperator: NSObject, @unchecked Sendable {
  open var content: String = ""
  public convenience init(content: String) { self.init(); self.content = content }
}
open class AXMathExpressionText: NSObject, @unchecked Sendable {
  open var content: String = ""
  public convenience init(content: String) { self.init(); self.content = content }
}
open class AXMathExpressionFenced: NSObject, @unchecked Sendable {
  open var closeString: String = ""
  open var expressions: [AXMathExpression] = []
  open var openString: String = ""
  public convenience init(expressions: [AXMathExpression], open: String, close: String) { self.init(); self.expressions = expressions }
  public convenience init(expressions: [AXMathExpression], openString: String, closeString: String) { self.init(); self.expressions = expressions; self.openString = openString; self.closeString = closeString }
}
open class AXMathExpressionRow: NSObject, @unchecked Sendable {
  open var expressions: [AXMathExpression] = []
  public convenience init(expressions: [AXMathExpression]) { self.init(); self.expressions = expressions }
}
open class AXMathExpressionTable: NSObject, @unchecked Sendable {
  open var expressions: [AXMathExpression] = []
  public convenience init(expressions: [AXMathExpression]) { self.init(); self.expressions = expressions }
}
open class AXMathExpressionTableCell: NSObject, @unchecked Sendable {
  open var expressions: [AXMathExpression] = []
  public convenience init(expressions: [AXMathExpression]) { self.init(); self.expressions = expressions }
}
open class AXMathExpressionTableRow: NSObject, @unchecked Sendable {
  open var expressions: [AXMathExpression] = []
  public convenience init(expressions: [AXMathExpression]) { self.init(); self.expressions = expressions }
}
open class AXMathExpressionUnderOver: NSObject, @unchecked Sendable {
  private var _baseExpression: AXMathExpression?; open var baseExpression: AXMathExpression { get { if let it = _baseExpression { return it }; let it: AXMathExpression = AXMathExpression(); _baseExpression = it; return it } set { _baseExpression = newValue } }
  private var _overExpression: AXMathExpression?; open var overExpression: AXMathExpression { get { if let it = _overExpression { return it }; let it: AXMathExpression = AXMathExpression(); _overExpression = it; return it } set { _overExpression = newValue } }
  private var _underExpression: AXMathExpression?; open var underExpression: AXMathExpression { get { if let it = _underExpression { return it }; let it: AXMathExpression = AXMathExpression(); _underExpression = it; return it } set { _underExpression = newValue } }
  public convenience init(baseExpression: AXMathExpression, underExpression: AXMathExpression, overExpression: AXMathExpression) { self.init(); self.baseExpression = baseExpression; self.underExpression = underExpression; self.overExpression = overExpression }
}
open class AXMathExpressionSubSuperscript: NSObject, @unchecked Sendable {
  private var _baseExpression: AXMathExpression?; open var baseExpression: AXMathExpression { get { if let it = _baseExpression { return it }; let it: AXMathExpression = AXMathExpression(); _baseExpression = it; return it } set { _baseExpression = newValue } }
  open var subscriptExpressions: [AXMathExpression] = []
  open var superscriptExpressions: [AXMathExpression] = []
  public convenience init(baseExpression: [AXMathExpression], subscriptExpressions: [AXMathExpression], superscriptExpressions: [AXMathExpression]) { self.init(); self.subscriptExpressions = subscriptExpressions; self.superscriptExpressions = superscriptExpressions }
}
open class AXMathExpressionFraction: NSObject, @unchecked Sendable {
  private var _denimonatorExpression: AXMathExpression?; open var denimonatorExpression: AXMathExpression { get { if let it = _denimonatorExpression { return it }; let it: AXMathExpression = AXMathExpression(); _denimonatorExpression = it; return it } set { _denimonatorExpression = newValue } }
  private var _numeratorExpression: AXMathExpression?; open var numeratorExpression: AXMathExpression { get { if let it = _numeratorExpression { return it }; let it: AXMathExpression = AXMathExpression(); _numeratorExpression = it; return it } set { _numeratorExpression = newValue } }
  public convenience init(numeratorExpression: AXMathExpression, denimonatorExpression: AXMathExpression) { self.init(); self.numeratorExpression = numeratorExpression; self.denimonatorExpression = denimonatorExpression }
}
open class AXMathExpressionMultiscript: NSObject, @unchecked Sendable {
  private var _baseExpression: AXMathExpression?; open var baseExpression: AXMathExpression { get { if let it = _baseExpression { return it }; let it: AXMathExpression = AXMathExpression(); _baseExpression = it; return it } set { _baseExpression = newValue } }
  open var postscriptExpressions: [AXMathExpressionSubSuperscript] = []
  open var prescriptExpressions: [AXMathExpressionSubSuperscript] = []
  public convenience init(baseExpression: AXMathExpression, prescriptExpressions: [AXMathExpressionSubSuperscript], postscriptExpressions: [AXMathExpressionSubSuperscript]) { self.init(); self.baseExpression = baseExpression; self.prescriptExpressions = prescriptExpressions; self.postscriptExpressions = postscriptExpressions }
}
open class AXMathExpressionRoot: NSObject, @unchecked Sendable {
  open var radicandExpressions: [AXMathExpression] = []
  private var _rootIndexExpression: AXMathExpression?; open var rootIndexExpression: AXMathExpression { get { if let it = _rootIndexExpression { return it }; let it: AXMathExpression = AXMathExpression(); _rootIndexExpression = it; return it } set { _rootIndexExpression = newValue } }
  public convenience init(radicandExpressions: [AXMathExpression], rootIndexExpression: AXMathExpression) { self.init(); self.radicandExpressions = radicandExpressions; self.rootIndexExpression = rootIndexExpression }
}
open class AXMathExpression: NSObject, @unchecked Sendable {
}
public protocol AXMathExpressionProvider {
  func accessibilityMathExpression() -> AXMathExpression?
}
extension AXMathExpressionProvider {
  public func accessibilityMathExpression() -> AXMathExpression? { nil }
}
open class AXFeatureOverrideSession: NSObject, @unchecked Sendable {
}
open class AXFeatureOverrideSessionManager: NSObject, @unchecked Sendable {
  public static let sharedInstance: AXFeatureOverrideSessionManager = AXFeatureOverrideSessionManager()
  open func beginOverrideSession(enabling: AXFeatureOverrideSession.Options = [], disabling: AXFeatureOverrideSession.Options = []) throws -> AXFeatureOverrideSession { throw _unavailable() }
  open func end(_ a: AXFeatureOverrideSession) throws { throw _unavailable() }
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
  case appNotEntitled
  case overrideIsAlreadyActive
  case overrideNotFoundForUUID
  case undefined
} }
public func AXNameFromColor(_ a: CGColor) -> String { "" }
public let AXFeatureOverrideSessionErrorDomain: String = "AXFeatureOverrideSessionErrorDomain"
public func AXAnimatedImagesEnabled() -> Bool { false }
public func AXPrefersHeadAnchorAlternative() -> Bool { false }
public func AXPrefersHorizontalTextLayout() -> Bool { false }
