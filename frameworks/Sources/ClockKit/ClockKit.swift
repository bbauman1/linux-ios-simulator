// The names of Apple's ClockKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import SwiftUI
import CoreLocation
import Intents
import Intents

func _missing<T>(_ what: String = #function) -> T { fatalError("ClockKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol CLKComplicationDataSource {
  var widgetMigrator: any CLKComplicationWidgetMigrator { get }
  func getComplicationDescriptors(handler: @escaping ([CLKComplicationDescriptor]) -> Void)
  func handleSharedComplicationDescriptors(_ a: [CLKComplicationDescriptor])
  func getLocalizableSampleTemplate(for a: CLKComplication, withHandler: @escaping (CLKComplicationTemplate?) -> Void)
  func getPrivacyBehavior(for a: CLKComplication, withHandler: @escaping (CLKComplicationPrivacyBehavior) -> Void)
  func getAlwaysOnTemplate(for a: CLKComplication, withHandler: @escaping (CLKComplicationTemplate?) -> Void)
  func getTimelineEndDate(for a: CLKComplication, withHandler: @escaping (Date?) -> Void)
  func getCurrentTimelineEntry(for a: CLKComplication, withHandler: @escaping (CLKComplicationTimelineEntry?) -> Void)
  func getTimelineEntries(for a: CLKComplication, after: Date, limit: Int, withHandler: @escaping ([CLKComplicationTimelineEntry]?) -> Void)
  func getTimelineAnimationBehavior(for a: CLKComplication, withHandler: @escaping (CLKComplicationTimelineAnimationBehavior) -> Void)
  func getSupportedTimeTravelDirections(for a: CLKComplication, withHandler: @escaping (CLKComplicationTimeTravelDirections) -> Void)
  func getTimelineStartDate(for a: CLKComplication, withHandler: @escaping (Date?) -> Void)
  func getTimelineEntries(for a: CLKComplication, before: Date, limit: Int, withHandler: @escaping ([CLKComplicationTimelineEntry]?) -> Void)
  func getNextRequestedUpdateDate(handler: @escaping (Date?) -> Void)
  func requestedUpdateDidBegin()
  func requestedUpdateBudgetExhausted()
  func getPlaceholderTemplate(for a: CLKComplication, withHandler: @escaping (CLKComplicationTemplate?) -> Void)
}
extension CLKComplicationDataSource {
  public func getComplicationDescriptors(handler: @escaping ([CLKComplicationDescriptor]) -> Void) { handler([]) }
  public func handleSharedComplicationDescriptors(_ a: [CLKComplicationDescriptor]) {  }
  public func getLocalizableSampleTemplate(for a: CLKComplication, withHandler: @escaping (CLKComplicationTemplate?) -> Void) { withHandler(nil) }
  public func getPrivacyBehavior(for a: CLKComplication, withHandler: @escaping (CLKComplicationPrivacyBehavior) -> Void) { withHandler(.showOnLockScreen) }
  public func getAlwaysOnTemplate(for a: CLKComplication, withHandler: @escaping (CLKComplicationTemplate?) -> Void) { withHandler(nil) }
  public func getTimelineEndDate(for a: CLKComplication, withHandler: @escaping (Date?) -> Void) { withHandler(nil) }
  public func getCurrentTimelineEntry(for a: CLKComplication, withHandler: @escaping (CLKComplicationTimelineEntry?) -> Void) { withHandler(nil) }
  public func getTimelineEntries(for a: CLKComplication, after: Date, limit: Int, withHandler: @escaping ([CLKComplicationTimelineEntry]?) -> Void) { withHandler(nil) }
  public func getTimelineAnimationBehavior(for a: CLKComplication, withHandler: @escaping (CLKComplicationTimelineAnimationBehavior) -> Void) { withHandler(.never) }
  public func getSupportedTimeTravelDirections(for a: CLKComplication, withHandler: @escaping (CLKComplicationTimeTravelDirections) -> Void) { withHandler([]) }
  public func getTimelineStartDate(for a: CLKComplication, withHandler: @escaping (Date?) -> Void) { withHandler(nil) }
  public func getTimelineEntries(for a: CLKComplication, before: Date, limit: Int, withHandler: @escaping ([CLKComplicationTimelineEntry]?) -> Void) { withHandler(nil) }
  public func getNextRequestedUpdateDate(handler: @escaping (Date?) -> Void) { handler(nil) }
  public func requestedUpdateDidBegin() {  }
  public func requestedUpdateBudgetExhausted() {  }
  public func getPlaceholderTemplate(for a: CLKComplication, withHandler: @escaping (CLKComplicationTemplate?) -> Void) { withHandler(nil) }
}
open class CLKComplicationStaticWidgetMigrationConfiguration: CLKComplicationWidgetMigrationConfiguration, @unchecked Sendable {
  open var kind: String = ""
  open var extensionBundleIdentifier: String = ""
  public convenience init(kind: String, extensionBundleIdentifier: String) { self.init(); self.kind = kind; self.extensionBundleIdentifier = extensionBundleIdentifier }
}
open class CLKComplicationAppIntentWidgetMigrationConfiguration: CLKComplicationWidgetMigrationConfiguration, @unchecked Sendable {
  open var kind: String = ""
  open var extensionBundleIdentifier: String = ""
  open var localizedDisplayName: String = ""
}
open class CLKComplicationIntentWidgetMigrationConfiguration: CLKComplicationWidgetMigrationConfiguration, @unchecked Sendable {
  open var kind: String = ""
  open var extensionBundleIdentifier: String = ""
  private var _intent: INIntent?; open var intent: INIntent { get { _intent ?? _missing() } set { _intent = newValue } }
  open var localizedDisplayName: String = ""
  public convenience init(kind: String, extensionBundleIdentifier: String, intent: INIntent, localizedDisplayName: String) { self.init(); self.kind = kind; self.extensionBundleIdentifier = extensionBundleIdentifier; self.intent = intent; self.localizedDisplayName = localizedDisplayName }
}
public protocol CLKComplicationWidgetMigrator {
  func getWidgetConfiguration(from: CLKComplicationDescriptor, completionHandler: @escaping (CLKComplicationWidgetMigrationConfiguration?) -> Void)
}
extension CLKComplicationWidgetMigrator {
  public func getWidgetConfiguration(from: CLKComplicationDescriptor, completionHandler: @escaping (CLKComplicationWidgetMigrationConfiguration?) -> Void) { completionHandler(nil) }
}
open class CLKComplicationWidgetMigrationConfiguration: NSObject, @unchecked Sendable {
}
public enum CLKComplicationPrivacyBehavior: UInt, Sendable {
  case showOnLockScreen
  case hideOnLockScreen
}
public enum CLKComplicationTimelineAnimationBehavior: UInt, Sendable {
  case never
  case grouped
  case always
}
public struct CLKComplicationTimeTravelDirections: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let forward = CLKComplicationTimeTravelDirections(rawValue: 1 << 0)
  public static let backward = CLKComplicationTimeTravelDirections(rawValue: 1 << 1)
}
open class CLKComplicationDescriptor: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var displayName: String = ""
  open var supportedFamilies: [CLKComplicationFamily] = []
  open var userActivity: NSUserActivity? = nil
  open var userInfo: [AnyHashable : Any]? = nil
  public convenience init(identifier: String, displayName: String, supportedFamilies: [CLKComplicationFamily]) { self.init(); self.identifier = identifier; self.displayName = displayName; self.supportedFamilies = supportedFamilies }
  public convenience init(identifier: String, displayName: String, supportedFamilies: [CLKComplicationFamily], userActivity: NSUserActivity) { self.init(); self.identifier = identifier; self.displayName = displayName; self.supportedFamilies = supportedFamilies; self.userActivity = userActivity }
  public convenience init(identifier: String, displayName: String, supportedFamilies: [CLKComplicationFamily], userInfo: [AnyHashable : Any]) { self.init(); self.identifier = identifier; self.displayName = displayName; self.supportedFamilies = supportedFamilies; self.userInfo = userInfo }
}
open class CLKWatchFaceLibrary: NSObject, @unchecked Sendable {
  public static var ErrorDomain: String { "" }
  open func addWatchFace(at: URL, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func addWatchFace(at: URL) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in addWatchFace(at: at, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
extension CLKWatchFaceLibrary { public enum ErrorCode: Int, Sendable {
  case notFileURL
  case invalidFile
  case permissionDenied
  case faceNotAvailable
  case noURL
} }
open class CLKComplicationServer: NSObject, @unchecked Sendable {
  open var activeComplications: [CLKComplication]? = nil
  open var earliestTimeTravelDate: Date = Date(timeIntervalSince1970: 0)
  open var latestTimeTravelDate: Date = Date(timeIntervalSince1970: 0)
  public static func sharedInstance() -> Self { _missing("sharedInstance") }
  open func reloadTimeline(for a: CLKComplication) {  }
  open func extendTimeline(for a: CLKComplication) {  }
  open func reloadComplicationDescriptors() {  }
}
open class CLKComplication: NSObject, @unchecked Sendable {
  open var family: CLKComplicationFamily = .circularSmall
  open var identifier: String = ""
  open var userActivity: NSUserActivity? = nil
  open var userInfo: [AnyHashable : Any]? = nil
}
open class CLKComplicationTimelineEntry: NSObject, @unchecked Sendable {
  open var date: Date = Date(timeIntervalSince1970: 0)
  private var _complicationTemplate: CLKComplicationTemplate?; open var complicationTemplate: CLKComplicationTemplate { get { if let it = _complicationTemplate { return it }; let it: CLKComplicationTemplate = CLKComplicationTemplate(); _complicationTemplate = it; return it } set { _complicationTemplate = newValue } }
  open var timelineAnimationGroup: String? = nil
  public convenience init(date: Date, complicationTemplate: CLKComplicationTemplate) { self.init(); self.date = date; self.complicationTemplate = complicationTemplate }
  public convenience init(date: Date, complicationTemplate: CLKComplicationTemplate, timelineAnimationGroup: String? = nil) { self.init(); self.date = date; self.complicationTemplate = complicationTemplate; self.timelineAnimationGroup = timelineAnimationGroup }
}
open class CLKComplicationTemplateGraphicCornerCircularView: CLKComplicationTemplate, @unchecked Sendable {
}
open class CLKComplicationTemplateGraphicCornerGaugeView: CLKComplicationTemplate, @unchecked Sendable {
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  open var leadingTextProvider: CLKTextProvider? = nil
  open var trailingTextProvider: CLKTextProvider? = nil
}
open class CLKComplicationTemplateGraphicCornerTextView: CLKComplicationTemplate, @unchecked Sendable {
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
}
open class CLKComplicationTemplateGraphicCircularView: CLKComplicationTemplate, @unchecked Sendable {
}
open class CLKComplicationTemplateGraphicCircularOpenGaugeView: CLKComplicationTemplate, @unchecked Sendable {
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  private var _centerTextProvider: CLKTextProvider?; open var centerTextProvider: CLKTextProvider { get { if let it = _centerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _centerTextProvider = it; return it } set { _centerTextProvider = newValue } }
}
open class CLKComplicationTemplateGraphicCircularClosedGaugeView: CLKComplicationTemplate, @unchecked Sendable {
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
}
open class CLKComplicationTemplateGraphicCircularStackViewText: CLKComplicationTemplate, @unchecked Sendable {
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
}
open class CLKComplicationTemplateGraphicRectangularStandardBodyView: CLKComplicationTemplate, @unchecked Sendable {
  private var _headerTextProvider: CLKTextProvider?; open var headerTextProvider: CLKTextProvider { get { if let it = _headerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _headerTextProvider = it; return it } set { _headerTextProvider = newValue } }
  private var _body1TextProvider: CLKTextProvider?; open var body1TextProvider: CLKTextProvider { get { if let it = _body1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _body1TextProvider = it; return it } set { _body1TextProvider = newValue } }
  open var body2TextProvider: CLKTextProvider? = nil
}
open class CLKComplicationTemplateGraphicRectangularTextGaugeView: CLKComplicationTemplate, @unchecked Sendable {
  private var _headerTextProvider: CLKTextProvider?; open var headerTextProvider: CLKTextProvider { get { if let it = _headerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _headerTextProvider = it; return it } set { _headerTextProvider = newValue } }
  private var _bodyTextProvider: CLKTextProvider?; open var bodyTextProvider: CLKTextProvider { get { if let it = _bodyTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _bodyTextProvider = it; return it } set { _bodyTextProvider = newValue } }
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
}
open class CLKComplicationTemplateGraphicRectangularLargeView: CLKComplicationTemplate, @unchecked Sendable {
  private var _headerTextProvider: CLKTextProvider?; open var headerTextProvider: CLKTextProvider { get { if let it = _headerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _headerTextProvider = it; return it } set { _headerTextProvider = newValue } }
}
open class CLKComplicationTemplateGraphicRectangularFullView: CLKComplicationTemplate, @unchecked Sendable {
}
open class CLKComplicationTemplateGraphicExtraLargeCircularView: CLKComplicationTemplate, @unchecked Sendable {
}
open class CLKComplicationTemplateGraphicExtraLargeCircularOpenGaugeView: CLKComplicationTemplate, @unchecked Sendable {
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  private var _centerTextProvider: CLKTextProvider?; open var centerTextProvider: CLKTextProvider { get { if let it = _centerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _centerTextProvider = it; return it } set { _centerTextProvider = newValue } }
}
open class CLKComplicationTemplateGraphicExtraLargeCircularClosedGaugeView: CLKComplicationTemplate, @unchecked Sendable {
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
}
open class CLKComplicationTemplateGraphicExtraLargeCircularStackViewText: CLKComplicationTemplate, @unchecked Sendable {
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
}
public enum ComplicationRenderingMode: Sendable {
  case fullColor
  case tinted
}
open class CLKSimpleTextProvider: CLKTextProvider, @unchecked Sendable {
  open var text: String = ""
  open var shortText: String? = nil
  public convenience init(text: String) { self.init(); self.text = text }
  public convenience init(text: String, shortText: String? = nil) { self.init(); self.text = text; self.shortText = shortText }
  public convenience init(text: String, shortText: String? = nil, accessibilityLabel: String? = nil) { self.init(); self.text = text; self.shortText = shortText }
}
open class CLKDateTextProvider: CLKTextProvider, @unchecked Sendable {
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var timeZone: TimeZone? = nil
  private var _calendarUnits: NSCalendar.Unit?; open var calendarUnits: NSCalendar.Unit { get { _calendarUnits ?? _missing() } set { _calendarUnits = newValue } }
  open var uppercase: Bool = false
  public convenience init(date: Date, units: NSCalendar.Unit) { self.init(); self.date = date }
  public convenience init(date: Date, units: NSCalendar.Unit, timeZone: TimeZone? = nil) { self.init(); self.date = date; self.timeZone = timeZone }
}
open class CLKRelativeDateTextProvider: CLKTextProvider, @unchecked Sendable {
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var relativeToDate: Date? = nil
  open var relativeDateStyle: CLKRelativeDateStyle = .natural
  private var _calendarUnits: NSCalendar.Unit?; open var calendarUnits: NSCalendar.Unit { get { _calendarUnits ?? _missing() } set { _calendarUnits = newValue } }
  public convenience init(date: Date, style: CLKRelativeDateStyle, units: NSCalendar.Unit) { self.init(); self.date = date }
  public convenience init(date: Date, relativeTo: Date? = nil, style: CLKRelativeDateStyle, units: NSCalendar.Unit) { self.init(); self.date = date }
  public convenience init(date: Date, relativeToDate: Date? = nil, style: CLKRelativeDateStyle, units: NSCalendar.Unit) { self.init(); self.date = date; self.relativeToDate = relativeToDate }
}
public enum CLKRelativeDateStyle: Int, Sendable {
  case natural
  case naturalAbbreviated
  case naturalFull
  case offset
  case offsetShort
  case timer
}
open class CLKTimeIntervalTextProvider: CLKTextProvider, @unchecked Sendable {
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var endDate: Date = Date(timeIntervalSince1970: 0)
  open var timeZone: TimeZone? = nil
  public convenience init(start: Date, end: Date) { self.init() }
  public convenience init(start: Date, end: Date, timeZone: TimeZone? = nil) { self.init(); self.timeZone = timeZone }
  public convenience init(startDate: Date, endDate: Date) { self.init(); self.startDate = startDate; self.endDate = endDate }
  public convenience init(startDate: Date, endDate: Date, timeZone: TimeZone? = nil) { self.init(); self.startDate = startDate; self.endDate = endDate; self.timeZone = timeZone }
}
open class CLKTimeTextProvider: CLKTextProvider, @unchecked Sendable {
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var timeZone: TimeZone? = nil
  public convenience init(date: Date) { self.init(); self.date = date }
  public convenience init(date: Date, timeZone: TimeZone? = nil) { self.init(); self.date = date; self.timeZone = timeZone }
}
open class CLKTextProvider: NSObject, @unchecked Sendable {
  open var tintColor: UIColor = .clear
#if !SIM_OBJC_RUNTIME // every object has it
  open var accessibilityLabel: String? = nil
#endif
  public convenience init(format: String, _ b: any CVarArg...) { self.init() }
  public static func localizableTextProvider(withStringsFileTextKey: String) -> Self { _missing("localizableTextProvider") }
  public static func localizableTextProvider(withStringsFileTextKey: String, shortTextKey: String? = nil) -> Self { _missing("localizableTextProvider") }
  public static func localizableTextProvider(withStringsFileFormatKey: String, textProviders: [CLKTextProvider]) -> Self { _missing("localizableTextProvider") }
  public static func new() -> Self { _missing("new") }
}
open class CLKImageProvider: NSObject, @unchecked Sendable {
  open var onePieceImage: UIImage = UIImage()
  open var tintColor: UIColor? = nil
  open var twoPieceImageBackground: UIImage? = nil
  open var twoPieceImageForeground: UIImage? = nil
#if !SIM_OBJC_RUNTIME // every object has it
  open var accessibilityLabel: String? = nil
#endif
  public convenience init(onePieceImage: UIImage) { self.init(); self.onePieceImage = onePieceImage }
  public convenience init(onePieceImage: UIImage, twoPieceImageBackground: UIImage? = nil, twoPieceImageForeground: UIImage? = nil) { self.init(); self.onePieceImage = onePieceImage; self.twoPieceImageBackground = twoPieceImageBackground; self.twoPieceImageForeground = twoPieceImageForeground }
  public static func new() -> Self { _missing("new") }
}
open class CLKFullColorImageProvider: NSObject, @unchecked Sendable {
  open var image: UIImage = UIImage()
  open var tintedImageProvider: CLKImageProvider? = nil
#if !SIM_OBJC_RUNTIME // every object has it
  open var accessibilityLabel: String? = nil
#endif
  public convenience init(fullColorImage: UIImage) { self.init() }
  public convenience init(fullColorImage: UIImage, tintedImageProvider: CLKImageProvider? = nil) { self.init(); self.tintedImageProvider = tintedImageProvider }
  public static func new() -> Self { _missing("new") }
}
open class CLKSimpleGaugeProvider: CLKGaugeProvider, @unchecked Sendable {
  open var fillFraction: Float = 0
  public convenience init(style: CLKGaugeProviderStyle, gaugeColor: UIColor, fillFraction: Float) { self.init(); self.fillFraction = fillFraction }
  public convenience init(style: CLKGaugeProviderStyle, gaugeColors: [UIColor]? = nil, gaugeColorLocations: [NSNumber]? = nil, fillFraction: Float) { self.init(); self.fillFraction = fillFraction }
}
open class CLKTimeIntervalGaugeProvider: CLKGaugeProvider, @unchecked Sendable {
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var endDate: Date = Date(timeIntervalSince1970: 0)
  open var startFillFraction: Float = 0
  open var endFillFraction: Float = 0
  public convenience init(style: CLKGaugeProviderStyle, gaugeColors: [UIColor]? = nil, gaugeColorLocations: [NSNumber]? = nil, start: Date, end: Date) { self.init() }
  public convenience init(style: CLKGaugeProviderStyle, gaugeColors: [UIColor]? = nil, gaugeColorLocations: [NSNumber]? = nil, start: Date, startFillFraction: Float, end: Date, endFillFraction: Float) { self.init(); self.startFillFraction = startFillFraction; self.endFillFraction = endFillFraction }
  public convenience init(style: CLKGaugeProviderStyle, gaugeColors: [UIColor]? = nil, gaugeColorLocations: [NSNumber]? = nil, startDate: Date, endDate: Date) { self.init(); self.startDate = startDate; self.endDate = endDate }
  public convenience init(style: CLKGaugeProviderStyle, gaugeColors: [UIColor]? = nil, gaugeColorLocations: [NSNumber]? = nil, startDate: Date, startFillFraction: Float, endDate: Date, endFillFraction: Float) { self.init(); self.startDate = startDate; self.startFillFraction = startFillFraction; self.endDate = endDate; self.endFillFraction = endFillFraction }
}
open class CLKGaugeProvider: NSObject, @unchecked Sendable {
  open var gaugeColors: [UIColor]? = nil
  open var gaugeColorLocations: [NSNumber]? = nil
  open var style: CLKGaugeProviderStyle = .fill
#if !SIM_OBJC_RUNTIME // every object has it
  open var accessibilityLabel: String? = nil
#endif
}
public enum CLKGaugeProviderStyle: Int, Sendable {
  case fill
  case ring
}
open class CLKComplicationTemplateCircularSmallRingImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKImageProvider?; open var imageProvider: CLKImageProvider { get { if let it = _imageProvider { return it }; let it: CLKImageProvider = CLKImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  open var ringStyle: CLKComplicationRingStyle = .closed
  open var fillFraction: Float = 0
  public convenience init(imageProvider: CLKImageProvider, fillFraction: Float, ringStyle: CLKComplicationRingStyle) { self.init(); self.imageProvider = imageProvider; self.fillFraction = fillFraction; self.ringStyle = ringStyle }
}
open class CLKComplicationTemplateCircularSmallSimpleImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKImageProvider?; open var imageProvider: CLKImageProvider { get { if let it = _imageProvider { return it }; let it: CLKImageProvider = CLKImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  public convenience init(imageProvider: CLKImageProvider) { self.init(); self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateCircularSmallStackImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _line1ImageProvider: CLKImageProvider?; open var line1ImageProvider: CLKImageProvider { get { if let it = _line1ImageProvider { return it }; let it: CLKImageProvider = CLKImageProvider(); _line1ImageProvider = it; return it } set { _line1ImageProvider = newValue } }
  private var _line2TextProvider: CLKTextProvider?; open var line2TextProvider: CLKTextProvider { get { if let it = _line2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line2TextProvider = it; return it } set { _line2TextProvider = newValue } }
  public convenience init(line1ImageProvider: CLKImageProvider, line2TextProvider: CLKTextProvider) { self.init(); self.line1ImageProvider = line1ImageProvider; self.line2TextProvider = line2TextProvider }
}
open class CLKComplicationTemplateCircularSmallRingText: CLKComplicationTemplate, @unchecked Sendable {
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
  open var ringStyle: CLKComplicationRingStyle = .closed
  open var fillFraction: Float = 0
  public convenience init(textProvider: CLKTextProvider, fillFraction: Float, ringStyle: CLKComplicationRingStyle) { self.init(); self.textProvider = textProvider; self.fillFraction = fillFraction; self.ringStyle = ringStyle }
}
open class CLKComplicationTemplateCircularSmallSimpleText: CLKComplicationTemplate, @unchecked Sendable {
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
  public convenience init(textProvider: CLKTextProvider) { self.init(); self.textProvider = textProvider }
}
open class CLKComplicationTemplateCircularSmallStackText: CLKComplicationTemplate, @unchecked Sendable {
  private var _line1TextProvider: CLKTextProvider?; open var line1TextProvider: CLKTextProvider { get { if let it = _line1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line1TextProvider = it; return it } set { _line1TextProvider = newValue } }
  private var _line2TextProvider: CLKTextProvider?; open var line2TextProvider: CLKTextProvider { get { if let it = _line2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line2TextProvider = it; return it } set { _line2TextProvider = newValue } }
  public convenience init(line1TextProvider: CLKTextProvider, line2TextProvider: CLKTextProvider) { self.init(); self.line1TextProvider = line1TextProvider; self.line2TextProvider = line2TextProvider }
}
open class CLKComplicationTemplateExtraLargeRingImage: CLKComplicationTemplate, @unchecked Sendable {
  open var fillFraction: Float = 0
  private var _imageProvider: CLKImageProvider?; open var imageProvider: CLKImageProvider { get { if let it = _imageProvider { return it }; let it: CLKImageProvider = CLKImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  open var ringStyle: CLKComplicationRingStyle = .closed
  public convenience init(imageProvider: CLKImageProvider, fillFraction: Float, ringStyle: CLKComplicationRingStyle) { self.init(); self.imageProvider = imageProvider; self.fillFraction = fillFraction; self.ringStyle = ringStyle }
}
open class CLKComplicationTemplateExtraLargeSimpleImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKImageProvider?; open var imageProvider: CLKImageProvider { get { if let it = _imageProvider { return it }; let it: CLKImageProvider = CLKImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  public convenience init(imageProvider: CLKImageProvider) { self.init(); self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateExtraLargeStackImage: CLKComplicationTemplate, @unchecked Sendable {
  open var highlightLine2: Bool = false
  private var _line1ImageProvider: CLKImageProvider?; open var line1ImageProvider: CLKImageProvider { get { if let it = _line1ImageProvider { return it }; let it: CLKImageProvider = CLKImageProvider(); _line1ImageProvider = it; return it } set { _line1ImageProvider = newValue } }
  private var _line2TextProvider: CLKTextProvider?; open var line2TextProvider: CLKTextProvider { get { if let it = _line2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line2TextProvider = it; return it } set { _line2TextProvider = newValue } }
  public convenience init(line1ImageProvider: CLKImageProvider, line2TextProvider: CLKTextProvider) { self.init(); self.line1ImageProvider = line1ImageProvider; self.line2TextProvider = line2TextProvider }
}
open class CLKComplicationTemplateExtraLargeColumnsText: CLKComplicationTemplate, @unchecked Sendable {
  open var column2Alignment: CLKComplicationColumnAlignment = .leading
  open var highlightColumn2: Bool = false
  private var _row1Column1TextProvider: CLKTextProvider?; open var row1Column1TextProvider: CLKTextProvider { get { if let it = _row1Column1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row1Column1TextProvider = it; return it } set { _row1Column1TextProvider = newValue } }
  private var _row1Column2TextProvider: CLKTextProvider?; open var row1Column2TextProvider: CLKTextProvider { get { if let it = _row1Column2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row1Column2TextProvider = it; return it } set { _row1Column2TextProvider = newValue } }
  private var _row2Column1TextProvider: CLKTextProvider?; open var row2Column1TextProvider: CLKTextProvider { get { if let it = _row2Column1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row2Column1TextProvider = it; return it } set { _row2Column1TextProvider = newValue } }
  private var _row2Column2TextProvider: CLKTextProvider?; open var row2Column2TextProvider: CLKTextProvider { get { if let it = _row2Column2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row2Column2TextProvider = it; return it } set { _row2Column2TextProvider = newValue } }
  public convenience init(row1Column1TextProvider: CLKTextProvider, row1Column2TextProvider: CLKTextProvider, row2Column1TextProvider: CLKTextProvider, row2Column2TextProvider: CLKTextProvider) { self.init(); self.row1Column1TextProvider = row1Column1TextProvider; self.row1Column2TextProvider = row1Column2TextProvider; self.row2Column1TextProvider = row2Column1TextProvider; self.row2Column2TextProvider = row2Column2TextProvider }
}
open class CLKComplicationTemplateExtraLargeRingText: CLKComplicationTemplate, @unchecked Sendable {
  open var fillFraction: Float = 0
  open var ringStyle: CLKComplicationRingStyle = .closed
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
  public convenience init(textProvider: CLKTextProvider, fillFraction: Float, ringStyle: CLKComplicationRingStyle) { self.init(); self.textProvider = textProvider; self.fillFraction = fillFraction; self.ringStyle = ringStyle }
}
open class CLKComplicationTemplateExtraLargeSimpleText: CLKComplicationTemplate, @unchecked Sendable {
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
  public convenience init(textProvider: CLKTextProvider) { self.init(); self.textProvider = textProvider }
}
open class CLKComplicationTemplateExtraLargeStackText: CLKComplicationTemplate, @unchecked Sendable {
  open var highlightLine2: Bool = false
  private var _line1TextProvider: CLKTextProvider?; open var line1TextProvider: CLKTextProvider { get { if let it = _line1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line1TextProvider = it; return it } set { _line1TextProvider = newValue } }
  private var _line2TextProvider: CLKTextProvider?; open var line2TextProvider: CLKTextProvider { get { if let it = _line2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line2TextProvider = it; return it } set { _line2TextProvider = newValue } }
  public convenience init(line1TextProvider: CLKTextProvider, line2TextProvider: CLKTextProvider) { self.init(); self.line1TextProvider = line1TextProvider; self.line2TextProvider = line2TextProvider }
}
open class CLKComplicationTemplateModularSmallRingImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKImageProvider?; open var imageProvider: CLKImageProvider { get { if let it = _imageProvider { return it }; let it: CLKImageProvider = CLKImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  open var ringStyle: CLKComplicationRingStyle = .closed
  open var fillFraction: Float = 0
  public convenience init(imageProvider: CLKImageProvider, fillFraction: Float, ringStyle: CLKComplicationRingStyle) { self.init(); self.imageProvider = imageProvider; self.fillFraction = fillFraction; self.ringStyle = ringStyle }
}
open class CLKComplicationTemplateModularSmallSimpleImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKImageProvider?; open var imageProvider: CLKImageProvider { get { if let it = _imageProvider { return it }; let it: CLKImageProvider = CLKImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  public convenience init(imageProvider: CLKImageProvider) { self.init(); self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateModularSmallStackImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _line1ImageProvider: CLKImageProvider?; open var line1ImageProvider: CLKImageProvider { get { if let it = _line1ImageProvider { return it }; let it: CLKImageProvider = CLKImageProvider(); _line1ImageProvider = it; return it } set { _line1ImageProvider = newValue } }
  private var _line2TextProvider: CLKTextProvider?; open var line2TextProvider: CLKTextProvider { get { if let it = _line2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line2TextProvider = it; return it } set { _line2TextProvider = newValue } }
  open var highlightLine2: Bool = false
  public convenience init(line1ImageProvider: CLKImageProvider, line2TextProvider: CLKTextProvider) { self.init(); self.line1ImageProvider = line1ImageProvider; self.line2TextProvider = line2TextProvider }
}
open class CLKComplicationTemplateModularSmallColumnsText: CLKComplicationTemplate, @unchecked Sendable {
  private var _row1Column1TextProvider: CLKTextProvider?; open var row1Column1TextProvider: CLKTextProvider { get { if let it = _row1Column1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row1Column1TextProvider = it; return it } set { _row1Column1TextProvider = newValue } }
  private var _row1Column2TextProvider: CLKTextProvider?; open var row1Column2TextProvider: CLKTextProvider { get { if let it = _row1Column2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row1Column2TextProvider = it; return it } set { _row1Column2TextProvider = newValue } }
  private var _row2Column1TextProvider: CLKTextProvider?; open var row2Column1TextProvider: CLKTextProvider { get { if let it = _row2Column1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row2Column1TextProvider = it; return it } set { _row2Column1TextProvider = newValue } }
  private var _row2Column2TextProvider: CLKTextProvider?; open var row2Column2TextProvider: CLKTextProvider { get { if let it = _row2Column2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row2Column2TextProvider = it; return it } set { _row2Column2TextProvider = newValue } }
  open var column2Alignment: CLKComplicationColumnAlignment = .leading
  open var highlightColumn2: Bool = false
  public convenience init(row1Column1TextProvider: CLKTextProvider, row1Column2TextProvider: CLKTextProvider, row2Column1TextProvider: CLKTextProvider, row2Column2TextProvider: CLKTextProvider) { self.init(); self.row1Column1TextProvider = row1Column1TextProvider; self.row1Column2TextProvider = row1Column2TextProvider; self.row2Column1TextProvider = row2Column1TextProvider; self.row2Column2TextProvider = row2Column2TextProvider }
}
open class CLKComplicationTemplateModularSmallRingText: CLKComplicationTemplate, @unchecked Sendable {
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
  open var ringStyle: CLKComplicationRingStyle = .closed
  open var fillFraction: Float = 0
  public convenience init(textProvider: CLKTextProvider, fillFraction: Float, ringStyle: CLKComplicationRingStyle) { self.init(); self.textProvider = textProvider; self.fillFraction = fillFraction; self.ringStyle = ringStyle }
}
open class CLKComplicationTemplateModularSmallSimpleText: CLKComplicationTemplate, @unchecked Sendable {
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
  public convenience init(textProvider: CLKTextProvider) { self.init(); self.textProvider = textProvider }
}
open class CLKComplicationTemplateModularSmallStackText: CLKComplicationTemplate, @unchecked Sendable {
  private var _line1TextProvider: CLKTextProvider?; open var line1TextProvider: CLKTextProvider { get { if let it = _line1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line1TextProvider = it; return it } set { _line1TextProvider = newValue } }
  private var _line2TextProvider: CLKTextProvider?; open var line2TextProvider: CLKTextProvider { get { if let it = _line2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line2TextProvider = it; return it } set { _line2TextProvider = newValue } }
  open var highlightLine2: Bool = false
  public convenience init(line1TextProvider: CLKTextProvider, line2TextProvider: CLKTextProvider) { self.init(); self.line1TextProvider = line1TextProvider; self.line2TextProvider = line2TextProvider }
}
open class CLKComplicationTemplateModularLargeStandardBody: CLKComplicationTemplate, @unchecked Sendable {
  open var headerImageProvider: CLKImageProvider? = nil
  private var _headerTextProvider: CLKTextProvider?; open var headerTextProvider: CLKTextProvider { get { if let it = _headerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _headerTextProvider = it; return it } set { _headerTextProvider = newValue } }
  private var _body1TextProvider: CLKTextProvider?; open var body1TextProvider: CLKTextProvider { get { if let it = _body1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _body1TextProvider = it; return it } set { _body1TextProvider = newValue } }
  open var body2TextProvider: CLKTextProvider? = nil
  public convenience init(headerTextProvider: CLKTextProvider, body1TextProvider: CLKTextProvider) { self.init(); self.headerTextProvider = headerTextProvider; self.body1TextProvider = body1TextProvider }
  public convenience init(headerTextProvider: CLKTextProvider, body1TextProvider: CLKTextProvider, body2TextProvider: CLKTextProvider? = nil) { self.init(); self.headerTextProvider = headerTextProvider; self.body1TextProvider = body1TextProvider; self.body2TextProvider = body2TextProvider }
  public convenience init(headerImageProvider: CLKImageProvider? = nil, headerTextProvider: CLKTextProvider, body1TextProvider: CLKTextProvider) { self.init(); self.headerImageProvider = headerImageProvider; self.headerTextProvider = headerTextProvider; self.body1TextProvider = body1TextProvider }
  public convenience init(headerImageProvider: CLKImageProvider? = nil, headerTextProvider: CLKTextProvider, body1TextProvider: CLKTextProvider, body2TextProvider: CLKTextProvider? = nil) { self.init(); self.headerImageProvider = headerImageProvider; self.headerTextProvider = headerTextProvider; self.body1TextProvider = body1TextProvider; self.body2TextProvider = body2TextProvider }
}
open class CLKComplicationTemplateModularLargeTallBody: CLKComplicationTemplate, @unchecked Sendable {
  private var _headerTextProvider: CLKTextProvider?; open var headerTextProvider: CLKTextProvider { get { if let it = _headerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _headerTextProvider = it; return it } set { _headerTextProvider = newValue } }
  private var _bodyTextProvider: CLKTextProvider?; open var bodyTextProvider: CLKTextProvider { get { if let it = _bodyTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _bodyTextProvider = it; return it } set { _bodyTextProvider = newValue } }
  public convenience init(headerTextProvider: CLKTextProvider, bodyTextProvider: CLKTextProvider) { self.init(); self.headerTextProvider = headerTextProvider; self.bodyTextProvider = bodyTextProvider }
}
open class CLKComplicationTemplateModularLargeColumns: CLKComplicationTemplate, @unchecked Sendable {
  open var row1ImageProvider: CLKImageProvider? = nil
  private var _row1Column1TextProvider: CLKTextProvider?; open var row1Column1TextProvider: CLKTextProvider { get { if let it = _row1Column1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row1Column1TextProvider = it; return it } set { _row1Column1TextProvider = newValue } }
  private var _row1Column2TextProvider: CLKTextProvider?; open var row1Column2TextProvider: CLKTextProvider { get { if let it = _row1Column2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row1Column2TextProvider = it; return it } set { _row1Column2TextProvider = newValue } }
  open var row2ImageProvider: CLKImageProvider? = nil
  private var _row2Column1TextProvider: CLKTextProvider?; open var row2Column1TextProvider: CLKTextProvider { get { if let it = _row2Column1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row2Column1TextProvider = it; return it } set { _row2Column1TextProvider = newValue } }
  private var _row2Column2TextProvider: CLKTextProvider?; open var row2Column2TextProvider: CLKTextProvider { get { if let it = _row2Column2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row2Column2TextProvider = it; return it } set { _row2Column2TextProvider = newValue } }
  open var row3ImageProvider: CLKImageProvider? = nil
  private var _row3Column1TextProvider: CLKTextProvider?; open var row3Column1TextProvider: CLKTextProvider { get { if let it = _row3Column1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row3Column1TextProvider = it; return it } set { _row3Column1TextProvider = newValue } }
  private var _row3Column2TextProvider: CLKTextProvider?; open var row3Column2TextProvider: CLKTextProvider { get { if let it = _row3Column2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row3Column2TextProvider = it; return it } set { _row3Column2TextProvider = newValue } }
  open var column2Alignment: CLKComplicationColumnAlignment = .leading
  public convenience init(row1Column1TextProvider: CLKTextProvider, row1Column2TextProvider: CLKTextProvider, row2Column1TextProvider: CLKTextProvider, row2Column2TextProvider: CLKTextProvider, row3Column1TextProvider: CLKTextProvider, row3Column2TextProvider: CLKTextProvider) { self.init(); self.row1Column1TextProvider = row1Column1TextProvider; self.row1Column2TextProvider = row1Column2TextProvider; self.row2Column1TextProvider = row2Column1TextProvider; self.row2Column2TextProvider = row2Column2TextProvider; self.row3Column1TextProvider = row3Column1TextProvider; self.row3Column2TextProvider = row3Column2TextProvider }
  public convenience init(row1ImageProvider: CLKImageProvider? = nil, row1Column1TextProvider: CLKTextProvider, row1Column2TextProvider: CLKTextProvider, row2ImageProvider: CLKImageProvider? = nil, row2Column1TextProvider: CLKTextProvider, row2Column2TextProvider: CLKTextProvider, row3ImageProvider: CLKImageProvider? = nil, row3Column1TextProvider: CLKTextProvider, row3Column2TextProvider: CLKTextProvider) { self.init(); self.row1ImageProvider = row1ImageProvider; self.row1Column1TextProvider = row1Column1TextProvider; self.row1Column2TextProvider = row1Column2TextProvider; self.row2ImageProvider = row2ImageProvider; self.row2Column1TextProvider = row2Column1TextProvider; self.row2Column2TextProvider = row2Column2TextProvider; self.row3ImageProvider = row3ImageProvider; self.row3Column1TextProvider = row3Column1TextProvider; self.row3Column2TextProvider = row3Column2TextProvider }
}
open class CLKComplicationTemplateModularLargeTable: CLKComplicationTemplate, @unchecked Sendable {
  open var headerImageProvider: CLKImageProvider? = nil
  private var _headerTextProvider: CLKTextProvider?; open var headerTextProvider: CLKTextProvider { get { if let it = _headerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _headerTextProvider = it; return it } set { _headerTextProvider = newValue } }
  private var _row1Column1TextProvider: CLKTextProvider?; open var row1Column1TextProvider: CLKTextProvider { get { if let it = _row1Column1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row1Column1TextProvider = it; return it } set { _row1Column1TextProvider = newValue } }
  private var _row1Column2TextProvider: CLKTextProvider?; open var row1Column2TextProvider: CLKTextProvider { get { if let it = _row1Column2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row1Column2TextProvider = it; return it } set { _row1Column2TextProvider = newValue } }
  private var _row2Column1TextProvider: CLKTextProvider?; open var row2Column1TextProvider: CLKTextProvider { get { if let it = _row2Column1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row2Column1TextProvider = it; return it } set { _row2Column1TextProvider = newValue } }
  private var _row2Column2TextProvider: CLKTextProvider?; open var row2Column2TextProvider: CLKTextProvider { get { if let it = _row2Column2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _row2Column2TextProvider = it; return it } set { _row2Column2TextProvider = newValue } }
  open var column2Alignment: CLKComplicationColumnAlignment = .leading
  public convenience init(headerTextProvider: CLKTextProvider, row1Column1TextProvider: CLKTextProvider, row1Column2TextProvider: CLKTextProvider, row2Column1TextProvider: CLKTextProvider, row2Column2TextProvider: CLKTextProvider) { self.init(); self.headerTextProvider = headerTextProvider; self.row1Column1TextProvider = row1Column1TextProvider; self.row1Column2TextProvider = row1Column2TextProvider; self.row2Column1TextProvider = row2Column1TextProvider; self.row2Column2TextProvider = row2Column2TextProvider }
  public convenience init(headerImageProvider: CLKImageProvider? = nil, headerTextProvider: CLKTextProvider, row1Column1TextProvider: CLKTextProvider, row1Column2TextProvider: CLKTextProvider, row2Column1TextProvider: CLKTextProvider, row2Column2TextProvider: CLKTextProvider) { self.init(); self.headerImageProvider = headerImageProvider; self.headerTextProvider = headerTextProvider; self.row1Column1TextProvider = row1Column1TextProvider; self.row1Column2TextProvider = row1Column2TextProvider; self.row2Column1TextProvider = row2Column1TextProvider; self.row2Column2TextProvider = row2Column2TextProvider }
}
open class CLKComplicationTemplateUtilitarianSmallFlat: CLKComplicationTemplate, @unchecked Sendable {
  open var imageProvider: CLKImageProvider? = nil
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
  public convenience init(textProvider: CLKTextProvider) { self.init(); self.textProvider = textProvider }
  public convenience init(textProvider: CLKTextProvider, imageProvider: CLKImageProvider? = nil) { self.init(); self.textProvider = textProvider; self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateUtilitarianSmallRingImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKImageProvider?; open var imageProvider: CLKImageProvider { get { if let it = _imageProvider { return it }; let it: CLKImageProvider = CLKImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  open var ringStyle: CLKComplicationRingStyle = .closed
  open var fillFraction: Float = 0
  public convenience init(imageProvider: CLKImageProvider, fillFraction: Float, ringStyle: CLKComplicationRingStyle) { self.init(); self.imageProvider = imageProvider; self.fillFraction = fillFraction; self.ringStyle = ringStyle }
}
open class CLKComplicationTemplateUtilitarianSmallRingText: CLKComplicationTemplate, @unchecked Sendable {
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
  open var ringStyle: CLKComplicationRingStyle = .closed
  open var fillFraction: Float = 0
  public convenience init(textProvider: CLKTextProvider, fillFraction: Float, ringStyle: CLKComplicationRingStyle) { self.init(); self.textProvider = textProvider; self.fillFraction = fillFraction; self.ringStyle = ringStyle }
}
open class CLKComplicationTemplateUtilitarianSmallSquare: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKImageProvider?; open var imageProvider: CLKImageProvider { get { if let it = _imageProvider { return it }; let it: CLKImageProvider = CLKImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  public convenience init(imageProvider: CLKImageProvider) { self.init(); self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateUtilitarianLargeFlat: CLKComplicationTemplate, @unchecked Sendable {
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
  open var imageProvider: CLKImageProvider? = nil
  public convenience init(textProvider: CLKTextProvider) { self.init(); self.textProvider = textProvider }
  public convenience init(textProvider: CLKTextProvider, imageProvider: CLKImageProvider? = nil) { self.init(); self.textProvider = textProvider; self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateGraphicCircularImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKFullColorImageProvider?; open var imageProvider: CLKFullColorImageProvider { get { if let it = _imageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  public convenience init(imageProvider: CLKFullColorImageProvider) { self.init(); self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateGraphicCircularStackImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _line1ImageProvider: CLKFullColorImageProvider?; open var line1ImageProvider: CLKFullColorImageProvider { get { if let it = _line1ImageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _line1ImageProvider = it; return it } set { _line1ImageProvider = newValue } }
  private var _line2TextProvider: CLKTextProvider?; open var line2TextProvider: CLKTextProvider { get { if let it = _line2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line2TextProvider = it; return it } set { _line2TextProvider = newValue } }
  public convenience init(line1ImageProvider: CLKFullColorImageProvider, line2TextProvider: CLKTextProvider) { self.init(); self.line1ImageProvider = line1ImageProvider; self.line2TextProvider = line2TextProvider }
}
open class CLKComplicationTemplateGraphicCircularStackText: CLKComplicationTemplate, @unchecked Sendable {
  private var _line1TextProvider: CLKTextProvider?; open var line1TextProvider: CLKTextProvider { get { if let it = _line1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line1TextProvider = it; return it } set { _line1TextProvider = newValue } }
  private var _line2TextProvider: CLKTextProvider?; open var line2TextProvider: CLKTextProvider { get { if let it = _line2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line2TextProvider = it; return it } set { _line2TextProvider = newValue } }
  public convenience init(line1TextProvider: CLKTextProvider, line2TextProvider: CLKTextProvider) { self.init(); self.line1TextProvider = line1TextProvider; self.line2TextProvider = line2TextProvider }
}
open class CLKComplicationTemplateGraphicCircularOpenGaugeImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _bottomImageProvider: CLKFullColorImageProvider?; open var bottomImageProvider: CLKFullColorImageProvider { get { if let it = _bottomImageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _bottomImageProvider = it; return it } set { _bottomImageProvider = newValue } }
  private var _centerTextProvider: CLKTextProvider?; open var centerTextProvider: CLKTextProvider { get { if let it = _centerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _centerTextProvider = it; return it } set { _centerTextProvider = newValue } }
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  public convenience init(gaugeProvider: CLKGaugeProvider, bottomImageProvider: CLKFullColorImageProvider, centerTextProvider: CLKTextProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.bottomImageProvider = bottomImageProvider; self.centerTextProvider = centerTextProvider }
}
open class CLKComplicationTemplateGraphicCircularOpenGaugeSimpleText: CLKComplicationTemplate, @unchecked Sendable {
  private var _centerTextProvider: CLKTextProvider?; open var centerTextProvider: CLKTextProvider { get { if let it = _centerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _centerTextProvider = it; return it } set { _centerTextProvider = newValue } }
  private var _bottomTextProvider: CLKTextProvider?; open var bottomTextProvider: CLKTextProvider { get { if let it = _bottomTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _bottomTextProvider = it; return it } set { _bottomTextProvider = newValue } }
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  public convenience init(gaugeProvider: CLKGaugeProvider, bottomTextProvider: CLKTextProvider, centerTextProvider: CLKTextProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.bottomTextProvider = bottomTextProvider; self.centerTextProvider = centerTextProvider }
}
open class CLKComplicationTemplateGraphicCircularOpenGaugeRangeText: CLKComplicationTemplate, @unchecked Sendable {
  private var _centerTextProvider: CLKTextProvider?; open var centerTextProvider: CLKTextProvider { get { if let it = _centerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _centerTextProvider = it; return it } set { _centerTextProvider = newValue } }
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  private var _leadingTextProvider: CLKTextProvider?; open var leadingTextProvider: CLKTextProvider { get { if let it = _leadingTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _leadingTextProvider = it; return it } set { _leadingTextProvider = newValue } }
  private var _trailingTextProvider: CLKTextProvider?; open var trailingTextProvider: CLKTextProvider { get { if let it = _trailingTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _trailingTextProvider = it; return it } set { _trailingTextProvider = newValue } }
  public convenience init(gaugeProvider: CLKGaugeProvider, leadingTextProvider: CLKTextProvider, trailingTextProvider: CLKTextProvider, centerTextProvider: CLKTextProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.leadingTextProvider = leadingTextProvider; self.trailingTextProvider = trailingTextProvider; self.centerTextProvider = centerTextProvider }
}
open class CLKComplicationTemplateGraphicCircularClosedGaugeImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  private var _imageProvider: CLKFullColorImageProvider?; open var imageProvider: CLKFullColorImageProvider { get { if let it = _imageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  public convenience init(gaugeProvider: CLKGaugeProvider, imageProvider: CLKFullColorImageProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateGraphicCircularClosedGaugeText: CLKComplicationTemplate, @unchecked Sendable {
  private var _centerTextProvider: CLKTextProvider?; open var centerTextProvider: CLKTextProvider { get { if let it = _centerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _centerTextProvider = it; return it } set { _centerTextProvider = newValue } }
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  public convenience init(gaugeProvider: CLKGaugeProvider, centerTextProvider: CLKTextProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.centerTextProvider = centerTextProvider }
}
open class CLKComplicationTemplateGraphicCircular: CLKComplicationTemplate, @unchecked Sendable {
}
open class CLKComplicationTemplateGraphicCornerCircularImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKFullColorImageProvider?; open var imageProvider: CLKFullColorImageProvider { get { if let it = _imageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  public convenience init(imageProvider: CLKFullColorImageProvider) { self.init(); self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateGraphicCornerStackText: CLKComplicationTemplate, @unchecked Sendable {
  private var _outerTextProvider: CLKTextProvider?; open var outerTextProvider: CLKTextProvider { get { if let it = _outerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _outerTextProvider = it; return it } set { _outerTextProvider = newValue } }
  private var _innerTextProvider: CLKTextProvider?; open var innerTextProvider: CLKTextProvider { get { if let it = _innerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _innerTextProvider = it; return it } set { _innerTextProvider = newValue } }
  public convenience init(innerTextProvider: CLKTextProvider, outerTextProvider: CLKTextProvider) { self.init(); self.innerTextProvider = innerTextProvider; self.outerTextProvider = outerTextProvider }
}
open class CLKComplicationTemplateGraphicCornerTextImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKFullColorImageProvider?; open var imageProvider: CLKFullColorImageProvider { get { if let it = _imageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
  public convenience init(textProvider: CLKTextProvider, imageProvider: CLKFullColorImageProvider) { self.init(); self.textProvider = textProvider; self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateGraphicCornerGaugeImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKFullColorImageProvider?; open var imageProvider: CLKFullColorImageProvider { get { if let it = _imageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  open var leadingTextProvider: CLKTextProvider? = nil
  open var trailingTextProvider: CLKTextProvider? = nil
  public convenience init(gaugeProvider: CLKGaugeProvider, imageProvider: CLKFullColorImageProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.imageProvider = imageProvider }
  public convenience init(gaugeProvider: CLKGaugeProvider, leadingTextProvider: CLKTextProvider? = nil, trailingTextProvider: CLKTextProvider? = nil, imageProvider: CLKFullColorImageProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.leadingTextProvider = leadingTextProvider; self.trailingTextProvider = trailingTextProvider; self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateGraphicCornerGaugeText: CLKComplicationTemplate, @unchecked Sendable {
  private var _outerTextProvider: CLKTextProvider?; open var outerTextProvider: CLKTextProvider { get { if let it = _outerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _outerTextProvider = it; return it } set { _outerTextProvider = newValue } }
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  open var leadingTextProvider: CLKTextProvider? = nil
  open var trailingTextProvider: CLKTextProvider? = nil
  public convenience init(gaugeProvider: CLKGaugeProvider, outerTextProvider: CLKTextProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.outerTextProvider = outerTextProvider }
  public convenience init(gaugeProvider: CLKGaugeProvider, leadingTextProvider: CLKTextProvider? = nil, trailingTextProvider: CLKTextProvider? = nil, outerTextProvider: CLKTextProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.leadingTextProvider = leadingTextProvider; self.trailingTextProvider = trailingTextProvider; self.outerTextProvider = outerTextProvider }
}
open class CLKComplicationTemplateGraphicRectangularStandardBody: CLKComplicationTemplate, @unchecked Sendable {
  private var _headerTextProvider: CLKTextProvider?; open var headerTextProvider: CLKTextProvider { get { if let it = _headerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _headerTextProvider = it; return it } set { _headerTextProvider = newValue } }
  open var headerImageProvider: CLKFullColorImageProvider? = nil
  private var _body1TextProvider: CLKTextProvider?; open var body1TextProvider: CLKTextProvider { get { if let it = _body1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _body1TextProvider = it; return it } set { _body1TextProvider = newValue } }
  open var body2TextProvider: CLKTextProvider? = nil
  public convenience init(headerTextProvider: CLKTextProvider, body1TextProvider: CLKTextProvider) { self.init(); self.headerTextProvider = headerTextProvider; self.body1TextProvider = body1TextProvider }
  public convenience init(headerTextProvider: CLKTextProvider, body1TextProvider: CLKTextProvider, body2TextProvider: CLKTextProvider? = nil) { self.init(); self.headerTextProvider = headerTextProvider; self.body1TextProvider = body1TextProvider; self.body2TextProvider = body2TextProvider }
  public convenience init(headerImageProvider: CLKFullColorImageProvider? = nil, headerTextProvider: CLKTextProvider, body1TextProvider: CLKTextProvider) { self.init(); self.headerImageProvider = headerImageProvider; self.headerTextProvider = headerTextProvider; self.body1TextProvider = body1TextProvider }
  public convenience init(headerImageProvider: CLKFullColorImageProvider? = nil, headerTextProvider: CLKTextProvider, body1TextProvider: CLKTextProvider, body2TextProvider: CLKTextProvider? = nil) { self.init(); self.headerImageProvider = headerImageProvider; self.headerTextProvider = headerTextProvider; self.body1TextProvider = body1TextProvider; self.body2TextProvider = body2TextProvider }
}
open class CLKComplicationTemplateGraphicRectangularTextGauge: CLKComplicationTemplate, @unchecked Sendable {
  private var _headerTextProvider: CLKTextProvider?; open var headerTextProvider: CLKTextProvider { get { if let it = _headerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _headerTextProvider = it; return it } set { _headerTextProvider = newValue } }
  open var headerImageProvider: CLKFullColorImageProvider? = nil
  private var _body1TextProvider: CLKTextProvider?; open var body1TextProvider: CLKTextProvider { get { if let it = _body1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _body1TextProvider = it; return it } set { _body1TextProvider = newValue } }
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  public convenience init(headerTextProvider: CLKTextProvider, body1TextProvider: CLKTextProvider, gaugeProvider: CLKGaugeProvider) { self.init(); self.headerTextProvider = headerTextProvider; self.body1TextProvider = body1TextProvider; self.gaugeProvider = gaugeProvider }
  public convenience init(headerImageProvider: CLKFullColorImageProvider? = nil, headerTextProvider: CLKTextProvider, body1TextProvider: CLKTextProvider, gaugeProvider: CLKGaugeProvider) { self.init(); self.headerImageProvider = headerImageProvider; self.headerTextProvider = headerTextProvider; self.body1TextProvider = body1TextProvider; self.gaugeProvider = gaugeProvider }
}
open class CLKComplicationTemplateGraphicRectangularLargeImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _textProvider: CLKTextProvider?; open var textProvider: CLKTextProvider { get { if let it = _textProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _textProvider = it; return it } set { _textProvider = newValue } }
  private var _imageProvider: CLKFullColorImageProvider?; open var imageProvider: CLKFullColorImageProvider { get { if let it = _imageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  public convenience init(textProvider: CLKTextProvider, imageProvider: CLKFullColorImageProvider) { self.init(); self.textProvider = textProvider; self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateGraphicRectangularFullImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKFullColorImageProvider?; open var imageProvider: CLKFullColorImageProvider { get { if let it = _imageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  public convenience init(imageProvider: CLKFullColorImageProvider) { self.init(); self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateGraphicExtraLargeCircularImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _imageProvider: CLKFullColorImageProvider?; open var imageProvider: CLKFullColorImageProvider { get { if let it = _imageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  public convenience init(imageProvider: CLKFullColorImageProvider) { self.init(); self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateGraphicExtraLargeCircularStackImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _line1ImageProvider: CLKFullColorImageProvider?; open var line1ImageProvider: CLKFullColorImageProvider { get { if let it = _line1ImageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _line1ImageProvider = it; return it } set { _line1ImageProvider = newValue } }
  private var _line2TextProvider: CLKTextProvider?; open var line2TextProvider: CLKTextProvider { get { if let it = _line2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line2TextProvider = it; return it } set { _line2TextProvider = newValue } }
  public convenience init(line1ImageProvider: CLKFullColorImageProvider, line2TextProvider: CLKTextProvider) { self.init(); self.line1ImageProvider = line1ImageProvider; self.line2TextProvider = line2TextProvider }
}
open class CLKComplicationTemplateGraphicExtraLargeCircularStackText: CLKComplicationTemplate, @unchecked Sendable {
  private var _line1TextProvider: CLKTextProvider?; open var line1TextProvider: CLKTextProvider { get { if let it = _line1TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line1TextProvider = it; return it } set { _line1TextProvider = newValue } }
  private var _line2TextProvider: CLKTextProvider?; open var line2TextProvider: CLKTextProvider { get { if let it = _line2TextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _line2TextProvider = it; return it } set { _line2TextProvider = newValue } }
  public convenience init(line1TextProvider: CLKTextProvider, line2TextProvider: CLKTextProvider) { self.init(); self.line1TextProvider = line1TextProvider; self.line2TextProvider = line2TextProvider }
}
open class CLKComplicationTemplateGraphicExtraLargeCircularOpenGaugeImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _bottomImageProvider: CLKFullColorImageProvider?; open var bottomImageProvider: CLKFullColorImageProvider { get { if let it = _bottomImageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _bottomImageProvider = it; return it } set { _bottomImageProvider = newValue } }
  private var _centerTextProvider: CLKTextProvider?; open var centerTextProvider: CLKTextProvider { get { if let it = _centerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _centerTextProvider = it; return it } set { _centerTextProvider = newValue } }
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  public convenience init(gaugeProvider: CLKGaugeProvider, bottomImageProvider: CLKFullColorImageProvider, centerTextProvider: CLKTextProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.bottomImageProvider = bottomImageProvider; self.centerTextProvider = centerTextProvider }
}
open class CLKComplicationTemplateGraphicExtraLargeCircularOpenGaugeSimpleText: CLKComplicationTemplate, @unchecked Sendable {
  private var _bottomTextProvider: CLKTextProvider?; open var bottomTextProvider: CLKTextProvider { get { if let it = _bottomTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _bottomTextProvider = it; return it } set { _bottomTextProvider = newValue } }
  private var _centerTextProvider: CLKTextProvider?; open var centerTextProvider: CLKTextProvider { get { if let it = _centerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _centerTextProvider = it; return it } set { _centerTextProvider = newValue } }
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  public convenience init(gaugeProvider: CLKGaugeProvider, bottomTextProvider: CLKTextProvider, centerTextProvider: CLKTextProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.bottomTextProvider = bottomTextProvider; self.centerTextProvider = centerTextProvider }
}
open class CLKComplicationTemplateGraphicExtraLargeCircularOpenGaugeRangeText: CLKComplicationTemplate, @unchecked Sendable {
  private var _centerTextProvider: CLKTextProvider?; open var centerTextProvider: CLKTextProvider { get { if let it = _centerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _centerTextProvider = it; return it } set { _centerTextProvider = newValue } }
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  private var _leadingTextProvider: CLKTextProvider?; open var leadingTextProvider: CLKTextProvider { get { if let it = _leadingTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _leadingTextProvider = it; return it } set { _leadingTextProvider = newValue } }
  private var _trailingTextProvider: CLKTextProvider?; open var trailingTextProvider: CLKTextProvider { get { if let it = _trailingTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _trailingTextProvider = it; return it } set { _trailingTextProvider = newValue } }
  public convenience init(gaugeProvider: CLKGaugeProvider, leadingTextProvider: CLKTextProvider, trailingTextProvider: CLKTextProvider, centerTextProvider: CLKTextProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.leadingTextProvider = leadingTextProvider; self.trailingTextProvider = trailingTextProvider; self.centerTextProvider = centerTextProvider }
}
open class CLKComplicationTemplateGraphicExtraLargeCircularClosedGaugeImage: CLKComplicationTemplate, @unchecked Sendable {
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  private var _imageProvider: CLKFullColorImageProvider?; open var imageProvider: CLKFullColorImageProvider { get { if let it = _imageProvider { return it }; let it: CLKFullColorImageProvider = CLKFullColorImageProvider(); _imageProvider = it; return it } set { _imageProvider = newValue } }
  public convenience init(gaugeProvider: CLKGaugeProvider, imageProvider: CLKFullColorImageProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.imageProvider = imageProvider }
}
open class CLKComplicationTemplateGraphicExtraLargeCircularClosedGaugeText: CLKComplicationTemplate, @unchecked Sendable {
  private var _centerTextProvider: CLKTextProvider?; open var centerTextProvider: CLKTextProvider { get { if let it = _centerTextProvider { return it }; let it: CLKTextProvider = CLKTextProvider(); _centerTextProvider = it; return it } set { _centerTextProvider = newValue } }
  private var _gaugeProvider: CLKGaugeProvider?; open var gaugeProvider: CLKGaugeProvider { get { if let it = _gaugeProvider { return it }; let it: CLKGaugeProvider = CLKGaugeProvider(); _gaugeProvider = it; return it } set { _gaugeProvider = newValue } }
  public convenience init(gaugeProvider: CLKGaugeProvider, centerTextProvider: CLKTextProvider) { self.init(); self.gaugeProvider = gaugeProvider; self.centerTextProvider = centerTextProvider }
}
open class CLKComplicationTemplateGraphicExtraLargeCircular: CLKComplicationTemplate, @unchecked Sendable {
}
open class CLKComplicationTemplateGraphicBezelCircularText: CLKComplicationTemplate, @unchecked Sendable {
  private var _circularTemplate: CLKComplicationTemplateGraphicCircular?; open var circularTemplate: CLKComplicationTemplateGraphicCircular { get { if let it = _circularTemplate { return it }; let it: CLKComplicationTemplateGraphicCircular = CLKComplicationTemplateGraphicCircular(); _circularTemplate = it; return it } set { _circularTemplate = newValue } }
  open var textProvider: CLKTextProvider? = nil
  public convenience init(circularTemplate: CLKComplicationTemplateGraphicCircular) { self.init(); self.circularTemplate = circularTemplate }
  public convenience init(circularTemplate: CLKComplicationTemplateGraphicCircular, textProvider: CLKTextProvider? = nil) { self.init(); self.circularTemplate = circularTemplate; self.textProvider = textProvider }
}
open class CLKComplicationTemplate: NSObject, @unchecked Sendable {
  open var tintColor: UIColor? = nil
  open func previewContext(faceColor: CLKComplicationTemplate.PreviewFaceColor) -> some View { EmptyView() }
  public static func new() -> Self { _missing("new") }
}
extension CLKComplicationTemplate { public struct PreviewFaceColor: @unchecked Sendable {
  private var _which = ""
  public static var allColors: [CLKComplicationTemplate.PreviewFaceColor] { [] }
  public static var multicolor: CLKComplicationTemplate.PreviewFaceColor { var it = PreviewFaceColor(); it._which = "multicolor"; return it }
  public static var pink: CLKComplicationTemplate.PreviewFaceColor { var it = PreviewFaceColor(); it._which = "pink"; return it }
  public static var red: CLKComplicationTemplate.PreviewFaceColor { var it = PreviewFaceColor(); it._which = "red"; return it }
  public static var orange: CLKComplicationTemplate.PreviewFaceColor { var it = PreviewFaceColor(); it._which = "orange"; return it }
  public static var yellow: CLKComplicationTemplate.PreviewFaceColor { var it = PreviewFaceColor(); it._which = "yellow"; return it }
  public static var green: CLKComplicationTemplate.PreviewFaceColor { var it = PreviewFaceColor(); it._which = "green"; return it }
  public static var blue: CLKComplicationTemplate.PreviewFaceColor { var it = PreviewFaceColor(); it._which = "blue"; return it }
  public static var purple: CLKComplicationTemplate.PreviewFaceColor { var it = PreviewFaceColor(); it._which = "purple"; return it }
  init() {}
} }
public enum CLKComplicationColumnAlignment: Int, Sendable {
  case leading
  case trailing
  public static var left: CLKComplicationColumnAlignment { .leading }
  public static var right: CLKComplicationColumnAlignment { .leading }
}
public enum CLKComplicationRingStyle: Int, Sendable {
  case closed
  case open
}
public enum CLKComplicationFamily: Int, Sendable {
  case circularSmall
  case extraLarge
  case modularSmall
  case modularLarge
  case utilitarianSmall
  case utilitarianSmallFlat
  case utilitarianLarge
  case graphicCorner
  case graphicCircular
  case graphicBezel
  case graphicRectangular
  case graphicExtraLarge
}
public let CLKLaunchedTimelineEntryDateKey: String = "CLKLaunchedTimelineEntryDateKey"
public let CLKLaunchedComplicationIdentifierKey: String = "CLKLaunchedComplicationIdentifierKey"
public let CLKDefaultComplicationIdentifier: String = "CLKDefaultComplicationIdentifier"
public let CLKSimpleGaugeProviderFillFractionEmpty: Float = 0
