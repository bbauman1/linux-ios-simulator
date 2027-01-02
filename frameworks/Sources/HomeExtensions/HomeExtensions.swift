// The names of Apple's HomeExtensions, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import SwiftUI
import AppIntents
import HomeKit

func _missing<T>(_ what: String = #function) -> T { fatalError("HomeExtensions: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol HomeExtension {
  var body: Self.Content { get }
  associatedtype Content
  static func main() throws
}
extension HomeExtension {
  public static func main() throws { throw _unavailable() }
}
open class HomeContext: NSObject, @unchecked Sendable {
  open var accessory: HMAccessory? = nil
  open var home: HMHome? = nil
  private var _navigator: HomeNavigator?; open var navigator: HomeNavigator { get { if let it = _navigator { return it }; let it: HomeNavigator = HomeNavigator(); _navigator = it; return it } set { _navigator = newValue } }
  open var metadata: [String : String] = [:]
  open func dismiss() async {  }
  open func reportConfigurationComplete() async {  }
}
extension HomeContext { public enum MetadataKey: Sendable {
  public static var accessoryErrorCode: String { "" }
  public static var accessoryErrorDetails: String { "" }
  public static var helpGuideContentId: String { "" }
} }
open class HomeNavigator: NSObject, @unchecked Sendable {
  open func push(_ a: some Hashable, title: String? = nil) {  }
}
public protocol HomeAccessorySettingsProvider {
  func settings(context: Self.Context, for b: HMAccessory) async throws -> Self.Container
  func settingsDidChange(changes: [String : Any], context: Self.Context, for c: HMAccessory) async throws
  associatedtype Container
  associatedtype Context
}
extension HomeAccessorySettingsProvider {
  public func settings(context: Self.Context, for b: HMAccessory) async throws -> Self.Container { throw _unavailable() }
  public func settingsDidChange(changes: [String : Any], context: Self.Context, for c: HMAccessory) async throws { throw _unavailable() }
}
public protocol HomeAccessorySettingsContainer {
  var availableSettings: [any HomeAccessorySetting] { get }
}
extension HomeAccessorySettingsContainer {
  public var availableSettings: [any HomeAccessorySetting] { [] }
}
public protocol HomeAccessorySettingsContext {
}
public struct HomeAccessorySettings: HomeContent, @unchecked Sendable {
  public init<Provider: HomeAccessorySettingsProvider>(context: @escaping () -> Provider.Context, provider: @escaping () -> Provider, filter: @escaping HomeAccessoryConfiguration.SupportsAccessory) {  }
  init() {}
}
public struct HomeAccessoryConfiguration: HomeContent, @unchecked Sendable {
  /// Which accessories it is for
  public typealias SupportsAccessory = @Sendable (HMAccessory) -> Bool
  public init(id: HomeContentID, @ViewBuilder content: @escaping () -> some View, filter: @escaping HomeAccessoryConfiguration.SupportsAccessory) {  }
  init() {}
  public func hidesNavigationTitleInLandscape(_ a: Bool) -> HomeAccessoryConfiguration { HomeAccessoryConfiguration() }
}
public protocol HomeAccessorySetting {
  var id: String { get }
}
extension HomeAccessorySetting {
  public var id: String { "" }
}
public struct HomeAccessorySettingLabel: ExpressibleByStringLiteral, @unchecked Sendable, Codable {
  private var _label: LocalizedStringResource?; public var label: LocalizedStringResource { get { _label ?? "" } set { _label = newValue } }
  public var detailedLabel: LocalizedStringResource? = nil
  public init(_ a: LocalizedStringResource, detailedLabel: LocalizedStringResource? = nil, systemImage: String? = nil) { _label = a; self.detailedLabel = detailedLabel }
  public init(stringLiteral: String) { _label = LocalizedStringResource(stringLiteral: stringLiteral) }
  init() {}
}
@propertyWrapper open class HomeAccessoryEnumSetting<Value: Hashable & Sendable>: NSObject, HomeAccessorySetting, @unchecked Sendable {
  private var _label: HomeAccessorySettingLabel?; open var label: HomeAccessorySettingLabel { get { if let it = _label { return it }; let it: HomeAccessorySettingLabel = HomeAccessorySettingLabel(); _label = it; return it } set { _label = newValue } }
  open var isEnabled: Bool = false
  open var isHidden: Bool = false
  open var wrappedValue: Value? = nil
  open var selectedValues: Set<Value>? = nil
  open var projectedValue: HomeAccessoryEnumSetting<Value> { self }
  open var id: String = ""
  public convenience init(id: String, label: HomeAccessorySettingLabel, isEnabled: Bool, defaultValue: Value? = nil, currentValue: Value? = nil, style: HomeAccessoryEnumSetting<Value>.SelectionStyle) { self.init(); self.id = id; self.label = label; self.isEnabled = isEnabled; wrappedValue = currentValue ?? defaultValue }
}
extension HomeAccessoryEnumSetting { public enum SelectionStyle: Sendable {
  case expanded
  case inline
  case navigation
} }
public protocol HomeAccessoryEnumSettingConstant {
  var value: HomeAccessorySettingLabel { get }
}
@propertyWrapper open class HomeAccessoryInformationSetting: NSObject, HomeAccessorySetting, @unchecked Sendable, Identifiable {
  private var _label: HomeAccessorySettingLabel?; open var label: HomeAccessorySettingLabel { get { if let it = _label { return it }; let it: HomeAccessorySettingLabel = HomeAccessorySettingLabel(); _label = it; return it } set { _label = newValue } }
  open var isHidden: Bool = false
  open var wrappedValue: String? = nil
  open var projectedValue: HomeAccessoryInformationSetting { self }
  open var id: String = ""
  public convenience init(id: String, label: HomeAccessorySettingLabel, value: String? = nil) { self.init(); self.id = id; self.label = label; wrappedValue = value }
}
@propertyWrapper open class HomeAccessoryRangeSetting<Value: Comparable & Sendable>: NSObject, HomeAccessorySetting, @unchecked Sendable {
  private var _label: HomeAccessorySettingLabel?; open var label: HomeAccessorySettingLabel { get { if let it = _label { return it }; let it: HomeAccessorySettingLabel = HomeAccessorySettingLabel(); _label = it; return it } set { _label = newValue } }
  open var isEnabled: Bool = false
  open var isHidden: Bool = false
  open var wrappedValue: Value? = nil
  open var projectedValue: HomeAccessoryRangeSetting<Value> { self }
  open var id: String = ""
  public convenience init(id: String, label: HomeAccessorySettingLabel, isEnabled: Bool, defaultValue: Value? = nil, currentValue: Value? = nil, lowerBound: Value? = nil, upperBound: Value? = nil, step: Value? = nil, unit: LocalizedStringResource? = nil, valueFormat: HomeAccessoryRangeSetting<Value>.ValueFormat? = nil, minimumValueLabel: LocalizedStringResource? = nil, maximumValueLabel: LocalizedStringResource? = nil, valueSuffix: LocalizedStringResource? = nil, decimalPrecision: Int? = nil, sliderStyle: HomeAccessoryRangeSetting<Value>.SliderStyle? = nil) { self.init(); self.id = id; self.label = label; self.isEnabled = isEnabled; wrappedValue = currentValue ?? defaultValue }
  public convenience init<R>(id: String, label: HomeAccessorySettingLabel, range: R, isEnabled: Bool, defaultValue: Value? = nil, currentValue: Value? = nil, step: Value? = nil, unit: LocalizedStringResource? = nil, valueFormat: HomeAccessoryRangeSetting<Value>.ValueFormat? = nil, minimumValueLabel: LocalizedStringResource? = nil, maximumValueLabel: LocalizedStringResource? = nil, valueSuffix: LocalizedStringResource? = nil, decimalPrecision: Int? = nil, sliderStyle: HomeAccessoryRangeSetting<Value>.SliderStyle? = nil) { self.init(); self.id = id; self.label = label; self.isEnabled = isEnabled; wrappedValue = currentValue ?? defaultValue }
  public convenience init<R>(id: String, label: HomeAccessorySettingLabel, range: R, isEnabled: Bool, defaultValue: Value? = nil, currentValue: Value? = nil, step: Value? = nil, unit: LocalizedStringResource? = nil, valueFormat: HomeAccessoryRangeSetting<Value>.ValueFormat? = nil, minimumValueLabel: LocalizedStringResource? = nil, maximumValueLabel: LocalizedStringResource? = nil, minimumValueSystemImage: String? = nil, maximumValueSystemImage: String? = nil, valueSuffix: LocalizedStringResource? = nil, decimalPrecision: Int? = nil, sliderStyle: HomeAccessoryRangeSetting<Value>.SliderStyle? = nil) { self.init(); self.id = id; self.label = label; self.isEnabled = isEnabled; wrappedValue = currentValue ?? defaultValue }
  public convenience init<R>(id: String, label: HomeAccessorySettingLabel, range: R, isEnabled: Bool, defaultValue: Value? = nil, currentValue: Value? = nil, step: Value? = nil, unit: LocalizedStringResource? = nil, valueFormat: HomeAccessoryRangeSetting<Value>.ValueFormat? = nil, minimumValueLabel: LocalizedStringResource? = nil, maximumValueLabel: LocalizedStringResource? = nil, minimumValueSystemImage: String? = nil, maximumValueSystemImage: String? = nil, valueSuffix: LocalizedStringResource? = nil, decimalPrecision: Int? = nil, sliderStyle: HomeAccessoryRangeSetting<Value>.SliderStyle? = nil, tickLabelStyle: HomeAccessoryRangeSetting<Value>.TickLabelStyle) { self.init(); self.id = id; self.label = label; self.isEnabled = isEnabled; wrappedValue = currentValue ?? defaultValue }
}
extension HomeAccessoryRangeSetting { public enum ValueFormat: Sendable {
  case numeric
  case percentage
  case temperature
} }
extension HomeAccessoryRangeSetting { public enum SliderStyle: Sendable {
  case continuous
  case stepped
} }
extension HomeAccessoryRangeSetting { public enum TickLabelStyle: Sendable {
  case automatic
  case custom([LocalizedStringResource])
  case hidden
} }
public protocol HomeAccessoryRangeSettingDescriptor {
  var rangeLowerBound: Self.Bound? { get }
  var rangeUpperBound: Self.Bound? { get }
  associatedtype Bound
}
extension HomeAccessoryRangeSettingDescriptor {
  public var rangeLowerBound: Self.Bound? { nil }
  public var rangeUpperBound: Self.Bound? { nil }
}
@propertyWrapper open class HomeAccessoryTextFieldSetting: NSObject, HomeAccessorySetting, @unchecked Sendable, Identifiable {
  private var _label: HomeAccessorySettingLabel?; open var label: HomeAccessorySettingLabel { get { if let it = _label { return it }; let it: HomeAccessorySettingLabel = HomeAccessorySettingLabel(); _label = it; return it } set { _label = newValue } }
  open var isEnabled: Bool = false
  open var isHidden: Bool = false
  open var wrappedValue: String? = nil
  open var projectedValue: HomeAccessoryTextFieldSetting { self }
  open var id: String = ""
  public convenience init(id: String, label: HomeAccessorySettingLabel, isEnabled: Bool, defaultValue: String? = nil, currentValue: String? = nil, placeholder: LocalizedStringResource? = nil) { self.init(); self.id = id; self.label = label; self.isEnabled = isEnabled; wrappedValue = currentValue ?? defaultValue }
}
@propertyWrapper open class HomeAccessoryToggleSetting: NSObject, HomeAccessorySetting, @unchecked Sendable, Codable, Identifiable {
  private var _label: HomeAccessorySettingLabel?; open var label: HomeAccessorySettingLabel { get { if let it = _label { return it }; let it: HomeAccessorySettingLabel = HomeAccessorySettingLabel(); _label = it; return it } set { _label = newValue } }
  open var isEnabled: Bool = false
  open var isHidden: Bool = false
  open var wrappedValue: Bool? = nil
  open var projectedValue: HomeAccessoryToggleSetting { self }
  open var id: String = ""
  public convenience init(id: String, label: HomeAccessorySettingLabel, isEnabled: Bool, defaultValue: Bool? = nil, currentValue: Bool? = nil, onLabel: HomeAccessorySettingLabel? = nil, offLabel: HomeAccessorySettingLabel? = nil) { self.init(); self.id = id; self.label = label; self.isEnabled = isEnabled; wrappedValue = currentValue ?? defaultValue }
}
public protocol HomeContent {
}
public struct HomeContentID: RawRepresentable, Hashable, ExpressibleByStringLiteral, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public init(stringLiteral: String) { rawValue = stringLiteral }
}
public struct HomeAccessoryHelpGuide: HomeContent, @unchecked Sendable {
  /// Which accessories it is for
  public typealias SupportsAccessory = @Sendable (HMAccessory) -> Bool
  public init(id: HomeContentID, @ViewBuilder content: @escaping () -> some View, filter: @escaping HomeAccessoryHelpGuide.SupportsAccessory) {  }
  init() {}
  public func contactAccessoryManufacturerLink() -> HomeAccessoryHelpGuide { HomeAccessoryHelpGuide() }
}
public struct HomeAccessoryTroubleshooting: HomeContent, @unchecked Sendable {
  /// Which accessories it is for
  public typealias SupportsAccessory = @Sendable (HMAccessory) -> Bool
  public init(@ViewBuilder content: @escaping () -> some View, filter: @escaping HomeAccessoryTroubleshooting.SupportsAccessory) {  }
  init() {}
  public func contactAccessoryManufacturerLink() -> HomeAccessoryTroubleshooting { HomeAccessoryTroubleshooting() }
}
private struct HomeContextKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue: HomeContext? = nil }
extension EnvironmentValues { public var homeContext: HomeContext? { get { self[HomeContextKey.self] } set { self[HomeContextKey.self] = newValue } } }
