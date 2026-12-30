// The names of Apple's WeatherKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreLocation

func _missing<T>(_ what: String = #function) -> T { fatalError("WeatherKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct Weather: @unchecked Sendable {
  private var _availability: WeatherAvailability?; public var availability: WeatherAvailability { get { _availability ?? WeatherAvailability() } set { _availability = newValue } }
  private var _currentWeather: CurrentWeather?; public var currentWeather: CurrentWeather { get { _currentWeather ?? CurrentWeather() } set { _currentWeather = newValue } }
  private var _dailyForecast: Forecast<DayWeather>?; public var dailyForecast: Forecast<DayWeather> { get { _dailyForecast ?? _missing() } set { _dailyForecast = newValue } }
  private var _hourlyForecast: Forecast<HourWeather>?; public var hourlyForecast: Forecast<HourWeather> { get { _hourlyForecast ?? _missing() } set { _hourlyForecast = newValue } }
  public var minuteForecast: Forecast<MinuteWeather>? = nil
  public var weatherAlerts: [WeatherAlert]? = nil
  init() {}
}
open class WeatherService: NSObject, @unchecked Sendable {
  public static let shared: WeatherService = WeatherService()
  private var _attribution: WeatherAttribution?; open var attribution: WeatherAttribution { get { if let it = _attribution { return it }; let it: WeatherAttribution = WeatherAttribution(); _attribution = it; return it } set { _attribution = newValue } }
  open func weather(for a: CLLocation) async throws -> Weather { throw _unavailable() }
  open func weather<T1, T2>(for a: CLLocation, including: WeatherQuery<T1>, _ c: WeatherQuery<T2>) async throws -> (T1, T2) { throw _unavailable() }
  open func weather<T1, T2, T3>(for a: CLLocation, including: WeatherQuery<T1>, _ c: WeatherQuery<T2>, _ d: WeatherQuery<T3>) async throws -> (T1, T2, T3) { throw _unavailable() }
  open func weather<T1, T2, T3, T4>(for a: CLLocation, including: WeatherQuery<T1>, _ c: WeatherQuery<T2>, _ d: WeatherQuery<T3>, _ e: WeatherQuery<T4>) async throws -> (T1, T2, T3, T4) { throw _unavailable() }
  open func weather<T1, T2, T3, T4, T5>(for a: CLLocation, including: WeatherQuery<T1>, _ c: WeatherQuery<T2>, _ d: WeatherQuery<T3>, _ e: WeatherQuery<T4>, _ f: WeatherQuery<T5>) async throws -> (T1, T2, T3, T4, T5) { throw _unavailable() }
  open func weather<T1, T2, T3, T4, T5, T6>(for a: CLLocation, including: WeatherQuery<T1>, _ c: WeatherQuery<T2>, _ d: WeatherQuery<T3>, _ e: WeatherQuery<T4>, _ f: WeatherQuery<T5>, _ g: WeatherQuery<T6>) async throws -> (T1, T2, T3, T4, T5, T6) { throw _unavailable() }
  open func dailyStatistics<each T>(for a: CLLocation, forDaysIn: DateInterval, including: repeat DailyWeatherStatisticsQuery<each T>) async throws -> (repeat DailyWeatherStatistics<each T>) { throw _unavailable() }
  open func dailyStatistics<each T>(for a: CLLocation, including: repeat DailyWeatherStatisticsQuery<each T>) async throws -> (repeat DailyWeatherStatistics<each T>) { throw _unavailable() }
  open func dailyStatistics<each T>(for a: CLLocation, startDay: Int, endDay: Int, including: repeat DailyWeatherStatisticsQuery<each T>) async throws -> (repeat DailyWeatherStatistics<each T>) { throw _unavailable() }
  open func dailySummary<each T>(for a: CLLocation, forDaysIn: DateInterval, including: repeat DailyWeatherSummaryQuery<each T>) async throws -> (repeat DailyWeatherSummary<each T>) { throw _unavailable() }
  open func dailySummary<each T>(for a: CLLocation, including: repeat DailyWeatherSummaryQuery<each T>) async throws -> (repeat DailyWeatherSummary<each T>) { throw _unavailable() }
  open func hourlyStatistics<each T>(for a: CLLocation, forHoursIn: DateInterval, including: repeat HourlyWeatherStatisticsQuery<each T>) async throws -> (repeat HourlyWeatherStatistics<each T>) { throw _unavailable() }
  open func hourlyStatistics<each T>(for a: CLLocation, including: repeat HourlyWeatherStatisticsQuery<each T>) async throws -> (repeat HourlyWeatherStatistics<each T>) { throw _unavailable() }
  open func hourlyStatistics<each T>(for a: CLLocation, startHour: Int, endHour: Int, including: repeat HourlyWeatherStatisticsQuery<each T>) async throws -> (repeat HourlyWeatherStatistics<each T>) { throw _unavailable() }
  open func monthlyStatistics<each T>(for a: CLLocation, forMonthsIn: DateInterval, including: repeat MonthlyWeatherStatisticsQuery<each T>) async throws -> (repeat MonthlyWeatherStatistics<each T>) { throw _unavailable() }
  open func monthlyStatistics<each T>(for a: CLLocation, including: repeat MonthlyWeatherStatisticsQuery<each T>) async throws -> (repeat MonthlyWeatherStatistics<each T>) { throw _unavailable() }
  open func monthlyStatistics<each T>(for a: CLLocation, startMonth: Int, endMonth: Int, including: repeat MonthlyWeatherStatisticsQuery<each T>) async throws -> (repeat MonthlyWeatherStatistics<each T>) { throw _unavailable() }
  open func weather<T>(for a: CLLocation, including: WeatherQuery<T>) async throws -> T { throw _unavailable() }
  open func weather<each T>(for a: CLLocation, including: repeat WeatherQuery<each T>) async throws -> (repeat each T) { throw _unavailable() }
}
public struct WeatherQuery<T>: @unchecked Sendable {
  public static var alerts: WeatherQuery<[WeatherAlert]?> { _missing() }
  public static var availability: WeatherQuery<WeatherAvailability> { _missing() }
  public static var current: WeatherQuery<CurrentWeather> { _missing() }
  public static var daily: WeatherQuery<Forecast<DayWeather>> { _missing() }
  public static var hourly: WeatherQuery<Forecast<HourWeather>> { _missing() }
  public static var minute: WeatherQuery<Forecast<MinuteWeather>?> { _missing() }
  public static var changes: WeatherQuery<WeatherChanges?> { _missing() }
  public static var historicalComparisons: WeatherQuery<HistoricalComparisons?> { _missing() }
  init() {}
  public static func daily(startDate: Date, endDate: Date) -> WeatherQuery<T> { _missing("daily") }
  public static func hourly(startDate: Date, endDate: Date) -> WeatherQuery<T> { _missing("hourly") }
}
public struct CurrentWeather: @unchecked Sendable {
  private var _apparentTemperature: Measurement<UnitTemperature>?; public var apparentTemperature: Measurement<UnitTemperature> { get { _apparentTemperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _apparentTemperature = newValue } }
  private var _dewPoint: Measurement<UnitTemperature>?; public var dewPoint: Measurement<UnitTemperature> { get { _dewPoint ?? Measurement(value: 0, unit: .baseUnit()) } set { _dewPoint = newValue } }
  public var humidity: Double = 0
  private var _temperature: Measurement<UnitTemperature>?; public var temperature: Measurement<UnitTemperature> { get { _temperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _temperature = newValue } }
  private var _pressure: Measurement<UnitPressure>?; public var pressure: Measurement<UnitPressure> { get { _pressure ?? Measurement(value: 0, unit: .baseUnit()) } set { _pressure = newValue } }
  public var pressureTrend: PressureTrend = .falling
  private var _wind: Wind?; public var wind: Wind { get { _wind ?? Wind() } set { _wind = newValue } }
  public var cloudCover: Double = 0
  public var condition: WeatherCondition = .blowingDust
  public var date: Date = Date(timeIntervalSince1970: 0)
  public var isDaylight: Bool = false
  private var _uvIndex: UVIndex?; public var uvIndex: UVIndex { get { _uvIndex ?? UVIndex() } set { _uvIndex = newValue } }
  private var _visibility: Measurement<UnitLength>?; public var visibility: Measurement<UnitLength> { get { _visibility ?? Measurement(value: 0, unit: .baseUnit()) } set { _visibility = newValue } }
  private var _metadata: WeatherMetadata?; public var metadata: WeatherMetadata { get { _metadata ?? WeatherMetadata() } set { _metadata = newValue } }
  public var symbolName: String = ""
  private var _cloudCoverByAltitude: CloudCoverByAltitude?; public var cloudCoverByAltitude: CloudCoverByAltitude { get { _cloudCoverByAltitude ?? CloudCoverByAltitude() } set { _cloudCoverByAltitude = newValue } }
  private var _precipitationIntensity: Measurement<UnitSpeed>?; public var precipitationIntensity: Measurement<UnitSpeed> { get { _precipitationIntensity ?? Measurement(value: 0, unit: .baseUnit()) } set { _precipitationIntensity = newValue } }
  init() {}
}
public struct WeatherAttribution: @unchecked Sendable {
  public var combinedMarkDarkURL: URL = URL(fileURLWithPath: "/")
  public var combinedMarkLightURL: URL = URL(fileURLWithPath: "/")
  public var legalPageURL: URL = URL(fileURLWithPath: "/")
  public var serviceName: String = ""
  public var squareMarkURL: URL = URL(fileURLWithPath: "/")
  public var legalAttributionText: String = ""
  init() {}
}
public struct WeatherMetadata: @unchecked Sendable {
  public var date: Date = Date(timeIntervalSince1970: 0)
  public var expirationDate: Date = Date(timeIntervalSince1970: 0)
  private var _location: CLLocation?; public var location: CLLocation { get { _location ?? CLLocation(latitude: 0, longitude: 0) } set { _location = newValue } }
  init() {}
}
public enum WeatherSeverity: Sendable {
  case minor
  case moderate
  case severe
  case extreme
  case unknown
  public var accessibilityDescription: String { "" }
}
public enum Precipitation: Sendable {
  case hail
  case mixed
  case rain
  case sleet
  case snow
  case none
  public var accessibilityDescription: String { "" }
}
public enum PressureTrend: Sendable {
  case falling
  case rising
  case steady
  public var accessibilityDescription: String { "" }
}
public struct UVIndex: @unchecked Sendable {
  public var category: UVIndex.ExposureCategory = .extreme
  public var value: Int = 0
  init() {}
}
extension UVIndex { public enum ExposureCategory: Sendable {
  case extreme
  case high
  case low
  case moderate
  case veryHigh
  public var accessibilityDescription: String { "" }
  public var rangeValue: ClosedRange<Int> { _missing() }
} }
public struct Wind: @unchecked Sendable {
  public var compassDirection: Wind.CompassDirection = .east
  private var _direction: Measurement<UnitAngle>?; public var direction: Measurement<UnitAngle> { get { _direction ?? Measurement(value: 0, unit: .baseUnit()) } set { _direction = newValue } }
  public var gust: Measurement<UnitSpeed>? = nil
  private var _speed: Measurement<UnitSpeed>?; public var speed: Measurement<UnitSpeed> { get { _speed ?? Measurement(value: 0, unit: .baseUnit()) } set { _speed = newValue } }
  init() {}
}
extension Wind { public enum CompassDirection: Sendable {
  case east
  case eastNortheast
  case eastSoutheast
  case north
  case northNortheast
  case northNorthwest
  case northeast
  case northwest
  case south
  case southSoutheast
  case southSouthwest
  case southeast
  case southwest
  case west
  case westNorthwest
  case westSouthwest
  public var abbreviation: String { "" }
  public var accessibilityDescription: String { "" }
} }
public enum WeatherCondition: Sendable, CaseIterable {
  case blowingDust
  case clear
  case cloudy
  case foggy
  case haze
  case mostlyClear
  case mostlyCloudy
  case partlyCloudy
  case smoky
  case breezy
  case windy
  case drizzle
  case heavyRain
  case isolatedThunderstorms
  case rain
  case sunShowers
  case scatteredThunderstorms
  case strongStorms
  case thunderstorms
  case frigid
  case hail
  case hot
  case flurries
  case sleet
  case snow
  case sunFlurries
  case wintryMix
  case blizzard
  case blowingSnow
  case freezingDrizzle
  case freezingRain
  case heavySnow
  case hurricane
  case tropicalStorm
  public var accessibilityDescription: String { "" }
}
public struct WeatherAlert: @unchecked Sendable {
  private var _metadata: WeatherMetadata?; public var metadata: WeatherMetadata { get { _metadata ?? WeatherMetadata() } set { _metadata = newValue } }
  public var region: String? = nil
  public var severity: WeatherSeverity = .unknown
  public var summary: String = ""
  public var detailsURL: URL = URL(fileURLWithPath: "/")
  public var source: String = ""
  init() {}
}
public struct WeatherAvailability: @unchecked Sendable {
  public var alertAvailability: WeatherAvailability.AvailabilityKind = .unknown
  public var minuteAvailability: WeatherAvailability.AvailabilityKind = .unknown
  init() {}
}
extension WeatherAvailability { public enum AvailabilityKind: Sendable {
  case available
  case temporarilyUnavailable
  case unknown
  case unsupported
} }
public struct Forecast<Element: Decodable & Encodable & Equatable & Sendable>: Equatable, Codable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public var endIndex: Int { forecast.count }
  public var forecast: [Element] = []
  private var _metadata: WeatherMetadata?; public var metadata: WeatherMetadata { get { _metadata ?? WeatherMetadata() } set { _metadata = newValue } }
  public var startIndex: Int { 0 }
  public var summary: String = ""
  init() {}
}
public struct MinuteWeather: @unchecked Sendable, Codable, Equatable {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public var precipitation: Precipitation = .none
  public var precipitationChance: Double = 0
  private var _precipitationIntensity: Measurement<UnitSpeed>?; public var precipitationIntensity: Measurement<UnitSpeed> { get { _precipitationIntensity ?? Measurement(value: 0, unit: .baseUnit()) } set { _precipitationIntensity = newValue } }
  public var date: Date = Date(timeIntervalSince1970: 0)
  init() {}
}
public struct HourWeather: @unchecked Sendable, Codable, Equatable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  private var _apparentTemperature: Measurement<UnitTemperature>?; public var apparentTemperature: Measurement<UnitTemperature> { get { _apparentTemperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _apparentTemperature = newValue } }
  public var humidity: Double = 0
  private var _temperature: Measurement<UnitTemperature>?; public var temperature: Measurement<UnitTemperature> { get { _temperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _temperature = newValue } }
  private var _dewPoint: Measurement<UnitTemperature>?; public var dewPoint: Measurement<UnitTemperature> { get { _dewPoint ?? Measurement(value: 0, unit: .baseUnit()) } set { _dewPoint = newValue } }
  private var _pressure: Measurement<UnitPressure>?; public var pressure: Measurement<UnitPressure> { get { _pressure ?? Measurement(value: 0, unit: .baseUnit()) } set { _pressure = newValue } }
  public var pressureTrend: PressureTrend = .falling
  public var cloudCover: Double = 0
  public var condition: WeatherCondition = .blowingDust
  public var isDaylight: Bool = false
  private var _visibility: Measurement<UnitLength>?; public var visibility: Measurement<UnitLength> { get { _visibility ?? Measurement(value: 0, unit: .baseUnit()) } set { _visibility = newValue } }
  private var _uvIndex: UVIndex?; public var uvIndex: UVIndex { get { _uvIndex ?? UVIndex() } set { _uvIndex = newValue } }
  private var _wind: Wind?; public var wind: Wind { get { _wind ?? Wind() } set { _wind = newValue } }
  public var date: Date = Date(timeIntervalSince1970: 0)
  public var precipitation: Precipitation = .none
  public var precipitationChance: Double = 0
  public var symbolName: String = ""
  private var _cloudCoverByAltitude: CloudCoverByAltitude?; public var cloudCoverByAltitude: CloudCoverByAltitude { get { _cloudCoverByAltitude ?? CloudCoverByAltitude() } set { _cloudCoverByAltitude = newValue } }
  private var _precipitationAmount: Measurement<UnitLength>?; public var precipitationAmount: Measurement<UnitLength> { get { _precipitationAmount ?? Measurement(value: 0, unit: .baseUnit()) } set { _precipitationAmount = newValue } }
  private var _snowfallAmount: Measurement<UnitLength>?; public var snowfallAmount: Measurement<UnitLength> { get { _snowfallAmount ?? Measurement(value: 0, unit: .baseUnit()) } set { _snowfallAmount = newValue } }
  init() {}
}
public struct DayWeather: @unchecked Sendable, Codable, Equatable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  private var _highTemperature: Measurement<UnitTemperature>?; public var highTemperature: Measurement<UnitTemperature> { get { _highTemperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _highTemperature = newValue } }
  private var _lowTemperature: Measurement<UnitTemperature>?; public var lowTemperature: Measurement<UnitTemperature> { get { _lowTemperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _lowTemperature = newValue } }
  public var precipitation: Precipitation = .none
  public var precipitationChance: Double = 0
  private var _rainfallAmount: Measurement<UnitLength>?; public var rainfallAmount: Measurement<UnitLength> { get { _rainfallAmount ?? Measurement(value: 0, unit: .baseUnit()) } set { _rainfallAmount = newValue } }
  private var _snowfallAmount: Measurement<UnitLength>?; public var snowfallAmount: Measurement<UnitLength> { get { _snowfallAmount ?? Measurement(value: 0, unit: .baseUnit()) } set { _snowfallAmount = newValue } }
  private var _moon: MoonEvents?; public var moon: MoonEvents { get { _moon ?? MoonEvents() } set { _moon = newValue } }
  private var _sun: SunEvents?; public var sun: SunEvents { get { _sun ?? SunEvents() } set { _sun = newValue } }
  private var _wind: Wind?; public var wind: Wind { get { _wind ?? Wind() } set { _wind = newValue } }
  public var date: Date = Date(timeIntervalSince1970: 0)
  public var condition: WeatherCondition = .blowingDust
  private var _uvIndex: UVIndex?; public var uvIndex: UVIndex { get { _uvIndex ?? UVIndex() } set { _uvIndex = newValue } }
  public var symbolName: String = ""
  private var _daytimeForecast: DayPartForecast?; public var daytimeForecast: DayPartForecast { get { _daytimeForecast ?? DayPartForecast() } set { _daytimeForecast = newValue } }
  public var highTemperatureTime: Date? = nil
  public var highWindSpeed: Measurement<UnitSpeed>? = nil
  public var lowTemperatureTime: Date? = nil
  public var maximumHumidity: Double = 0
  public var maximumVisibility: Double = 0
  public var minimumHumidity: Double = 0
  public var minimumVisibility: Double = 0
  private var _overnightForecast: DayPartForecast?; public var overnightForecast: DayPartForecast { get { _overnightForecast ?? DayPartForecast() } set { _overnightForecast = newValue } }
  private var _precipitationAmount: Measurement<UnitLength>?; public var precipitationAmount: Measurement<UnitLength> { get { _precipitationAmount ?? Measurement(value: 0, unit: .baseUnit()) } set { _precipitationAmount = newValue } }
  private var _precipitationAmountByType: PrecipitationAmountByType?; public var precipitationAmountByType: PrecipitationAmountByType { get { _precipitationAmountByType ?? PrecipitationAmountByType() } set { _precipitationAmountByType = newValue } }
  public var restOfDayForecast: DayPartForecast? = nil
  init() {}
}
public struct SunEvents: @unchecked Sendable {
  public var astronomicalDawn: Date? = nil
  public var astronomicalDusk: Date? = nil
  public var civilDawn: Date? = nil
  public var civilDusk: Date? = nil
  public var nauticalDawn: Date? = nil
  public var nauticalDusk: Date? = nil
  public var solarMidnight: Date? = nil
  public var solarNoon: Date? = nil
  public var sunrise: Date? = nil
  public var sunset: Date? = nil
  init() {}
}
public struct MoonEvents: @unchecked Sendable {
  public var moonrise: Date? = nil
  public var moonset: Date? = nil
  public var phase: MoonPhase = .firstQuarter
  init() {}
}
public enum MoonPhase: Sendable {
  case firstQuarter
  case full
  case lastQuarter
  case new
  case waningCrescent
  case waningGibbous
  case waxingCrescent
  case waxingGibbous
  public var accessibilityDescription: String { "" }
  public var symbolName: String { "" }
}
public enum WeatherError: Swift.Error, Sendable {
  case permissionDenied
  case unknown
  public var errorDescription: String? { nil }
  public var failureReason: String? { nil }
  public var helpAnchor: String? { nil }
  public var recoverySuggestion: String? { nil }
}
public struct CloudCoverByAltitude: @unchecked Sendable {
  public var high: Double = 0
  public var low: Double = 0
  public var medium: Double = 0
  init() {}
}
public struct DailyWeatherStatistics<T: Decodable & Encodable & Equatable & Sendable>: @unchecked Sendable {
  public var baselineStartDate: Date = Date(timeIntervalSince1970: 0)
  public var days: [T] = []
  public var endIndex: Int = 0
  private var _metadata: WeatherMetadata?; public var metadata: WeatherMetadata { get { _metadata ?? WeatherMetadata() } set { _metadata = newValue } }
  public var startIndex: Int = 0
  init() {}
}
public struct DailyWeatherStatisticsQuery<T>: @unchecked Sendable {
  public static var precipitation: DailyWeatherStatisticsQuery<DayPrecipitationStatistics> { _missing() }
  public static var temperature: DailyWeatherStatisticsQuery<DayTemperatureStatistics> { _missing() }
  init() {}
}
public struct DailyWeatherSummary<T: Decodable & Encodable & Equatable & Sendable>: @unchecked Sendable {
  public var days: [T] = []
  public var endIndex: Int = 0
  private var _metadata: WeatherMetadata?; public var metadata: WeatherMetadata { get { _metadata ?? WeatherMetadata() } set { _metadata = newValue } }
  public var startIndex: Int = 0
  init() {}
}
public struct DailyWeatherSummaryQuery<T>: @unchecked Sendable {
  public static var precipitation: DailyWeatherSummaryQuery<DayPrecipitationSummary> { _missing() }
  public static var temperature: DailyWeatherSummaryQuery<DayTemperatureSummary> { _missing() }
  init() {}
}
public struct DayPartForecast: @unchecked Sendable {
  public var cloudCover: Double = 0
  private var _cloudCoverByAltitude: CloudCoverByAltitude?; public var cloudCoverByAltitude: CloudCoverByAltitude { get { _cloudCoverByAltitude ?? CloudCoverByAltitude() } set { _cloudCoverByAltitude = newValue } }
  public var condition: WeatherCondition = .blowingDust
  private var _highTemperature: Measurement<UnitTemperature>?; public var highTemperature: Measurement<UnitTemperature> { get { _highTemperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _highTemperature = newValue } }
  private var _highWindSpeed: Measurement<UnitSpeed>?; public var highWindSpeed: Measurement<UnitSpeed> { get { _highWindSpeed ?? Measurement(value: 0, unit: .baseUnit()) } set { _highWindSpeed = newValue } }
  private var _lowTemperature: Measurement<UnitTemperature>?; public var lowTemperature: Measurement<UnitTemperature> { get { _lowTemperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _lowTemperature = newValue } }
  public var maximumHumidity: Double = 0
  private var _maximumVisibility: Measurement<UnitLength>?; public var maximumVisibility: Measurement<UnitLength> { get { _maximumVisibility ?? Measurement(value: 0, unit: .baseUnit()) } set { _maximumVisibility = newValue } }
  public var minimumHumidity: Double = 0
  private var _minimumVisibility: Measurement<UnitLength>?; public var minimumVisibility: Measurement<UnitLength> { get { _minimumVisibility ?? Measurement(value: 0, unit: .baseUnit()) } set { _minimumVisibility = newValue } }
  public var precipitation: Precipitation = .none
  private var _precipitationAmountByType: PrecipitationAmountByType?; public var precipitationAmountByType: PrecipitationAmountByType { get { _precipitationAmountByType ?? PrecipitationAmountByType() } set { _precipitationAmountByType = newValue } }
  public var precipitationChance: Double = 0
  private var _wind: Wind?; public var wind: Wind { get { _wind ?? Wind() } set { _wind = newValue } }
  init() {}
}
public struct DayPrecipitationStatistics: @unchecked Sendable {
  private var _averagePrecipitationAmount: Measurement<UnitLength>?; public var averagePrecipitationAmount: Measurement<UnitLength> { get { _averagePrecipitationAmount ?? Measurement(value: 0, unit: .baseUnit()) } set { _averagePrecipitationAmount = newValue } }
  public var averagePrecipitationProbability: Double = 0
  private var _averageSnowfallAmount: Measurement<UnitLength>?; public var averageSnowfallAmount: Measurement<UnitLength> { get { _averageSnowfallAmount ?? Measurement(value: 0, unit: .baseUnit()) } set { _averageSnowfallAmount = newValue } }
  public var day: Int = 0
  init() {}
}
public struct DayPrecipitationSummary: @unchecked Sendable {
  public var date: Date = Date(timeIntervalSince1970: 0)
  private var _precipitationAmount: Measurement<UnitLength>?; public var precipitationAmount: Measurement<UnitLength> { get { _precipitationAmount ?? Measurement(value: 0, unit: .baseUnit()) } set { _precipitationAmount = newValue } }
  private var _snowfallAmount: Measurement<UnitLength>?; public var snowfallAmount: Measurement<UnitLength> { get { _snowfallAmount ?? Measurement(value: 0, unit: .baseUnit()) } set { _snowfallAmount = newValue } }
  init() {}
}
public struct DayTemperatureStatistics: @unchecked Sendable {
  private var _averageHighTemperature: Measurement<UnitTemperature>?; public var averageHighTemperature: Measurement<UnitTemperature> { get { _averageHighTemperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _averageHighTemperature = newValue } }
  private var _averageLowTemperature: Measurement<UnitTemperature>?; public var averageLowTemperature: Measurement<UnitTemperature> { get { _averageLowTemperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _averageLowTemperature = newValue } }
  public var day: Int = 0
  init() {}
}
public struct DayTemperatureSummary: @unchecked Sendable {
  public var date: Date = Date(timeIntervalSince1970: 0)
  private var _highTemperature: Measurement<UnitTemperature>?; public var highTemperature: Measurement<UnitTemperature> { get { _highTemperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _highTemperature = newValue } }
  private var _lowTemperature: Measurement<UnitTemperature>?; public var lowTemperature: Measurement<UnitTemperature> { get { _lowTemperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _lowTemperature = newValue } }
  init() {}
}
public struct HistoricalComparisons: @unchecked Sendable {
  public var comparisons: [HistoricalComparison] = []
  public var endIndex: Int = 0
  private var _metadata: WeatherMetadata?; public var metadata: WeatherMetadata { get { _metadata ?? WeatherMetadata() } set { _metadata = newValue } }
  public var startIndex: Int = 0
  init() {}
}
public struct HourTemperatureStatistics: @unchecked Sendable {
  public var hour: Int = 0
  private var _percentiles: Percentiles<UnitTemperature>?; public var percentiles: Percentiles<UnitTemperature> { get { _percentiles ?? _missing() } set { _percentiles = newValue } }
  init() {}
}
public struct HourlyWeatherStatistics<T: Decodable & Encodable & Equatable & Sendable>: @unchecked Sendable {
  public var baselineStartDate: Date = Date(timeIntervalSince1970: 0)
  public var endIndex: Int = 0
  public var hours: [T] = []
  private var _metadata: WeatherMetadata?; public var metadata: WeatherMetadata { get { _metadata ?? WeatherMetadata() } set { _metadata = newValue } }
  public var startIndex: Int = 0
  init() {}
}
public struct HourlyWeatherStatisticsQuery<T>: @unchecked Sendable {
  public static var temperature: HourlyWeatherStatisticsQuery<HourTemperatureStatistics> { _missing() }
  init() {}
}
public struct MonthPrecipitationStatistics: @unchecked Sendable {
  private var _averagePrecipitationAmount: Measurement<UnitLength>?; public var averagePrecipitationAmount: Measurement<UnitLength> { get { _averagePrecipitationAmount ?? Measurement(value: 0, unit: .baseUnit()) } set { _averagePrecipitationAmount = newValue } }
  public var averagePrecipitationProbability: Double = 0
  private var _averageSnowfallAmount: Measurement<UnitLength>?; public var averageSnowfallAmount: Measurement<UnitLength> { get { _averageSnowfallAmount ?? Measurement(value: 0, unit: .baseUnit()) } set { _averageSnowfallAmount = newValue } }
  public var month: Int = 0
  init() {}
}
public struct MonthTemperatureStatistics: @unchecked Sendable {
  private var _averageHighTemperature: Measurement<UnitTemperature>?; public var averageHighTemperature: Measurement<UnitTemperature> { get { _averageHighTemperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _averageHighTemperature = newValue } }
  private var _averageLowTemperature: Measurement<UnitTemperature>?; public var averageLowTemperature: Measurement<UnitTemperature> { get { _averageLowTemperature ?? Measurement(value: 0, unit: .baseUnit()) } set { _averageLowTemperature = newValue } }
  public var month: Int = 0
  init() {}
}
public struct MonthlyWeatherStatistics<T: Decodable & Encodable & Equatable & Sendable>: @unchecked Sendable {
  public var baselineStartDate: Date = Date(timeIntervalSince1970: 0)
  public var endIndex: Int = 0
  private var _metadata: WeatherMetadata?; public var metadata: WeatherMetadata { get { _metadata ?? WeatherMetadata() } set { _metadata = newValue } }
  public var months: [T] = []
  public var startIndex: Int = 0
  init() {}
}
public struct MonthlyWeatherStatisticsQuery<T>: @unchecked Sendable {
  public static var precipitation: MonthlyWeatherStatisticsQuery<MonthPrecipitationStatistics> { _missing() }
  public static var temperature: MonthlyWeatherStatisticsQuery<MonthTemperatureStatistics> { _missing() }
  init() {}
}
public struct Percentiles<Dimension: Unit>: @unchecked Sendable {
  private var _p10: Measurement<Dimension>?; public var p10: Measurement<Dimension> { get { _p10 ?? _missing() } set { _p10 = newValue } }
  private var _p50: Measurement<Dimension>?; public var p50: Measurement<Dimension> { get { _p50 ?? _missing() } set { _p50 = newValue } }
  private var _p90: Measurement<Dimension>?; public var p90: Measurement<Dimension> { get { _p90 ?? _missing() } set { _p90 = newValue } }
  init() {}
}
public struct PrecipitationAmountByType: @unchecked Sendable {
  private var _hail: Measurement<UnitLength>?; public var hail: Measurement<UnitLength> { get { _hail ?? Measurement(value: 0, unit: .baseUnit()) } set { _hail = newValue } }
  private var _mixed: Measurement<UnitLength>?; public var mixed: Measurement<UnitLength> { get { _mixed ?? Measurement(value: 0, unit: .baseUnit()) } set { _mixed = newValue } }
  private var _precipitation: Measurement<UnitLength>?; public var precipitation: Measurement<UnitLength> { get { _precipitation ?? Measurement(value: 0, unit: .baseUnit()) } set { _precipitation = newValue } }
  private var _rainfall: Measurement<UnitLength>?; public var rainfall: Measurement<UnitLength> { get { _rainfall ?? Measurement(value: 0, unit: .baseUnit()) } set { _rainfall = newValue } }
  private var _sleet: Measurement<UnitLength>?; public var sleet: Measurement<UnitLength> { get { _sleet ?? Measurement(value: 0, unit: .baseUnit()) } set { _sleet = newValue } }
  private var _snowfallAmount: SnowfallAmount?; public var snowfallAmount: SnowfallAmount { get { _snowfallAmount ?? SnowfallAmount() } set { _snowfallAmount = newValue } }
  init() {}
}
public struct SnowfallAmount: @unchecked Sendable {
  private var _amount: Measurement<UnitLength>?; public var amount: Measurement<UnitLength> { get { _amount ?? Measurement(value: 0, unit: .baseUnit()) } set { _amount = newValue } }
  private var _amountLiquidEquivalent: Measurement<UnitLength>?; public var amountLiquidEquivalent: Measurement<UnitLength> { get { _amountLiquidEquivalent ?? Measurement(value: 0, unit: .baseUnit()) } set { _amountLiquidEquivalent = newValue } }
  private var _maximum: Measurement<UnitLength>?; public var maximum: Measurement<UnitLength> { get { _maximum ?? Measurement(value: 0, unit: .baseUnit()) } set { _maximum = newValue } }
  private var _maximumLiquidEquivalent: Measurement<UnitLength>?; public var maximumLiquidEquivalent: Measurement<UnitLength> { get { _maximumLiquidEquivalent ?? Measurement(value: 0, unit: .baseUnit()) } set { _maximumLiquidEquivalent = newValue } }
  private var _minimum: Measurement<UnitLength>?; public var minimum: Measurement<UnitLength> { get { _minimum ?? Measurement(value: 0, unit: .baseUnit()) } set { _minimum = newValue } }
  private var _minimumLiquidEquivalent: Measurement<UnitLength>?; public var minimumLiquidEquivalent: Measurement<UnitLength> { get { _minimumLiquidEquivalent ?? Measurement(value: 0, unit: .baseUnit()) } set { _minimumLiquidEquivalent = newValue } }
  init() {}
}
public struct Trend<Dimension: Unit>: @unchecked Sendable {
  private var _baseline: TrendBaseline<Dimension>?; public var baseline: TrendBaseline<Dimension> { get { _baseline ?? _missing() } set { _baseline = newValue } }
  private var _currentValue: Measurement<Dimension>?; public var currentValue: Measurement<Dimension> { get { _currentValue ?? _missing() } set { _currentValue = newValue } }
  public var deviation: Deviation = .higher
  init() {}
}
public struct TrendBaseline<Dimension: Unit>: @unchecked Sendable {
  private var _kind: TrendBaseline<Dimension>.Kind?; public var kind: TrendBaseline<Dimension>.Kind { get { _kind ?? _missing() } set { _kind = newValue } }
  public var startDate: Date = Date(timeIntervalSince1970: 0)
  private var _value: Measurement<Dimension>?; public var value: Measurement<Dimension> { get { _value ?? _missing() } set { _value = newValue } }
  init() {}
}
extension TrendBaseline { public enum Kind: Sendable {
  case mean
} }
public struct WeatherChange: @unchecked Sendable {
  public var date: Date = Date(timeIntervalSince1970: 0)
  public var dayPrecipitationAmount: WeatherChange.Direction = .decrease
  public var highTemperature: WeatherChange.Direction = .decrease
  public var lowTemperature: WeatherChange.Direction = .decrease
  public var nightPrecipitationAmount: WeatherChange.Direction = .decrease
  init() {}
}
extension WeatherChange { public enum Direction: Sendable {
  case decrease
  case increase
  case steady
} }
public struct WeatherChanges: @unchecked Sendable {
  public var changes: [WeatherChange] = []
  public var endIndex: Int = 0
  private var _metadata: WeatherMetadata?; public var metadata: WeatherMetadata { get { _metadata ?? WeatherMetadata() } set { _metadata = newValue } }
  public var startIndex: Int = 0
  init() {}
}
public enum Deviation: Sendable {
  case higher
  case lower
  case muchHigher
  case muchLower
  case normal
}
public enum HistoricalComparison: Sendable {
  case highTemperature(Trend<UnitTemperature>)
  case lowTemperature(Trend<UnitTemperature>)
  case precipitationAmount(Trend<UnitLength>)
  case snowfallAmount(Trend<UnitLength>)
}
