@_exported import Foundation
import CoreLocation

// Apple's weather service can't be asked from here. SIM_WEATHER=<condition>[:<degrees Celsius>], such as SIM_WEATHER=rain:12, makes up
// a weather: today has that condition, the other days vary, and the same place and hour always give the same answer. Sun and moon are computed.
// Without the setting every request throws, as on Apple's simulator for an app without the permission. The made up weather is in Model.swift.

// MARK: Words

/// "partlyCloudy" is "Partly Cloudy"
func words(_ name: String) -> String { name.reduce(into: "") { text, letter in if letter.isUppercase { text += " " }; text += text.isEmpty ? letter.uppercased() : String(letter) } }

public enum WeatherCondition: String, Codable, Hashable, CaseIterable, Sendable, CustomStringConvertible {
  case blizzard, blowingDust, blowingSnow, breezy, clear, cloudy, drizzle, flurries, foggy, freezingDrizzle, freezingRain, frigid, hail, haze, heavyRain, heavySnow, hot, hurricane, isolatedThunderstorms, mostlyClear, mostlyCloudy, partlyCloudy, rain, scatteredThunderstorms, sleet, smoky, snow, strongStorms, sunFlurries, sunShowers, thunderstorms, tropicalStorm, windy, wintryMix
  public var description: String { words(rawValue) }
  public var accessibilityDescription: String { description }
}
public enum WeatherSeverity: String, Codable, Hashable, CaseIterable, Sendable, CustomStringConvertible { case minor, moderate, severe, extreme, unknown; public var description: String { words(rawValue) }; public var accessibilityDescription: String { description } }
public enum Precipitation: String, Codable, Hashable, CaseIterable, Sendable, CustomStringConvertible { case none, hail, mixed, rain, sleet, snow; public var description: String { words(rawValue) }; public var accessibilityDescription: String { description } }
public enum PressureTrend: String, Codable, Hashable, CaseIterable, Sendable, CustomStringConvertible { case rising, falling, steady; public var description: String { words(rawValue) }; public var accessibilityDescription: String { description } }
public enum MoonPhase: String, Codable, Hashable, CaseIterable, Sendable, CustomStringConvertible {
  case new, waxingCrescent, firstQuarter, waxingGibbous, full, waningGibbous, lastQuarter, waningCrescent
  public var description: String { words(rawValue) }
  public var accessibilityDescription: String { description }
  public var symbolName: String { ["moonphase.new.moon", "moonphase.waxing.crescent", "moonphase.first.quarter", "moonphase.waxing.gibbous", "moonphase.full.moon", "moonphase.waning.gibbous", "moonphase.last.quarter", "moonphase.waning.crescent"][Self.allCases.firstIndex(of: self)!] }
}
public enum Deviation: String, Codable, Hashable, CaseIterable, Sendable { case muchHigher, higher, normal, lower, muchLower }
public enum WeatherError: LocalizedError, Sendable {
  case permissionDenied, unknown
  public var errorDescription: String? { self == .permissionDenied ? "The app can't use the weather service." : "The weather service failed." }
  public var failureReason: String? { self == .permissionDenied ? "The weather service is not available here. SIM_WEATHER, such as rain:12, makes up a weather." : nil }
  public var helpAnchor: String? { nil }
  public var recoverySuggestion: String? { nil }
}
public struct UVIndex: Codable, Hashable, Sendable {
  public enum ExposureCategory: String, Codable, Hashable, CaseIterable, Comparable, Sendable, CustomStringConvertible {
    case low, moderate, high, veryHigh, extreme
    public var description: String { words(rawValue) }
    public var accessibilityDescription: String { description }
    public var rangeValue: ClosedRange<Int> { switch self { case .low: 0...2; case .moderate: 3...5; case .high: 6...7; case .veryHigh: 8...10; case .extreme: 11...Int.max } }
    public static func < (a: Self, b: Self) -> Bool { a.rangeValue.lowerBound < b.rangeValue.lowerBound }
  }
  public var value: Int
  public var category: ExposureCategory { get { ExposureCategory.allCases.last { value >= $0.rangeValue.lowerBound } ?? .low } set {} }
}
public struct Wind: Codable, Hashable, @unchecked Sendable {
  public enum CompassDirection: String, Codable, Hashable, CaseIterable, Sendable, CustomStringConvertible {
    case north, northNortheast, northeast, eastNortheast, east, eastSoutheast, southeast, southSoutheast, south, southSouthwest, southwest, westSouthwest, west, westNorthwest, northwest, northNorthwest
    public var description: String { words(rawValue) }
    public var accessibilityDescription: String { description }
    public var abbreviation: String { ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"][Self.allCases.firstIndex(of: self)!] }
  }
  public var direction: Measurement<UnitAngle>, speed: Measurement<UnitSpeed>, gust: Measurement<UnitSpeed>?
  public var compassDirection: CompassDirection { get { CompassDirection.allCases[Int((direction.converted(to: .degrees).value / 22.5).rounded()) & 15] } set {} }
}

// MARK: Weather

public struct WeatherMetadata: Codable, Equatable, @unchecked Sendable {
  public var date: Date, expirationDate: Date, location: CLLocation
  init(_ model: Model) { date = model.now; expirationDate = model.now.addingTimeInterval(900); location = model.place }
  enum Key: CodingKey { case date, expirationDate, latitude, longitude }
  public init(from decoder: any Decoder) throws { let box = try decoder.container(keyedBy: Key.self); date = try box.decode(Date.self, forKey: .date); expirationDate = try box.decode(Date.self, forKey: .expirationDate); location = CLLocation(latitude: try box.decode(Double.self, forKey: .latitude), longitude: try box.decode(Double.self, forKey: .longitude)) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.container(keyedBy: Key.self); try box.encode(date, forKey: .date); try box.encode(expirationDate, forKey: .expirationDate); try box.encode(location.coordinate.latitude, forKey: .latitude); try box.encode(location.coordinate.longitude, forKey: .longitude) }
  public static func == (a: Self, b: Self) -> Bool { a.date == b.date && a.expirationDate == b.expirationDate && a.location.coordinate.latitude == b.location.coordinate.latitude && a.location.coordinate.longitude == b.location.coordinate.longitude }
}
public struct CloudCoverByAltitude: Codable, Equatable, Sendable { public var low: Double, medium: Double, high: Double }
public struct SnowfallAmount: Codable, Equatable, @unchecked Sendable { public var amount: Measurement<UnitLength>, amountLiquidEquivalent: Measurement<UnitLength>, minimum: Measurement<UnitLength>, maximum: Measurement<UnitLength>, minimumLiquidEquivalent: Measurement<UnitLength>, maximumLiquidEquivalent: Measurement<UnitLength> }
public struct PrecipitationAmountByType: Codable, Equatable, @unchecked Sendable { public var precipitation: Measurement<UnitLength>, rainfall: Measurement<UnitLength>, hail: Measurement<UnitLength>, mixed: Measurement<UnitLength>, sleet: Measurement<UnitLength>, snowfallAmount: SnowfallAmount }
public struct SunEvents: Codable, Equatable, Sendable { public var astronomicalDawn: Date?, nauticalDawn: Date?, civilDawn: Date?, sunrise: Date?, solarNoon: Date?, sunset: Date?, civilDusk: Date?, nauticalDusk: Date?, astronomicalDusk: Date?, solarMidnight: Date? }
public struct MoonEvents: Codable, Equatable, Sendable { public var phase: MoonPhase, moonrise: Date?, moonset: Date? }

public struct CurrentWeather: Codable, Equatable, @unchecked Sendable {
  public var date: Date, cloudCover: Double, cloudCoverByAltitude: CloudCoverByAltitude, condition: WeatherCondition, symbolName: String, dewPoint: Measurement<UnitTemperature>, humidity: Double, precipitationIntensity: Measurement<UnitSpeed>, pressure: Measurement<UnitPressure>, pressureTrend: PressureTrend
  public var isDaylight: Bool, temperature: Measurement<UnitTemperature>, apparentTemperature: Measurement<UnitTemperature>, uvIndex: UVIndex, visibility: Measurement<UnitLength>, wind: Wind, metadata: WeatherMetadata
}
public struct MinuteWeather: Codable, Equatable, @unchecked Sendable { public var date: Date, precipitation: Precipitation, precipitationChance: Double, precipitationIntensity: Measurement<UnitSpeed> }
public struct HourWeather: Codable, Equatable, @unchecked Sendable {
  public var date: Date, cloudCover: Double, cloudCoverByAltitude: CloudCoverByAltitude, condition: WeatherCondition, symbolName: String, dewPoint: Measurement<UnitTemperature>, humidity: Double, isDaylight: Bool, precipitation: Precipitation, precipitationChance: Double, precipitationAmount: Measurement<UnitLength>, snowfallAmount: Measurement<UnitLength>
  public var pressure: Measurement<UnitPressure>, pressureTrend: PressureTrend, temperature: Measurement<UnitTemperature>, apparentTemperature: Measurement<UnitTemperature>, uvIndex: UVIndex, visibility: Measurement<UnitLength>, wind: Wind
}
public struct DayPartForecast: Codable, Equatable, @unchecked Sendable {
  public var cloudCover: Double, cloudCoverByAltitude: CloudCoverByAltitude, condition: WeatherCondition, highTemperature: Measurement<UnitTemperature>, lowTemperature: Measurement<UnitTemperature>, precipitation: Precipitation, precipitationAmountByType: PrecipitationAmountByType, precipitationChance: Double
  public var maximumHumidity: Double, minimumHumidity: Double, maximumVisibility: Measurement<UnitLength>, minimumVisibility: Measurement<UnitLength>, wind: Wind, highWindSpeed: Measurement<UnitSpeed>
}
public struct DayWeather: Codable, Equatable, @unchecked Sendable {
  public var date: Date, condition: WeatherCondition, symbolName: String, highTemperature: Measurement<UnitTemperature>, highTemperatureTime: Date?, lowTemperature: Measurement<UnitTemperature>, lowTemperatureTime: Date?, precipitation: Precipitation, precipitationChance: Double, precipitationAmount: Measurement<UnitLength>, rainfallAmount: Measurement<UnitLength>, snowfallAmount: Measurement<UnitLength>, precipitationAmountByType: PrecipitationAmountByType
  public var sun: SunEvents, moon: MoonEvents, uvIndex: UVIndex, wind: Wind, highWindSpeed: Measurement<UnitSpeed>?, maximumHumidity: Double, minimumHumidity: Double, maximumVisibility: Measurement<UnitLength>, minimumVisibility: Measurement<UnitLength>, daytimeForecast: DayPartForecast, overnightForecast: DayPartForecast, restOfDayForecast: DayPartForecast?
}
public struct Forecast<Element: Codable & Equatable & Sendable>: RandomAccessCollection, Codable, Equatable, Sendable {
  public var forecast: [Element], metadata: WeatherMetadata, summary = ""
  public var startIndex: Int { 0 }
  public var endIndex: Int { forecast.count }
  public subscript(position: Int) -> Element { forecast[position] }
}
extension Forecast where Element == MinuteWeather { init(_ model: Model) { forecast = model.minutes; metadata = WeatherMetadata(model); summary = model.minuteSummary } }
public struct WeatherAlert: Codable, Equatable, Sendable { public var detailsURL: URL, source: String, summary: String, region: String?, severity: WeatherSeverity, metadata: WeatherMetadata }
public struct WeatherAvailability: Codable, Equatable, Sendable {
  public enum AvailabilityKind: String, Codable, Hashable, CaseIterable, Sendable { case available, temporarilyUnavailable, unsupported, unknown }
  public var alertAvailability: AvailabilityKind, minuteAvailability: AvailabilityKind
}
public struct WeatherAttribution: Codable, Equatable, Sendable { public var serviceName: String, legalPageURL: URL, squareMarkURL: URL, combinedMarkDarkURL: URL, combinedMarkLightURL: URL, legalAttributionText: String }
public struct Weather: Codable, Equatable, Sendable { public var currentWeather: CurrentWeather, minuteForecast: Forecast<MinuteWeather>?, hourlyForecast: Forecast<HourWeather>, dailyForecast: Forecast<DayWeather>, weatherAlerts: [WeatherAlert]?, availability: WeatherAvailability }

// MARK: Changes and averages

public struct Percentiles<Dimension: Unit>: Codable, Equatable, @unchecked Sendable { public var p10: Measurement<Dimension>, p50: Measurement<Dimension>, p90: Measurement<Dimension> }
public struct TrendBaseline<Dimension: Unit>: Codable, Equatable, @unchecked Sendable { public enum Kind: String, Codable, Hashable, Sendable { case mean }; public var kind: Kind, value: Measurement<Dimension>, startDate: Date }
public struct Trend<Dimension: Unit>: Codable, Equatable, @unchecked Sendable { public var baseline: TrendBaseline<Dimension>, currentValue: Measurement<Dimension>, deviation: Deviation }
public enum HistoricalComparison: Codable, Equatable, Sendable { case highTemperature(Trend<UnitTemperature>), lowTemperature(Trend<UnitTemperature>), precipitationAmount(Trend<UnitLength>), snowfallAmount(Trend<UnitLength>) }
public struct WeatherChange: Codable, Equatable, Sendable { public enum Direction: String, Codable, Hashable, CaseIterable, Sendable { case increase, decrease, steady }; public var date: Date, highTemperature: Direction, lowTemperature: Direction, dayPrecipitationAmount: Direction, nightPrecipitationAmount: Direction }
public struct WeatherChanges: RandomAccessCollection, Codable, Equatable, Sendable { public var changes: [WeatherChange], metadata: WeatherMetadata; public var startIndex: Int { 0 }; public var endIndex: Int { changes.count }; public subscript(position: Int) -> WeatherChange { changes[position] } }
public struct HistoricalComparisons: RandomAccessCollection, Codable, Equatable, Sendable { public var comparisons: [HistoricalComparison], metadata: WeatherMetadata; public var startIndex: Int { 0 }; public var endIndex: Int { comparisons.count }; public subscript(position: Int) -> HistoricalComparison { comparisons[position] } }
public struct DayTemperatureStatistics: Codable, Equatable, @unchecked Sendable { public var day: Int, averageHighTemperature: Measurement<UnitTemperature>, averageLowTemperature: Measurement<UnitTemperature> }
public struct DayPrecipitationStatistics: Codable, Equatable, @unchecked Sendable { public var day: Int, averagePrecipitationAmount: Measurement<UnitLength>, averageSnowfallAmount: Measurement<UnitLength>, averagePrecipitationProbability: Double }
public struct DayTemperatureSummary: Codable, Equatable, @unchecked Sendable { public var date: Date, highTemperature: Measurement<UnitTemperature>, lowTemperature: Measurement<UnitTemperature> }
public struct DayPrecipitationSummary: Codable, Equatable, @unchecked Sendable { public var date: Date, precipitationAmount: Measurement<UnitLength>, snowfallAmount: Measurement<UnitLength> }
public struct HourTemperatureStatistics: Codable, Equatable, @unchecked Sendable { public var hour: Int, percentiles: Percentiles<UnitTemperature> }
public struct MonthTemperatureStatistics: Codable, Equatable, @unchecked Sendable { public var month: Int, averageHighTemperature: Measurement<UnitTemperature>, averageLowTemperature: Measurement<UnitTemperature> }
public struct MonthPrecipitationStatistics: Codable, Equatable, @unchecked Sendable { public var month: Int, averagePrecipitationAmount: Measurement<UnitLength>, averageSnowfallAmount: Measurement<UnitLength>, averagePrecipitationProbability: Double }
public struct DailyWeatherStatistics<T: Codable & Equatable & Sendable>: RandomAccessCollection, Codable, Equatable, Sendable { public var days: [T], baselineStartDate: Date, metadata: WeatherMetadata; public var startIndex: Int { 0 }; public var endIndex: Int { days.count }; public subscript(position: Int) -> T { days[position] } }
public struct DailyWeatherSummary<T: Codable & Equatable & Sendable>: RandomAccessCollection, Codable, Equatable, Sendable { public var days: [T], metadata: WeatherMetadata; public var startIndex: Int { 0 }; public var endIndex: Int { days.count }; public subscript(position: Int) -> T { days[position] } }
public struct HourlyWeatherStatistics<T: Codable & Equatable & Sendable>: RandomAccessCollection, Codable, Equatable, Sendable { public var hours: [T], baselineStartDate: Date, metadata: WeatherMetadata; public var startIndex: Int { 0 }; public var endIndex: Int { hours.count }; public subscript(position: Int) -> T { hours[position] } }
public struct MonthlyWeatherStatistics<T: Codable & Equatable & Sendable>: RandomAccessCollection, Codable, Equatable, Sendable { public var months: [T], baselineStartDate: Date, metadata: WeatherMetadata; public var startIndex: Int { 0 }; public var endIndex: Int { months.count }; public subscript(position: Int) -> T { months[position] } }

// MARK: Asking

public struct WeatherQuery<T>: @unchecked Sendable {
  let get: (Model) -> T
  public static var current: WeatherQuery<CurrentWeather> { .init(get: \.current) }
  public static var minute: WeatherQuery<Forecast<MinuteWeather>?> { .init { Forecast($0) } }
  public static var hourly: WeatherQuery<Forecast<HourWeather>> { .init { Forecast(forecast: $0.hours($0.thisHour, count: 243), metadata: WeatherMetadata($0)) } }
  public static var daily: WeatherQuery<Forecast<DayWeather>> { .init { Forecast(forecast: $0.days($0.today, count: 10), metadata: WeatherMetadata($0)) } }
  public static var alerts: WeatherQuery<[WeatherAlert]?> { .init(get: \.alerts) }
  public static var availability: WeatherQuery<WeatherAvailability> { .init { _ in WeatherAvailability(alertAvailability: .available, minuteAvailability: .available) } }
  public static var changes: WeatherQuery<WeatherChanges?> { .init(get: \.changes) }
  public static var historicalComparisons: WeatherQuery<HistoricalComparisons?> { .init(get: \.comparisons) }
}
extension WeatherQuery where T == Forecast<HourWeather> { public static func hourly(startDate: Date, endDate: Date) -> WeatherQuery<Forecast<HourWeather>> { .init { let first = $0.hour(startDate); return Forecast(forecast: $0.hours(first, count: min(240, max(0, Int((endDate.timeIntervalSince(first) / 3600).rounded(.up))))), metadata: WeatherMetadata($0)) } } }
extension WeatherQuery where T == Forecast<DayWeather> { public static func daily(startDate: Date, endDate: Date) -> WeatherQuery<Forecast<DayWeather>> { .init { let first = $0.calendar.startOfDay(for: startDate); return Forecast(forecast: $0.days(first, count: min(10, max(0, $0.dayCount(first, endDate)))), metadata: WeatherMetadata($0)) } } }

public struct DailyWeatherStatisticsQuery<T>: @unchecked Sendable {
  let get: (Model, Int) -> T
  public static var temperature: DailyWeatherStatisticsQuery<DayTemperatureStatistics> { .init { let (low, high) = $0.usual($1); return DayTemperatureStatistics(day: $1, averageHighTemperature: celsius(high), averageLowTemperature: celsius(low)) } }
  public static var precipitation: DailyWeatherStatisticsQuery<DayPrecipitationStatistics> { .init { let (rain, snow) = $0.usualRain($1); return DayPrecipitationStatistics(day: $1, averagePrecipitationAmount: millimeters(rain), averageSnowfallAmount: millimeters(snow), averagePrecipitationProbability: 0.3) } }
}
public struct DailyWeatherSummaryQuery<T>: @unchecked Sendable {
  let get: (DayWeather) -> T
  public static var temperature: DailyWeatherSummaryQuery<DayTemperatureSummary> { .init { DayTemperatureSummary(date: $0.date, highTemperature: $0.highTemperature, lowTemperature: $0.lowTemperature) } }
  public static var precipitation: DailyWeatherSummaryQuery<DayPrecipitationSummary> { .init { DayPrecipitationSummary(date: $0.date, precipitationAmount: $0.precipitationAmount, snowfallAmount: $0.snowfallAmount) } }
}
public struct HourlyWeatherStatisticsQuery<T>: @unchecked Sendable {
  let get: (Model, Int) -> T
  /// Hours count from the start of the year
  public static var temperature: HourlyWeatherStatisticsQuery<HourTemperatureStatistics> { .init { let (low, high) = $0.usual(($1 - 1) / 24 + 1), middle = (low + high) / 2 + (high - low) / 2 * Model.warmth(Double(($1 - 1) % 24)); return HourTemperatureStatistics(hour: $1, percentiles: Percentiles(p10: celsius(middle - 5), p50: celsius(middle), p90: celsius(middle + 5))) } }
}
public struct MonthlyWeatherStatisticsQuery<T>: @unchecked Sendable {
  let get: (Model, Int) -> T
  public static var temperature: MonthlyWeatherStatisticsQuery<MonthTemperatureStatistics> { .init { let (low, high) = $0.usual($1 * 30 - 15); return MonthTemperatureStatistics(month: $1, averageHighTemperature: celsius(high), averageLowTemperature: celsius(low)) } }
  public static var precipitation: MonthlyWeatherStatisticsQuery<MonthPrecipitationStatistics> { .init { let (rain, snow) = $0.usualRain($1 * 30 - 15); return MonthPrecipitationStatistics(month: $1, averagePrecipitationAmount: millimeters(rain * 30), averageSnowfallAmount: millimeters(snow * 30), averagePrecipitationProbability: 0.3) } }
}

open class WeatherService: @unchecked Sendable {
  public static let shared = WeatherService()
  public init() {}
  /// The marks are pictures on Apple's server, so an app shows them only where it can reach that
  open var attribution: WeatherAttribution { get async throws {
    let base = "https://weatherkit.apple.com/assets/branding/en/"
    return WeatherAttribution(serviceName: "Weather", legalPageURL: URL(string: "https://weatherkit.apple.com/legal-attribution.html")!, squareMarkURL: URL(string: base + "square-mark.png")!, combinedMarkDarkURL: URL(string: base + "combined-mark-dark.png")!, combinedMarkLightURL: URL(string: base + "combined-mark-light.png")!, legalAttributionText: "Weather")
  } }
  open func weather(for location: CLLocation) async throws -> Weather {
    let model = try Model(location), about = WeatherMetadata(model)
    return Weather(currentWeather: model.current, minuteForecast: Forecast(model), hourlyForecast: Forecast(forecast: model.hours(model.thisHour, count: 243), metadata: about), dailyForecast: Forecast(forecast: model.days(model.today, count: 10), metadata: about), weatherAlerts: model.alerts, availability: WeatherAvailability(alertAvailability: .available, minuteAvailability: .available))
  }
  open func weather<T>(for location: CLLocation, including dataSet: WeatherQuery<T>) async throws -> T { dataSet.get(try Model(location)) }
  open func weather<each T>(for location: CLLocation, including dataSet: repeat WeatherQuery<each T>) async throws -> (repeat each T) { let model = try Model(location); return (repeat (each dataSet).get(model)) }

  open func dailyStatistics<each T>(for location: CLLocation, including query: repeat DailyWeatherStatisticsQuery<each T>) async throws -> (repeat DailyWeatherStatistics<each T>) { try await dailyStatistics(for: location, startDay: 1, endDay: 366, including: repeat each query) }
  open func dailyStatistics<each T>(for location: CLLocation, forDaysIn interval: DateInterval, including query: repeat DailyWeatherStatisticsQuery<each T>) async throws -> (repeat DailyWeatherStatistics<each T>) { let model = try Model(location); return try await dailyStatistics(for: location, startDay: model.dayOfYear(interval.start), endDay: model.dayOfYear(interval.end), including: repeat each query) }
  open func dailyStatistics<each T>(for location: CLLocation, startDay: Int, endDay: Int, including query: repeat DailyWeatherStatisticsQuery<each T>) async throws -> (repeat DailyWeatherStatistics<each T>) { let model = try Model(location), days = around(startDay, endDay, 366); return (repeat DailyWeatherStatistics(days: days.map { [query = each query] in query.get(model, $0) }, baselineStartDate: model.baseline, metadata: WeatherMetadata(model))) }
  open func dailySummary<each T>(for location: CLLocation, including query: repeat DailyWeatherSummaryQuery<each T>) async throws -> (repeat DailyWeatherSummary<each T>) { let model = try Model(location); return try await dailySummary(for: location, forDaysIn: DateInterval(start: model.today.addingTimeInterval(-30 * 86400), end: model.today), including: repeat each query) }
  open func dailySummary<each T>(for location: CLLocation, forDaysIn interval: DateInterval, including query: repeat DailyWeatherSummaryQuery<each T>) async throws -> (repeat DailyWeatherSummary<each T>) { let model = try Model(location), first = model.calendar.startOfDay(for: interval.start), days = model.days(first, count: min(366, max(1, model.dayCount(first, interval.end)))); return (repeat DailyWeatherSummary(days: days.map((each query).get), metadata: WeatherMetadata(model))) }
  open func hourlyStatistics<each T>(for location: CLLocation, including query: repeat HourlyWeatherStatisticsQuery<each T>) async throws -> (repeat HourlyWeatherStatistics<each T>) { let model = try Model(location), first = (model.dayOfYear(model.now) - 1) * 24 + 1; return try await hourlyStatistics(for: location, startHour: first, endHour: first + 23, including: repeat each query) }
  open func hourlyStatistics<each T>(for location: CLLocation, forHoursIn interval: DateInterval, including query: repeat HourlyWeatherStatisticsQuery<each T>) async throws -> (repeat HourlyWeatherStatistics<each T>) { let model = try Model(location), hour = { (date: Date) in (model.dayOfYear(date) - 1) * 24 + model.calendar.component(.hour, from: date) + 1 }; return try await hourlyStatistics(for: location, startHour: hour(interval.start), endHour: hour(interval.end), including: repeat each query) }
  open func hourlyStatistics<each T>(for location: CLLocation, startHour: Int, endHour: Int, including query: repeat HourlyWeatherStatisticsQuery<each T>) async throws -> (repeat HourlyWeatherStatistics<each T>) { let model = try Model(location), hours = around(startHour, endHour, 8784); return (repeat HourlyWeatherStatistics(hours: hours.map { [query = each query] in query.get(model, $0) }, baselineStartDate: model.baseline, metadata: WeatherMetadata(model))) }
  open func monthlyStatistics<each T>(for location: CLLocation, including query: repeat MonthlyWeatherStatisticsQuery<each T>) async throws -> (repeat MonthlyWeatherStatistics<each T>) { try await monthlyStatistics(for: location, startMonth: 1, endMonth: 12, including: repeat each query) }
  open func monthlyStatistics<each T>(for location: CLLocation, forMonthsIn interval: DateInterval, including query: repeat MonthlyWeatherStatisticsQuery<each T>) async throws -> (repeat MonthlyWeatherStatistics<each T>) { let model = try Model(location); return try await monthlyStatistics(for: location, startMonth: model.calendar.component(.month, from: interval.start), endMonth: model.calendar.component(.month, from: interval.end), including: repeat each query) }
  open func monthlyStatistics<each T>(for location: CLLocation, startMonth: Int, endMonth: Int, including query: repeat MonthlyWeatherStatisticsQuery<each T>) async throws -> (repeat MonthlyWeatherStatistics<each T>) { let model = try Model(location), months = around(startMonth, endMonth, 12); return (repeat MonthlyWeatherStatistics(months: months.map { [query = each query] in query.get(model, $0) }, baselineStartDate: model.baseline, metadata: WeatherMetadata(model))) }
}
/// From one to the other, over the end of the year if needed
private func around(_ first: Int, _ last: Int, _ count: Int) -> [Int] { let a = min(max(first, 1), count), b = min(max(last, 1), count); return a <= b ? Array(a...b) : Array(a...count) + Array(1...b) }
