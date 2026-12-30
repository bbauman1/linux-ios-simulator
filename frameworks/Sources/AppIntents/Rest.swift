// Names of AppIntents that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import UniformTypeIdentifiers

func _missing<T>(_ what: String = #function) -> T { fatalError("AppIntents: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("AppIntents: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension AppIntent {
  public func perform() async throws -> Self.PerformResult { throw _unavailable() }
  public func perform() async throws -> Never { throw _unavailable() }
  public func continueInForeground(_ a: IntentDialog?, alwaysConfirm: Bool) async throws { throw _unavailable() }
  public func requestChoice(between: [IntentChoiceOption], dialog: IntentDialog?) async throws -> IntentChoiceOption { throw _unavailable() }
  @discardableResult public func requestChoice<Content>(between: [IntentChoiceOption], dialog: IntentDialog?, content: @escaping () -> Content) async throws -> IntentChoiceOption { throw _unavailable() }
  public func requestChoice<Content>(between: [IntentChoiceOption], dialog: IntentDialog?, view: Content) async throws -> IntentChoiceOption { throw _unavailable() }
  public func requestConfirmation(conditions: ConfirmationConditions, actionName: ConfirmationActionName, dialog: IntentDialog) async throws { throw _unavailable() }
  public func requestConfirmation<Content>(conditions: ConfirmationConditions, actionName: ConfirmationActionName, dialog: IntentDialog?, showDialogAsPrompt: Bool, content: @escaping () -> Content) async throws { throw _unavailable() }
  public func requestConfirmation<Snippet>(conditions: ConfirmationConditions, actionName: ConfirmationActionName, dialog: IntentDialog?, showDialogAsPrompt: Bool, snippetIntent: Snippet) async throws { throw _unavailable() }
  public func donate() -> IntentDonationIdentifier { IntentDonationIdentifier() }
  public func donate(result: some IntentResult) async throws -> IntentDonationIdentifier { throw _unavailable() }
  public func donate(result: some IntentResult) -> IntentDonationIdentifier { IntentDonationIdentifier() }
  public func callAsFunction(donate: Bool) async throws { throw _unavailable() }
  public func requestConfirmation<Result>(result: Result, confirmationActionName: ConfirmationActionName, showPrompt: Bool) async throws { throw _unavailable() }
  public func requestConfirmation<Result>(output: Result, confirmationActionName: ConfirmationActionName, showPrompt: Bool) async throws { throw _unavailable() }
}
public struct IntentExecutionTargets: @unchecked Sendable {
  private var _which = ""
  public static var appIntentsExtension: IntentExecutionTargets { var it = IntentExecutionTargets(); it._which = "appIntentsExtension"; return it }
  public static var `default`: IntentExecutionTargets { var it = IntentExecutionTargets(); it._which = "default"; return it }
  public static var main: IntentExecutionTargets { var it = IntentExecutionTargets(); it._which = "main"; return it }
  public static var widgetKitExtension: IntentExecutionTargets { var it = IntentExecutionTargets(); it._which = "widgetKitExtension"; return it }
  init() {}
}
public struct IntentModes: @unchecked Sendable {
  private var _which = ""
  public static var background: IntentModes { var it = IntentModes(); it._which = "background"; return it }
  public static var foreground: IntentModes { var it = IntentModes(); it._which = "foreground"; return it }
  init() {}
  public static func foreground(_ a: IntentModes.ForegroundMode) -> IntentModes { _idle(); return IntentModes() }
}
extension IntentModes { public struct Current: @unchecked Sendable {
  private var _which = ""
  public var canContinueInForeground: Bool = false
  public static var background: IntentModes.Current { var it = Current(); it._which = "background"; return it }
  public static var foreground: IntentModes.Current { var it = Current(); it._which = "foreground"; return it }
  init() {}
} }
extension IntentModes { public struct ForegroundMode: @unchecked Sendable {
  private var _which = ""
  public static var deferred: IntentModes.ForegroundMode { var it = ForegroundMode(); it._which = "deferred"; return it }
  public static var dynamic: IntentModes.ForegroundMode { var it = ForegroundMode(); it._which = "dynamic"; return it }
  public static var immediate: IntentModes.ForegroundMode { var it = ForegroundMode(); it._which = "immediate"; return it }
  init() {}
} }
public struct OpenURLIntent: @unchecked Sendable {
  public var url: URL = URL(fileURLWithPath: "/")
  public init(_ a: URL) {  }
  public init(urlRepresentable: some URLRepresentableEnum) throws {  }
  public init(urlRepresentable: some URLRepresentableEntity) async throws {  }
  init() {}
}
extension DeleteIntent {
  public var entities: [Self.Entity] { [] }
}
public protocol DeprecatedAppIntent {
  associatedtype ReplacementIntent
}
extension ShowInAppSearchResultsIntent {
  public static var searchScopes: [StringSearchScope] { [] }
}
public protocol SearchCriteria {
  associatedtype SearchScopes
}
extension StringSearchCriteria {
}
public struct EntityCollectionSearchCriteria: @unchecked Sendable {
  init() {}
}
public protocol URLRepresentableIntent {
  var urlRepresentation: URL? { get }
}
extension URLRepresentableIntent {
  public var urlRepresentation: URL? { nil }
}
public struct IntentURLRepresentation: @unchecked Sendable {
  public init(_ a: String) {  }
  init() {}
}
public protocol CustomURLRepresentationParameterConvertible {
  var urlRepresentationParameter: String? { get }
}
extension CustomURLRepresentationParameterConvertible {
  public var urlRepresentationParameter: String? { nil }
}
extension CameraCaptureIntent {
}
public protocol PlayVideoIntent {
  var term: String { get }
  static var supportedCategories: [VideoCategory] { get }
}
extension PlayVideoIntent {
  public var term: String { "" }
  public static var supportedCategories: [VideoCategory] { [] }
}
public enum VideoCategory: Sendable {
  case freeform
  case movies
  case tv
}
public protocol PushToTalkTransmissionIntent {
}
public enum IntentWidgetFamily: Sendable {
  case accessoryCircular
  case accessoryCorner
  case accessoryInline
  case accessoryRectangular
  case systemExtraLarge
  case systemExtraLargePortrait
  case systemLarge
  case systemMedium
  case systemSmall
}
public struct RunSystemShortcutIntent: @unchecked Sendable {
  public static var persistentIdentifier: String { "" }
  public static var title: LocalizedStringResource { "" }
  public init(shortcut: SystemShortcut) {  }
  public init() {  }
}
public struct SystemShortcut: @unchecked Sendable {
  init() {}
}
public protocol CustomIntentMigratedAppIntent {
  static var intentClassName: String { get }
}
extension CustomIntentMigratedAppIntent {
  public static var intentClassName: String { "" }
}
public protocol UndoableIntent {
  var undoManager: UndoManager? { get }
}
extension UndoableIntent {
  public var undoManager: UndoManager? { nil }
}
public protocol CancellableIntent {
  @discardableResult func withIntentCancellationHandler<T>(operation: @escaping () async throws -> T, onCancel: @escaping (IntentCancellationReason) -> Void, isolation: isolated (any Actor)?) async rethrows -> T
}
public struct IntentCancellationReason: @unchecked Sendable {
  private var _which = ""
  public static var timeout: IntentCancellationReason { var it = IntentCancellationReason(); it._which = "timeout"; return it }
  public static var userCancelled: IntentCancellationReason { var it = IntentCancellationReason(); it._which = "userCancelled"; return it }
  init() {}
}
public protocol LongRunningIntent {
  @discardableResult func performBackgroundTask<T>(options: LongRunningTaskOptions, operation: @escaping () async throws -> T) async throws -> T
  @discardableResult func performBackgroundTask<T>(options: LongRunningTaskOptions, operation: @escaping () async throws -> T, onCancel: @escaping (IntentCancellationReason) -> Void) async throws -> T
}
extension LongRunningIntent {
  @discardableResult public func performBackgroundTask<T>(options: LongRunningTaskOptions, operation: @escaping () async throws -> T) async throws -> T { throw _unavailable() }
  @discardableResult public func performBackgroundTask<T>(options: LongRunningTaskOptions, operation: @escaping () async throws -> T, onCancel: @escaping (IntentCancellationReason) -> Void) async throws -> T { throw _unavailable() }
}
public struct LongRunningTaskOptions: @unchecked Sendable {
  private var _which = ""
  public static var requiresGPU: LongRunningTaskOptions { var it = LongRunningTaskOptions(); it._which = "requiresGPU"; return it }
  init() {}
}
public protocol PredictableIntent {
  static var predictionConfiguration: Self.Prediction { get }
  associatedtype Prediction
}
public struct IntentPrediction: @unchecked Sendable {
  public init(displayRepresentation: @escaping () -> DisplayRepresentation) {  }
  init() {}
}
public protocol IntentPredictionConfiguration {
  associatedtype Intent
}
public enum IntentPredictionsBuilder: Sendable {
  public static func buildBlock<A0>(_ a: A0) -> A0 { _missing("buildBlock") }
  public static func buildExpression<A0>(_ a: A0) -> A0 { _missing("buildExpression") }
}
public struct TupleIntentPrediction: @unchecked Sendable {
  init() {}
}
extension IntentParameter {
  public convenience init<OptionsProvider>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, optionsProvider: OptionsProvider) { self.init() }
  public convenience init<Spec, OptionsProvider>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, optionsProvider: OptionsProvider, resolvers: @escaping () -> Spec) { self.init() }
  public convenience init<OptionsProvider>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, supportedTypeIdentifiers: [String], requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, optionsProvider: OptionsProvider) { self.init() }
  public convenience init<Spec, OptionsProvider>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, supportedTypeIdentifiers: [String], requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, optionsProvider: OptionsProvider, resolvers: @escaping () -> Spec) { self.init() }
  public convenience init<Spec, OptionsProvider>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, resolvers: @escaping () -> Spec, optionsProvider: OptionsProvider) { self.init() }
  public convenience init<Spec>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, resolvers: @escaping () -> Spec) { self.init() }
  public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, mode: IntentPerson.ParameterMode, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior) { self.init() }
  public convenience init<OptionsProvider>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, mode: IntentPerson.ParameterMode, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, optionsProvider: OptionsProvider) { self.init() }
  public convenience init<Spec, OptionsProvider>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, mode: IntentPerson.ParameterMode, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, optionsProvider: OptionsProvider, resolvers: @escaping () -> Spec) { self.init() }
  public convenience init<Spec>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, mode: IntentPerson.ParameterMode, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, resolvers: @escaping () -> Spec) { self.init() }
  public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, mode: IntentPerson.ParameterMode, size: [IntentWidgetFamily : IntentCollectionSize], inputConnectionBehavior: InputConnectionBehavior) { self.init() }
  public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, mode: IntentPerson.ParameterMode, size: IntentCollectionSize, inputConnectionBehavior: InputConnectionBehavior) { self.init() }
  public convenience init<OptionsProvider>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, requestDisambiguationDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, optionsProvider: OptionsProvider) { self.init() }
  public convenience init<Spec, OptionsProvider>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, requestDisambiguationDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, optionsProvider: OptionsProvider, resolvers: @escaping () -> Spec) { self.init() }
  public convenience init(description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior) { self.init() }
  public convenience init<OptionsProvider>(description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, optionsProvider: OptionsProvider) { self.init() }
  public convenience init<Spec, OptionsProvider>(description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, optionsProvider: OptionsProvider, resolvers: @escaping () -> Spec) { self.init() }
  public convenience init<Spec>(description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, resolvers: @escaping () -> Spec) { self.init() }
  public convenience init<Spec, OptionsProvider>(description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior, resolvers: @escaping () -> Spec, optionsProvider: OptionsProvider) { self.init() }
  public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, requestValueDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior) { self.init() }
  public func requestValue(_ a: IntentDialog?) -> any Error { _missing("requestValue") }
}
extension IntentParameter { public enum IntControlStyle: Sendable {
  case field
  case stepper
} }
extension IntentParameter { public enum DoubleControlStyle: Sendable {
  case field
  case slider
  case stepper
} }
extension IntentPerson { public enum ParameterMode: Sendable {
  case contact
  case email
  case emailOrPhone
  case phone
} }
extension IntentParameter { public enum PlacemarkDisplayStyle: Sendable {
  case name
  case address
  case city
} }
extension IntentParameter { public enum Acceleration: Sendable {
  case gravity
  case metersPerSecondSquared
} }
extension IntentParameter { public enum Angle: Sendable {
  case arcMinutes
  case arcSeconds
  case degrees
  case gradians
  case radians
  case revolutions
} }
extension IntentParameter { public enum Area: Sendable {
  case acres
  case ares
  case hectares
  case squareCentimeters
  case squareFeet
  case squareInches
  case squareKilometers
  case squareMegameters
  case squareMeters
  case squareMicrometers
  case squareMiles
  case squareMillimeters
  case squareNanometers
  case squareYards
} }
extension IntentParameter { public enum ConcentrationMass: Sendable {
  case gramsPerLiter
  case milligramsPerDeciliter
} }
extension IntentParameter { public enum Dispersion: Sendable {
  case partsPerMillion
} }
extension IntentParameter { public enum Duration: Sendable {
  case hours
  case microseconds
  case milliseconds
  case minutes
  case nanoseconds
  case picoseconds
  case seconds
} }
extension IntentParameter { public enum ElectricCharge: Sendable {
  case ampereHours
  case coulombs
  case kiloampereHours
  case megaampereHours
  case microampereHours
  case milliampereHours
} }
extension IntentParameter { public enum ElectricCurrent: Sendable {
  case amperes
  case kiloamperes
  case megaamperes
  case microamperes
  case milliamperes
} }
extension IntentParameter { public enum ElectricPotentialDifference: Sendable {
  case kilovolts
  case megavolts
  case microvolts
  case millivolts
  case volts
} }
extension IntentParameter { public enum ElectricResistance: Sendable {
  case kiloohms
  case megaohms
  case microohms
  case milliohms
  case ohms
} }
extension IntentParameter { public enum Energy: Sendable {
  case calories
  case joules
  case kilocalories
  case kilojoules
  case kilowattHours
} }
extension IntentParameter { public enum Frequency: Sendable {
  case framesPerSecond
  case gigahertz
  case hertz
  case kilohertz
  case megahertz
  case microhertz
  case millihertz
  case nanohertz
  case terahertz
} }
extension IntentParameter { public enum FuelEfficiency: Sendable {
  case litersPer100Kilometers
  case milesPerGallon
  case milesPerImperialGallon
} }
extension IntentParameter { public enum Illuminance: Sendable {
  case lux
} }
extension IntentParameter { public enum InformationStorage: Sendable {
  case bits
  case bytes
  case exabits
  case exabytes
  case exbibits
  case exbibytes
  case gibibits
  case gibibytes
  case gigabits
  case gigabytes
  case kibibits
  case kibibytes
  case kilobits
  case kilobytes
  case mebibits
  case mebibytes
  case megabits
  case megabytes
  case nibbles
  case pebibits
  case pebibytes
  case petabits
  case petabytes
  case tebibits
  case tebibytes
  case terabits
  case terabytes
  case yobibits
  case yobibytes
  case yottabits
  case yottabytes
  case zebibits
  case zebibytes
  case zettabits
  case zettabytes
} }
extension IntentParameter { public enum Length: Sendable {
  case astronomicalUnits
  case centimeters
  case decameters
  case decimeters
  case fathoms
  case feet
  case furlongs
  case hectometers
  case inches
  case kilometers
  case lightyears
  case megameters
  case meters
  case micrometers
  case miles
  case millimeters
  case nanometers
  case nauticalMiles
  case parsecs
  case picometers
  case scandinavianMiles
  case yards
} }
extension IntentParameter { public enum Mass: Sendable {
  case carats
  case centigrams
  case decigrams
  case grams
  case kilograms
  case metricTons
  case micrograms
  case milligrams
  case nanograms
  case ounces
  case ouncesTroy
  case picograms
  case pounds
  case shortTons
  case slugs
  case stones
} }
extension IntentParameter { public enum Power: Sendable {
  case femtowatts
  case gigawatts
  case horsepower
  case kilowatts
  case megawatts
  case microwatts
  case milliwatts
  case nanowatts
  case picowatts
  case terawatts
  case watts
} }
extension IntentParameter { public enum Pressure: Sendable {
  case bars
  case gigapascals
  case hectopascals
  case inchesOfMercury
  case kilopascals
  case megapascals
  case millibars
  case millimetersOfMercury
  case newtonsPerMetersSquared
  case poundsForcePerSquareInch
} }
extension IntentParameter { public enum Speed: Sendable {
  case kilometersPerHour
  case knots
  case metersPerSecond
  case milesPerHour
} }
extension IntentParameter { public enum Temperature: Sendable {
  case celsius
  case fahrenheit
  case kelvin
} }
extension IntentParameter { public enum Volume: Sendable {
  case acreFeet
  case bushels
  case centiliters
  case cubicCentimeters
  case cubicDecimeters
  case cubicFeet
  case cubicInches
  case cubicKilometers
  case cubicMeters
  case cubicMiles
  case cubicMillimeters
  case cubicYards
  case cups
  case deciliters
  case fluidOunces
  case gallons
  case imperialFluidOunces
  case imperialGallons
  case imperialPints
  case imperialQuarts
  case imperialTablespoons
  case imperialTeaspoons
  case kiloliters
  case liters
  case megaliters
  case metricCups
  case milliliters
  case pints
  case quarts
  case tablespoons
  case teaspoons
} }
extension IntentParameter { public enum ValueState: Sendable {
  case unset
} }
extension IntentParameter { public enum AppUnionValueComponent: Sendable {
  case type
  case value
} }
extension IntentParameter { public enum DurationUnit: Sendable {
  case hours
  case microseconds
  case milliseconds
  case minutes
  case nanoseconds
  case picoseconds
  case seconds
} }
public struct IntentParameterContext: @unchecked Sendable {
  public var currencyCodes: [String]? = nil
  public var parameterMode: IntentPerson.ParameterMode? = nil
  public var supportsNegativeNumbers: Bool? = nil
  public var unitAdjustForLocale: Bool? = nil
  init() {}
  public func needsValueError(_ a: IntentDialog?) -> AppIntentError { _missing("needsValueError") }
}
extension DynamicOptionsProvider {
  public func results() async throws -> Self.Result { throw _unavailable() }
  public func defaultResult() async -> Self.DefaultValue? { nil }
}
public struct IntFromDoubleResolver: @unchecked Sendable {
  private var _roundingRule: FloatingPointRoundingRule?; public var roundingRule: FloatingPointRoundingRule { get { _roundingRule ?? _missing() } set { _roundingRule = newValue } }
  public init(roundingRule: FloatingPointRoundingRule) { self.roundingRule = roundingRule }
  init() {}
}
public struct IntFromStringResolver: @unchecked Sendable {
  public var radix: Int = 0
  public init(radix: Int) { self.radix = radix }
  init() {}
}
public struct IntResolver: @unchecked Sendable {
  init() {}
}
public struct DoubleFromIntResolver: @unchecked Sendable {
  init() {}
}
public struct DoubleFromStringResolver: @unchecked Sendable {
  init() {}
}
public struct DoubleResolver: @unchecked Sendable {
  init() {}
}
public struct AttributedStringFromStringResolver: @unchecked Sendable {
  init() {}
}
public struct StringFromDoubleResolver: @unchecked Sendable {
  init() {}
}
public struct StringFromIntResolver: @unchecked Sendable {
  init() {}
}
public struct BoolFromStringResolver: @unchecked Sendable {
  init() {}
}
public struct URLFromStringResolver: @unchecked Sendable {
  init() {}
}
public protocol Resolver {
  associatedtype Input
  associatedtype Output
}
extension Resolver {
}
public protocol ResolverSpecification {
  associatedtype Output
}
public struct EmptyResolverSpecification: @unchecked Sendable {
  public init() {  }
}
public struct StringSearchCriteriaFromStringResolverSpecificification: @unchecked Sendable {
  init() {}
}
public enum ResolverSpecificationBuilder: Sendable {
  public static func buildExpression<ResolverType>(_ a: ResolverType) -> ResolverType { _missing("buildExpression") }
}
extension ResolverSpecificationBuilder { public struct Specification: @unchecked Sendable {
  init() {}
} }
public protocol RangeCheckingResolver {
}
extension RangeCheckingResolver {
}
public protocol RangeComparableProperty {
}
public struct IntentChoiceOption: @unchecked Sendable {
  private var _which = ""
  private var _style: IntentChoiceOption.Style?; public var style: IntentChoiceOption.Style { get { _style ?? IntentChoiceOption.Style() } set { _style = newValue } }
  private var _title: LocalizedStringResource?; public var title: LocalizedStringResource { get { _title ?? "" } set { _title = newValue } }
  public static var cancel: IntentChoiceOption { var it = IntentChoiceOption(); it._which = "cancel"; return it }
  public init(title: LocalizedStringResource, style: IntentChoiceOption.Style) { self.title = title; self.style = style }
  init() {}
}
extension IntentChoiceOption { public struct Style: @unchecked Sendable {
  private var _which = ""
  public static var cancel: IntentChoiceOption.Style { var it = Style(); it._which = "cancel"; return it }
  public static var `default`: IntentChoiceOption.Style { var it = Style(); it._which = "default"; return it }
  public static var destructive: IntentChoiceOption.Style { var it = Style(); it._which = "destructive"; return it }
  init() {}
} }
public struct ConfirmationConditions: @unchecked Sendable {
  private var _which = ""
  public static var lowConfidenceSource: ConfirmationConditions { var it = ConfirmationConditions(); it._which = "lowConfidenceSource"; return it }
  init() {}
}
extension IntentResult {
  public var value: Self.Value? { nil }
}
extension IntentDialog {
}
public protocol ResultsCollection {
  associatedtype Result
  var promptLabel: LocalizedStringResource? { get }
  var usesIndexedCollation: Bool { get }
  static var empty: Self { get }
}
extension ResultsCollection {
  public var promptLabel: LocalizedStringResource? { nil }
  public var usesIndexedCollation: Bool { false }
}
extension AppDependencyManager {
  public func add<Dependency>(key: AnyHashable? = nil, dependency: @escaping @autoclosure () -> () throws -> Dependency) { _idle() }
  public func add<Dependency>(key: AnyHashable? = nil, dependency: @escaping @autoclosure () -> Dependency) { _idle() }
  public func add<Dependency>(key: AnyHashable? = nil, dependency: @escaping () async throws -> Dependency) { _idle() }
}
extension AppDependencyManager { public enum Error: Swift.Error, Sendable {
} }
extension AppDependency {
}
extension IntentParameterSummary {
}
extension ParameterSummaryString {
}
public enum EquatableComparisonOperator: Sendable {
  case equalTo
  case notEqualTo
}
public enum HasValueComparisonOperator: Sendable {
  case hasAnyValue
  case hasNoValue
}
public enum OneOfComparisonOperator: Sendable {
  case oneOf
}
public struct ParameterSummarySwitchCondition: @unchecked Sendable {
  init() {}
}
public enum ParameterSummaryCaseBuilder: Sendable {
  public static func buildExpression<C0>(_ a: C0) -> C0 { _missing("buildExpression") }
}
public struct ParameterSummaryTupleCaseCondition: @unchecked Sendable {
  init() {}
}
extension ParameterSummarySwitchCondition { public enum WidgetFamily: Sendable {
  case widgetFamily
} }
public struct ParameterSummaryCaseCondition: @unchecked Sendable {
  init() {}
}
public struct ParameterSummaryDefaultCaseCondition: @unchecked Sendable {
  init() {}
}
public struct IntentSystemContext: @unchecked Sendable {
  private var _currentMode: IntentModes.Current?; public var currentMode: IntentModes.Current { get { _currentMode ?? IntentModes.Current() } set { _currentMode = newValue } }
  public var isVoiceOnly: Bool = false
  public var locale: Locale = .current
  public var preciseTimestamp: Date? = nil
  init() {}
}
extension IntentDescription {
}
public struct IntentDeprecation: @unchecked Sendable {
  private var _message: LocalizedStringResource?; public var message: LocalizedStringResource { get { _message ?? "" } set { _message = newValue } }
  public init(message: LocalizedStringResource) { self.message = message }
  init() {}
}
public protocol IntentValueConvertible {
  func makeContainer(context: IntentValueContainer.ConversionContext) -> IntentValueContainer
}
extension IntentValueConvertible {
  public func makeContainer(context: IntentValueContainer.ConversionContext) -> IntentValueContainer { IntentValueContainer() }
}
public protocol IntentValueConvertibleWrapper {
  associatedtype BaseValue
  var baseValue: Self.BaseValue { get }
}
public protocol IntentValueExpressing {
  func makeExpression() -> IntentValueExpression
}
extension IntentValueExpressing {
  public func makeExpression() -> IntentValueExpression { IntentValueExpression() }
}
public protocol IntentValueQuery {
  associatedtype Input
  associatedtype Result
  associatedtype ResultValue
  func values(for a: Self.Input) async throws -> Self.Result
  static var allowedExecutionTargets: IntentExecutionTargets { get }
}
extension IntentValueQuery {
  public func values(for a: Self.Input) async throws -> Self.Result { throw _unavailable() }
}
public struct IntentValueContainer: Equatable, @unchecked Sendable {
  init() {}
  public func makeExpression() -> IntentValueExpression { _idle(); return IntentValueExpression() }
}
extension IntentValueContainer { public struct ConversionContext: @unchecked Sendable {
  init() {}
} }
public struct IntentValueExpression: @unchecked Sendable {
  init() {}
}
extension AppEntity {
  public static var authenticationPolicy: IntentAuthenticationPolicy { .alwaysAllowed }
}
public struct EntityURLRepresentation: @unchecked Sendable {
  public init(_ a: String) {  }
  init() {}
}
public struct EntityOwnership: @unchecked Sendable {
  private var _which = ""
  public static var `public`: EntityOwnership { var it = EntityOwnership(); it._which = "public"; return it }
  public static var shared: EntityOwnership { var it = EntityOwnership(); it._which = "shared"; return it }
  public static var unknown: EntityOwnership { var it = EntityOwnership(); it._which = "unknown"; return it }
  init() {}
}
public protocol FileEntity {
  static var supportedContentTypes: [UTType] { get }
}
extension FileEntity {
  public static var supportedContentTypes: [UTType] { [] }
}
extension IndexedEntity {
  public var hideInSpotlight: Bool { false }
}
public protocol SyncableEntity {
}
public protocol UniqueAppEntity {
}
public protocol OwnershipProvidingEntity {
  var ownership: EntityOwnership { get }
}
public protocol AppUnionValue {
  associatedtype Cases
}
extension AppUnionValue {
}
public protocol AppUnionValueCasesProviding {
  associatedtype UnionValue
}
public struct EntityCollection: @unchecked Sendable {
  public var count: Int = 0
  public var isEmpty: Bool = false
  init() {}
}
public protocol AppEntityCollectionValue {
}
public struct EntityIdentifier: Hashable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { _idle(); return h.combine(String(describing: self)) }
  public var identifier: String = ""
  private var _entityType: (any AppEntity.Type)?; public var entityType: any AppEntity.Type { get { _entityType ?? _missing() } set { _entityType = newValue } }
  public static var valueMaximumLength: Int { 0 }
  public init<Entity>(for a: Entity) {  }
  public init?(activityIdentifier: String) {  }
  init() {}
}
extension EntityIdentifierConvertible {
  public static func entityIdentifier(for a: String) -> Self? { nil }
  public var entityIdentifierString: String { "" }
}
public struct FileEntityIdentifier: @unchecked Sendable {
  public var draftIdentifier: String? = nil
  public var fileURL: URL? = nil
  public var isDraft: Bool = false
  init() {}
  public static func draft(identifier: String) -> FileEntityIdentifier { _idle(); return FileEntityIdentifier() }
  public static func file(url: URL) throws -> FileEntityIdentifier { throw _unavailable() }
}
public protocol PersistentlyIdentifiable {
  static var persistentIdentifier: String { get }
}
extension PersistentlyIdentifiable {
  public static var persistentIdentifier: String { "" }
}
public struct SyncableEntityIdentifier: Hashable, @unchecked Sendable {
  public var entityIdentifierString: String = ""
  init() {}
}
public struct AttributedEntityIdentifier: @unchecked Sendable {
  private var _entityType: AttributedTypeIdentifier?; public var entityType: AttributedTypeIdentifier { get { _entityType ?? AttributedTypeIdentifier() } set { _entityType = newValue } }
  public var instanceIdentifier: String = ""
  public init(entityType: AttributedTypeIdentifier, instanceIdentifier: String) { self.entityType = entityType; self.instanceIdentifier = instanceIdentifier }
  init() {}
}
public struct AttributedTypeIdentifier: @unchecked Sendable {
  public var bundleIdentifier: String? = nil
  public var persistentIdentifier: String = ""
  public init(persistentIdentifier: String, bundleIdentifier: String? = nil) { self.persistentIdentifier = persistentIdentifier; self.bundleIdentifier = bundleIdentifier }
  init() {}
}
public protocol AppEntityAnnotatable {
  var appEntityIdentifier: EntityIdentifier? { get }
}
extension AppEntityAnnotatable {
  public var appEntityIdentifier: EntityIdentifier? { nil }
}
extension EntityQuery {
  public func suggestedEntities() async throws -> Self.Result { throw _unavailable() }
}
public protocol IndexedEntityQuery {
}
extension IndexedEntityQuery {
}
extension EnumerableEntityQuery {
  public static var findIntentDescription: IntentDescription? { nil }
}
extension EntityStringQuery {
}
public protocol EntityPropertyQuery {
  associatedtype ComparatorMappingType
  static var findIntentDescription: IntentDescription? { get }
}
extension EntityPropertyQuery {
  public static var findIntentDescription: IntentDescription? { nil }
}
public enum EntityQueryComparatorMode: Sendable {
  case and
  case or
}
public struct EntityQueryProperties: @unchecked Sendable {
  init() {}
}
public enum EntityQueryPropertiesBuilder: Sendable {
}
open class EntityQueryPropertyDeclaration: NSObject, @unchecked Sendable {
}
open class EntityQueryProperty: NSObject, @unchecked Sendable {
}
public enum EntityQueryComparatorsBuilder: Sendable {
}
public struct AnyEntityQueryComparator: @unchecked Sendable {
  init() {}
}
open class EntityQueryComparator: NSObject, @unchecked Sendable {
}
open class EqualToComparator: NSObject, @unchecked Sendable {
}
open class NotEqualToComparator: NSObject, @unchecked Sendable {
}
open class GreaterThanComparator: NSObject, @unchecked Sendable {
}
open class GreaterThanOrEqualToComparator: NSObject, @unchecked Sendable {
}
open class LessThanComparator: NSObject, @unchecked Sendable {
}
open class LessThanOrEqualToComparator: NSObject, @unchecked Sendable {
}
open class IsBetweenComparator: NSObject, @unchecked Sendable {
}
open class HasPrefixComparator: NSObject, @unchecked Sendable {
}
open class HasSuffixComparator: NSObject, @unchecked Sendable {
}
public enum StringComparisonOperator: Sendable {
  case contains
  case doesNotContain
  case hasPrefix
  case hasSuffix
}
open class ContainsComparator: NSObject, @unchecked Sendable {
}
public struct EntityQuerySortingOptions: @unchecked Sendable {
  public init() {  }
}
public enum EntityQuerySortingOptionsBuilder: Sendable {
}
public struct EntityQuerySortableByProperty: @unchecked Sendable {
  init() {}
}
public struct EntityQuerySort: @unchecked Sendable {
  init() {}
}
extension EntityQuerySort { public enum Ordering: Sendable {
  case ascending
  case descending
} }
public protocol UniqueAppEntityQuery {
  associatedtype Unique
  func uniqueEntity() async throws -> Self.Unique
}
extension UniqueAppEntityQuery {
  public func uniqueEntity() async throws -> Self.Unique { throw _unavailable() }
}
public struct UniqueAppEntityProvider: @unchecked Sendable {
  init() {}
}
extension EntityProperty {
  public convenience init(identifier: String) { self.init() }
  public convenience init(identifier: String, title: LocalizedStringResource) { self.init() }
  public convenience init(identifier: String, title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil) { self.init() }
  public convenience init(title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil) { self.init() }
}
public struct EntityPropertyModifiers: @unchecked Sendable {
  private var _which = ""
  public static var async: EntityPropertyModifiers { var it = EntityPropertyModifiers(); it._which = "async"; return it }
  public static var readOnly: EntityPropertyModifiers { var it = EntityPropertyModifiers(); it._which = "readOnly"; return it }
  init() {}
}
extension DisplayRepresentation {
  public init(title: LocalizedStringResource, subtitle: LocalizedStringResource? = nil, synonyms: [LocalizedStringResource], image: @escaping () async throws -> DisplayRepresentation.Image?) { self.title = title; self.subtitle = subtitle; self.synonyms = synonyms }
}
extension DisplayRepresentation.Image {
}
extension DisplayRepresentation.Image.DisplayStyle {
}
extension TypeDisplayRepresentation {
}
public protocol StaticDisplayRepresentable {
}
public protocol CaseDisplayRepresentable {
  var localizedStringResource: LocalizedStringResource { get }
}
extension CaseDisplayRepresentable {
}
public struct IntentValueRepresentation: @unchecked Sendable {
  init() {}
}
public protocol URLRepresentableEntity {
  var urlRepresentation: URL? { get }
}
extension URLRepresentableEntity {
  public var urlRepresentation: URL? { nil }
}
public protocol AppValue {
}
public protocol AnyIntentValue {
  associatedtype Value
  var title: LocalizedStringResource { get }
  var isOptional: Bool { get }
}
extension AnyIntentValue {
  public var isOptional: Bool { false }
}
public struct EnumURLRepresentation: @unchecked Sendable {
  public init(_ a: String) {  }
  init() {}
}
extension EnumURLRepresentation { public struct EnumSingleURLRepresentation: @unchecked Sendable {
  init() {}
} }
public protocol URLRepresentableEnum {
  var urlRepresentation: URL? { get }
}
extension URLRepresentableEnum {
  public var urlRepresentation: URL? { nil }
}
public struct IntentPerson: @unchecked Sendable {
  public var name: IntentPerson.Name = .unknown
  public var handle: IntentPerson.Handle? = nil
  public var aliases: [IntentPerson.Handle] = []
  public var isMe: Bool = false
  public var image: DisplayRepresentation.Image? = nil
  public var identifier: IntentPerson.Identifier = .unknown
  public init(identifier: IntentPerson.Identifier, name: IntentPerson.Name, handle: IntentPerson.Handle? = nil, aliases: [IntentPerson.Handle], isMe: Bool, image: DisplayRepresentation.Image? = nil) { self.identifier = identifier; self.name = name; self.handle = handle; self.aliases = aliases; self.isMe = isMe; self.image = image }
  public init(handle: IntentPerson.Handle) { self.handle = handle }
  init() {}
}
extension IntentPerson { public enum Name: Sendable {
  case displayName(String)
  case components(PersonNameComponents)
  case unknown
} }
extension IntentPerson { public struct Handle: @unchecked Sendable {
  public var label: IntentPerson.Handle.Label = .home
  private var _value: IntentPerson.Handle.Value?; public var value: IntentPerson.Handle.Value { get { _value ?? _missing() } set { _value = newValue } }
  public init(emailAddress: String, label: IntentPerson.Handle.Label) { self.label = label }
  public init(phoneNumber: String, label: IntentPerson.Handle.Label) { self.label = label }
  public init(_ a: IntentPerson.Handle.Value, label: IntentPerson.Handle.Label) { self.label = label }
  public init(applicationDefined: String, label: String? = nil) {  }
  init() {}
} }
extension IntentPerson.Handle { public enum Label: Sendable {
  case home
  case homeFax
  case iPhone
  case main
  case mobile
  case other
  case pager
  case school
  case work
  case workFax
  case custom(String)
} }
extension IntentPerson.Handle { public enum Value: Sendable {
  case applicationDefined(String)
  case emailAddress(String)
  case phoneNumber(String)
} }
extension IntentPerson { public enum Identifier: Sendable {
  case contact(String)
  case applicationDefined(String)
  case unknown
} }
extension IntentFile {
  public func data(contentType: UTType) async throws -> Data { throw _unavailable() }
  public func file(contentType: UTType, destinationDirectory: URL? = nil) async throws -> (fileURL: URL, openedInPlace: Bool) { throw _unavailable() }
  @discardableResult public func withFile<Result>(contentType: UTType, allowOpenInPlace: Bool, fileHandler: @escaping (URL, Bool) async throws -> Result) async throws -> Result { throw _unavailable() }
}
extension IntentFile { public enum IntentFileError: Swift.Error, Sendable {
  case failedToLoadData
  case failedToLoadFile
} }
public struct IntentCurrencyAmount: @unchecked Sendable {
  public var amount: Decimal = 0
  public var currencyCode: String = ""
  public init(amount: Decimal, currencyCode: String) { self.amount = amount; self.currencyCode = currencyCode }
  init() {}
}
public struct IntentPaymentMethod: @unchecked Sendable {
  public var paymentType: IntentPaymentMethod.PaymentType = .unknown
  public var name: String? = nil
  public var identificationHint: String? = nil
  public var icon: DisplayRepresentation.Image? = nil
  public init(type: IntentPaymentMethod.PaymentType, name: LocalizedStringResource? = nil, identificationHint: String? = nil, icon: DisplayRepresentation.Image? = nil) { self.identificationHint = identificationHint; self.icon = icon }
  init() {}
}
extension IntentPaymentMethod { public enum PaymentType: Sendable {
  case applePay
  case brokerage
  case checking
  case credit
  case debit
  case prepaid
  case savings
  case store
  case unknown
} }
public struct IntentItem: @unchecked Sendable {
  init() {}
}
extension IntentItem { public enum Builder: Sendable {
} }
public struct IntentItemSection: @unchecked Sendable {
  public var description: DisplayRepresentation? = nil
  init() {}
}
extension IntentItemSection { public enum Builder: Sendable {
} }
extension IntentCollectionSize {
}
public struct IntentResponseStream: @unchecked Sendable {
  init() {}
}
public protocol AppIntentsExtension {
}
extension AppIntentsPackage {
}
extension AppSchema { public protocol AudioIntent {
} }
extension AppSchema { public protocol AudioEntity {
} }
extension AppSchema { public protocol AudioEnum {
} }
extension AppSchema { public protocol CalendarIntent {
} }
extension AppSchema { public protocol CalendarEntity {
} }
extension AppSchema { public protocol CalendarEnum {
} }
extension AppSchema { public protocol CameraIntent {
} }
extension AppSchema { public protocol CameraEnum {
} }
extension AppSchema { public protocol ClockIntent {
} }
extension AppSchema { public protocol ClockEntity {
} }
extension AppSchema { public protocol ClockEnum {
} }
extension AppSchema { public protocol MailIntent {
} }
extension AppSchema { public protocol MailEntity {
} }
extension AppSchema { public protocol MapsIntent {
} }
extension AppSchema { public protocol MapsEntity {
} }
extension AppSchema { public protocol MapsEnum {
} }
extension AppSchema { public protocol MessagesIntent {
} }
extension AppSchema { public protocol MessagesEntity {
} }
extension AppSchema { public protocol MessagesEnum {
} }
extension AppSchema { public protocol NotesIntent {
} }
extension AppSchema { public protocol NotesEntity {
} }
extension AppSchema { public protocol PhoneIntent {
} }
extension AppSchema { public protocol PhoneEntity {
} }
extension AppSchema { public protocol PhoneEnum {
} }
extension AppSchema { public protocol PhotosIntent {
} }
extension AppSchema { public protocol PhotosEntity {
} }
extension AppSchema { public protocol PhotosEnum {
} }
extension AppSchema { public protocol RemindersEntity {
} }
extension AppSchema { public protocol RemindersEnum {
} }
extension AppSchema { public protocol SystemIntent {
} }
extension AppSchema { public protocol VideoIntent {
} }
extension AppSchema { public protocol VideoEntity {
} }
extension AppSchema { public protocol VideoEnum {
} }
extension AppSchema { public protocol AssistantIntent {
} }
extension AppSchema { public protocol VisualIntelligenceIntent {
} }
extension AppSchema { public protocol BooksIntent {
} }
extension AppSchema { public protocol BooksEntity {
} }
extension AppSchema { public protocol BooksEnum {
} }
extension AppSchema { public protocol BrowserIntent {
} }
extension AppSchema { public protocol BrowserEntity {
} }
extension AppSchema { public protocol BrowserEnum {
} }
extension AppSchema { public protocol FilesIntent {
} }
extension AppSchema { public protocol FilesEntity {
} }
extension AppSchema { public protocol JournalIntent {
} }
extension AppSchema { public protocol JournalEntity {
} }
extension AppSchema { public protocol PresentationIntent {
} }
extension AppSchema { public protocol PresentationEntity {
} }
extension AppSchema { public protocol ReaderIntent {
} }
extension AppSchema { public protocol ReaderEntity {
} }
extension AppSchema { public protocol ReaderEnum {
} }
extension AppSchema { public protocol SpreadsheetIntent {
} }
extension AppSchema { public protocol SpreadsheetEntity {
} }
extension AppSchema { public protocol WhiteboardIntent {
} }
extension AppSchema { public protocol WhiteboardEntity {
} }
extension AppSchema { public protocol WhiteboardEnum {
} }
extension AppSchema { public protocol WordProcessorIntent {
} }
extension AppSchema { public protocol WordProcessorEntity {
} }
public struct AppSchema: @unchecked Sendable {
  public init(_ a: some AppSchemaIntent) {  }
  public init(_ a: some AppSchemaEnum) {  }
  public init(_ a: some AppSchemaEntity) {  }
  init() {}
}
extension AppSchema { public protocol Kind {
} }
extension AppSchema { public protocol MailEnum {
} }
extension AppSchema { public protocol RemindersIntent {
} }
extension AppSchema { public struct Entity: @unchecked Sendable {
  init() {}
} }
extension AppSchema { public struct Enum: @unchecked Sendable {
  init() {}
} }
extension AppSchema { public struct Intent: @unchecked Sendable {
  init() {}
} }
public protocol AppSchemaEnum {
}
public protocol AppSchemaEntity {
}
public protocol AppSchemaIntent {
}
public protocol AssistantEnum {
}
public protocol AssistantEntity {
}
public protocol AssistantIntent {
}
public protocol AssistantSchemaEnum {
  static var isAssistantOnly: Bool { get }
}
extension AssistantSchemaEnum {
  public static var isAssistantOnly: Bool { false }
}
public protocol AssistantSchemaEntity {
  static var isAssistantOnly: Bool { get }
}
extension AssistantSchemaEntity {
  public static var isAssistantOnly: Bool { false }
}
public protocol AssistantSchemaIntent {
  static var isAssistantOnly: Bool { get }
}
extension AssistantSchemaIntent {
  public static var isAssistantOnly: Bool { false }
}
public struct AssistantSchema: @unchecked Sendable {
  public init(_ a: some AssistantSchemas.Entity) {  }
  public init(_ a: some AssistantSchemas.Intent) {  }
  public init(_ a: some AssistantSchemas.Enum) {  }
  init() {}
}
extension AssistantSchema { public struct EntitySchema: @unchecked Sendable {
  init() {}
} }
extension AssistantSchema { public struct EnumSchema: @unchecked Sendable {
  init() {}
} }
extension AssistantSchema { public struct IntentSchema: @unchecked Sendable {
  init() {}
} }
public enum AssistantSchemas: Sendable {
}
extension AssistantSchemas { public protocol AssistantIntent {
} }
extension AssistantSchemas { public protocol BooksEntity {
} }
extension AssistantSchemas { public protocol BooksEnum {
} }
extension AssistantSchemas { public protocol BooksIntent {
} }
extension AssistantSchemas { public protocol BrowserEntity {
} }
extension AssistantSchemas { public protocol BrowserEnum {
} }
extension AssistantSchemas { public protocol BrowserIntent {
} }
extension AssistantSchemas { public protocol CameraEnum {
} }
extension AssistantSchemas { public protocol CameraIntent {
} }
extension AssistantSchemas { public protocol Entity {
} }
extension AssistantSchemas { public protocol Enum {
} }
extension AssistantSchemas { public protocol FilesEntity {
} }
extension AssistantSchemas { public protocol FilesIntent {
} }
extension AssistantSchemas { public protocol Intent {
} }
extension AssistantSchemas { public protocol JournalEntity {
} }
extension AssistantSchemas { public protocol JournalIntent {
} }
extension AssistantSchemas { public protocol MailEntity {
} }
extension AssistantSchemas { public protocol MailIntent {
} }
extension AssistantSchemas { public protocol Model {
} }
extension AssistantSchemas { public protocol PhotosEntity {
} }
extension AssistantSchemas { public protocol PhotosEnum {
} }
extension AssistantSchemas { public protocol PhotosIntent {
} }
extension AssistantSchemas { public protocol PresentationEntity {
} }
extension AssistantSchemas { public protocol PresentationIntent {
} }
extension AssistantSchemas { public protocol ReaderEntity {
} }
extension AssistantSchemas { public protocol ReaderEnum {
} }
extension AssistantSchemas { public protocol ReaderIntent {
} }
extension AssistantSchemas { public protocol SpreadsheetEntity {
} }
extension AssistantSchemas { public protocol SpreadsheetIntent {
} }
extension AssistantSchemas { public protocol SystemIntent {
} }
extension AssistantSchemas { public protocol VisualIntelligenceIntent {
} }
extension AssistantSchemas { public protocol WhiteboardEntity {
} }
extension AssistantSchemas { public protocol WhiteboardEnum {
} }
extension AssistantSchemas { public protocol WhiteboardIntent {
} }
extension AssistantSchemas { public protocol WordProcessorEntity {
} }
extension AssistantSchemas { public protocol WordProcessorIntent {
} }
extension AssistantSchemas { public struct EntitySchema: @unchecked Sendable {
  init() {}
} }
extension AssistantSchemas { public struct EnumSchema: @unchecked Sendable {
  init() {}
} }
extension AssistantSchemas { public struct IntentSchema: @unchecked Sendable {
  init() {}
} }
public protocol SnippetIntent {
  static func reload()
}
extension SnippetIntent {
  public static func reload() {  }
}
public protocol SnippetRepresentableEntity {
  static var snippet: Self.Body { get }
  associatedtype Body
}
public struct CardSnippet: @unchecked Sendable {
  init() {}
}
public struct CardSnippetContext: @unchecked Sendable {
  private var _family: CardSnippetFamily?; public var family: CardSnippetFamily { get { _family ?? CardSnippetFamily() } set { _family = newValue } }
  init() {}
}
public struct CardSnippetFamily: @unchecked Sendable {
  private var _which = ""
  public static var standard: CardSnippetFamily { var it = CardSnippetFamily(); it._which = "standard"; return it }
  public static var compact: CardSnippetFamily { var it = CardSnippetFamily(); it._which = "compact"; return it }
  init() {}
}
public protocol EntitySnippetContent {
  associatedtype Entity
}
public enum EntitySnippetContentBuilder: Sendable {
}
public struct AppEntityUIElement: @unchecked Sendable {
  public var bounds: CGRect = .zero
  private var _identifier: EntityIdentifier?; public var identifier: EntityIdentifier { get { _identifier ?? EntityIdentifier() } set { _identifier = newValue } }
  private var _state: AppEntityUIElement.State?; public var state: AppEntityUIElement.State { get { _state ?? AppEntityUIElement.State() } set { _state = newValue } }
  public var subelements: [AppEntityUIElement] = []
  public init<Entity>(_ a: Entity, bounds: CGRect, state: AppEntityUIElement.State, subelements: [AppEntityUIElement]) { self.bounds = bounds; self.state = state; self.subelements = subelements }
  public init(identifier: EntityIdentifier, bounds: CGRect, state: AppEntityUIElement.State, subelements: [AppEntityUIElement]) { self.identifier = identifier; self.bounds = bounds; self.state = state; self.subelements = subelements }
  init() {}
}
extension AppEntityUIElement { public struct State: @unchecked Sendable {
  public var isSelected: Bool = false
  public init(isSelected: Bool) { self.isSelected = isSelected }
  init() {}
} }
public struct AppEntityUIElementsContext: @unchecked Sendable {
  public var bounds: CGRect = .zero
  init() {}
}
extension AppEntityUIElementsContext { public enum ElementsRequest: Sendable {
  case selected
  case visible(rect: CGRect)
} }
public protocol TargetContentProvidingIntent {
  var contentIdentifier: String { get }
}
extension TargetContentProvidingIntent {
  public var contentIdentifier: String { "" }
}
public protocol UISceneAppIntent {
  var contentIdentifier: String { get }
}
extension UISceneAppIntent {
  public var contentIdentifier: String { "" }
}
public protocol AppIntentSceneDelegate: NSObjectProtocol {
}
extension AppIntentSceneDelegate {
}
public struct EmptySnippetIntent: @unchecked Sendable {
  init() {}
}
public struct IntentDonationManager: @unchecked Sendable {
  private var _which = ""
  public static var shared: IntentDonationManager { var it = IntentDonationManager(); it._which = "shared"; return it }
  init() {}
  public func donate(intent: some AppIntent) -> IntentDonationIdentifier { _idle(); return IntentDonationIdentifier() }
  public func donate(intent: some AppIntent) async throws -> IntentDonationIdentifier { throw _unavailable() }
  public func donate(intent: some AppIntent, result: some IntentResult) async throws -> IntentDonationIdentifier { throw _unavailable() }
  public func donate(intent: some AppIntent, result: some IntentResult) -> IntentDonationIdentifier { _idle(); return IntentDonationIdentifier() }
  public func deleteDonations(matching: IntentDonationMatchingPredicate) async throws -> [IntentDonationIdentifier] { throw _unavailable() }
}
public struct IntentDonationMatchingPredicate: @unchecked Sendable {
  init() {}
  public static func donationIdentifier(_ a: IntentDonationIdentifier) -> IntentDonationMatchingPredicate { _idle(); return IntentDonationMatchingPredicate() }
  public static func entityIdentifier(_ a: EntityIdentifier) -> IntentDonationMatchingPredicate { _idle(); return IntentDonationMatchingPredicate() }
  public static func intentType(_ a: any AppIntent.Type, entityIdentifier: EntityIdentifier? = nil) -> IntentDonationMatchingPredicate { _idle(); return IntentDonationMatchingPredicate() }
  public static func donationIdentifiers(_ a: [IntentDonationIdentifier]) -> IntentDonationMatchingPredicate { _idle(); return IntentDonationMatchingPredicate() }
  public static func entityIdentifiers(_ a: [EntityIdentifier]) -> IntentDonationMatchingPredicate { _idle(); return IntentDonationMatchingPredicate() }
}
public struct RelevantIntent: @unchecked Sendable {
  init() {}
}
open class RelevantIntentManager: NSObject, @unchecked Sendable {
  public static let shared: RelevantIntentManager = RelevantIntentManager()
  open func updateRelevantIntents(_ a: [RelevantIntent]) async throws { throw _unavailable() }
}
public struct RelevantEntities: @unchecked Sendable {
  private var _which = ""
  public static var shared: RelevantEntities { var it = RelevantEntities(); it._which = "shared"; return it }
  init() {}
  public func updateEntities(_ a: [any AppEntity], for b: AppEntityContext) async throws { throw _unavailable() }
  public func removeAllEntities() async throws { throw _unavailable() }
  public func removeAllEntities(for a: AppEntityContext) async throws { throw _unavailable() }
  public func removeEntities(_ a: [any AppEntity]) async throws { throw _unavailable() }
  public func removeEntities(_ a: [any AppEntity], from: AppEntityContext) async throws { throw _unavailable() }
}
public struct AppEntityContext: @unchecked Sendable {
  init() {}
  public static func audio(_ a: AudioContext) -> AppEntityContext { _idle(); return AppEntityContext() }
}
public struct AudioContext: @unchecked Sendable {
  private var _which = ""
  public static var nowPlaying: AudioContext { var it = AudioContext(); it._which = "nowPlaying"; return it }
  public static var workout: AudioContext { var it = AudioContext(); it._which = "workout"; return it }
  init() {}
  public static func workout(intensityLevel: AudioContext.WorkoutIntensityLevel) -> AudioContext { _idle(); return AudioContext() }
}
extension AudioContext { public struct WorkoutIntensityLevel: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let high = WorkoutIntensityLevel(rawValue: 1 << 0)
  public static let low = WorkoutIntensityLevel(rawValue: 1 << 1)
  public static let medium = WorkoutIntensityLevel(rawValue: 1 << 2)
} }
public struct AppIntentTraits: @unchecked Sendable {
  private var _which = ""
  public static var tool: AppIntentTraits { var it = AppIntentTraits(); it._which = "tool"; return it }
  init() {}
}
public struct IntentVisibility: @unchecked Sendable {
  private var _which = ""
  public static var `default`: IntentVisibility { var it = IntentVisibility(); it._which = "default"; return it }
  public static var `internal`: IntentVisibility { var it = IntentVisibility(); it._which = "internal"; return it }
  init() {}
}
public protocol ToolIntent {
}
public protocol GenerableEntity {
}
public struct AppEntityTraits: @unchecked Sendable {
  private var _which = ""
  public static var generable: AppEntityTraits { var it = AppEntityTraits(); it._which = "generable"; return it }
  init() {}
}
public protocol UITableViewAppIntentsDataSource {
}
extension UITableViewAppIntentsDataSource {
}
public protocol NSTableViewAppIntentsDataSource {
}
extension NSTableViewAppIntentsDataSource {
}
public protocol UICollectionViewAppIntentsDataSource {
}
extension UICollectionViewAppIntentsDataSource {
}
public protocol NSCollectionViewAppIntentsDataSource {
}
extension NSCollectionViewAppIntentsDataSource {
}
extension AppShortcutsProvider {
  public static var appShortcuts: [AppShortcut] { [] }
}
extension AppShortcutPhrase {
}
public struct NegativeAppShortcutPhrase: @unchecked Sendable {
  public init(_ a: String) {  }
  init() {}
}
extension NegativeAppShortcutPhrase { public struct StringInterpolation: @unchecked Sendable {
  init() {}
  public func appendInterpolation(_ a: AppShortcutPhraseToken) { _idle() }
} }
public struct NegativeAppShortcutPhrases: @unchecked Sendable {
  public init(phrases: [NegativeAppShortcutPhrase]) {  }
  init() {}
}
public protocol AppShortcutsContent {
  var appShortcuts: [AppShortcut] { get }
}
extension AppShortcutsContent {
  public var appShortcuts: [AppShortcut] { [] }
}
public struct AppShortcutOptionsCollection: @unchecked Sendable {
  init() {}
}
public protocol AppShortcutOptionsCollectionProtocol {
  associatedtype Provider
  var dynamicOptionsProvider: Self.Provider { get }
  var systemImageName: String? { get }
  var title: LocalizedStringResource { get }
}
extension AppShortcutOptionsCollectionProtocol {
  public var systemImageName: String? { nil }
}
public protocol AppShortcutOptionsCollectionSpecification {
  associatedtype Value
}
public enum AppShortcutOptionsCollectionSpecificationBuilder: Sendable {
}
public struct AppShortcutParameterPresentation: @unchecked Sendable {
  init() {}
}
public struct AppShortcutParameterPresentationSummary: @unchecked Sendable {
  init() {}
}
public struct AppShortcutParameterPresentationSummaryString: @unchecked Sendable {
  public init(_ a: String) {  }
  init() {}
}
public struct AppShortcutParameterPresentationTitle: @unchecked Sendable {
  init() {}
}
public struct AppShortcutParameterPresentationTitleString: @unchecked Sendable {
  public init(_ a: String) {  }
  init() {}
}
public struct ShortcutsLink: @unchecked Sendable {
  public init(action: @escaping () -> Void) {  }
  init() {}
}
public struct ShortcutsLinkStyle: @unchecked Sendable {
  private var _which = ""
  public static var automatic: ShortcutsLinkStyle { var it = ShortcutsLinkStyle(); it._which = "automatic"; return it }
  public static var automaticOutline: ShortcutsLinkStyle { var it = ShortcutsLinkStyle(); it._which = "automaticOutline"; return it }
  public static var dark: ShortcutsLinkStyle { var it = ShortcutsLinkStyle(); it._which = "dark"; return it }
  public static var darkOutline: ShortcutsLinkStyle { var it = ShortcutsLinkStyle(); it._which = "darkOutline"; return it }
  public static var light: ShortcutsLinkStyle { var it = ShortcutsLinkStyle(); it._which = "light"; return it }
  public static var lightOutline: ShortcutsLinkStyle { var it = ShortcutsLinkStyle(); it._which = "lightOutline"; return it }
  init() {}
}
public struct SiriTipViewStyle: @unchecked Sendable {
  private var _which = ""
  public static var automatic: SiriTipViewStyle { var it = SiriTipViewStyle(); it._which = "automatic"; return it }
  public static var dark: SiriTipViewStyle { var it = SiriTipViewStyle(); it._which = "dark"; return it }
  public static var light: SiriTipViewStyle { var it = SiriTipViewStyle(); it._which = "light"; return it }
  init() {}
}
public struct SiriTipView: @unchecked Sendable {
  init() {}
}
public struct ConfirmationActionName: @unchecked Sendable {
  private var _which = ""
  public static var add: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "add"; return it }
  public static var addData: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "addData"; return it }
  public static var book: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "book"; return it }
  public static var buy: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "buy"; return it }
  public static var call: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "call"; return it }
  public static var checkIn: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "checkIn"; return it }
  public static var `continue`: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "continue"; return it }
  public static var create: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "create"; return it }
  public static var `do`: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "do"; return it }
  public static var download: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "download"; return it }
  public static var filter: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "filter"; return it }
  public static var find: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "find"; return it }
  public static var get: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "get"; return it }
  public static var go: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "go"; return it }
  public static var log: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "log"; return it }
  public static var open: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "open"; return it }
  public static var order: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "order"; return it }
  public static var pay: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "pay"; return it }
  public static var play: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "play"; return it }
  public static var playSound: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "playSound"; return it }
  public static var post: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "post"; return it }
  public static var request: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "request"; return it }
  public static var run: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "run"; return it }
  public static var search: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "search"; return it }
  public static var send: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "send"; return it }
  public static var set: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "set"; return it }
  public static var share: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "share"; return it }
  public static var start: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "start"; return it }
  public static var startNavigation: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "startNavigation"; return it }
  public static var toggle: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "toggle"; return it }
  public static var turnOff: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "turnOff"; return it }
  public static var turnOn: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "turnOn"; return it }
  public static var view: ConfirmationActionName { var it = ConfirmationActionName(); it._which = "view"; return it }
  init() {}
  public static func custom(acceptLabel: LocalizedStringResource, acceptAlternatives: [LocalizedStringResource], denyLabel: LocalizedStringResource, denyAlternatives: [LocalizedStringResource], destructive: Bool) -> ConfirmationActionName { _idle(); return ConfirmationActionName() }
}
public protocol StartDiveIntent {
}
public protocol StartWorkoutIntent {
  associatedtype WorkoutStyle
  var workoutStyle: Self.WorkoutStyle { get }
  static var suggestedWorkouts: [Self] { get }
  static func invalidateSuggestedWorkouts()
}
extension StartWorkoutIntent {
  public static var suggestedWorkouts: [Self] { [] }
  public static func invalidateSuggestedWorkouts() {  }
}
public protocol PauseWorkoutIntent {
}
public protocol ResumeWorkoutIntent {
}
public protocol SetFocusFilterIntent {
  static var current: Self { get }
  static func suggestedFocusFilters(for a: FocusFilterSuggestionContext) async -> [Self]
  var appContext: FocusFilterAppContext { get }
  static func invalidateFocusFilterAppContext()
}
extension SetFocusFilterIntent {
  public static func suggestedFocusFilters(for a: FocusFilterSuggestionContext) async -> [Self] { [] }
  public static func invalidateFocusFilterAppContext() {  }
}
public struct FocusFilterAppContext: @unchecked Sendable {
  public var notificationFilterPredicate: NSPredicate? = nil
  public var targetContentIdentifierPrefix: String? = nil
  public init(notificationFilterPredicate: NSPredicate? = nil) { self.notificationFilterPredicate = notificationFilterPredicate }
  public init(notificationFilterPredicate: NSPredicate? = nil, targetContentIdentifierPrefix: String? = nil) { self.notificationFilterPredicate = notificationFilterPredicate; self.targetContentIdentifierPrefix = targetContentIdentifierPrefix }
  init() {}
}
public struct FocusFilterSuggestionContext: @unchecked Sendable {
  init() {}
}
public enum SetFocusFilterIntentError: Swift.Error, Sendable {
  case missingParameterValue
  case notFound
}
extension AppIntentError {
}
public protocol CustomAppIntentErrorConvertible {
  var appIntentError: AppIntentError { get }
}
public protocol AudioStartingIntent {
}
extension ForegroundContinuableIntent {
  @discardableResult public func requestToContinueInForeground<ResultValue>(_ a: IntentDialog?, continuation: @escaping () async throws -> ResultValue) async throws -> ResultValue { throw _unavailable() }
}
public protocol LiveActivityStartingIntent {
}
