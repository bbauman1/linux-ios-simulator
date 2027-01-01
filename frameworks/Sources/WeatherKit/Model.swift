import CoreLocation
import Foundation
import FoundationAdditions

func celsius(_ value: Double) -> Measurement<UnitTemperature> { Measurement(value: (value * 100).rounded() / 100, unit: .celsius) }
func millimeters(_ value: Double) -> Measurement<UnitLength> { Measurement(value: (value * 100).rounded() / 100, unit: .millimeters) }

/// The made up weather of one place
struct Model {
  let place: CLLocation, now = Date(), wish: WeatherCondition, degrees: Double?
  var calendar = Calendar.current
  init(_ place: CLLocation) throws {
    let parts = (ProcessInfo.processInfo.environment["SIM_WEATHER"] ?? "").split(separator: ":")
    guard let name = parts.first?.lowercased(), let wish = WeatherCondition.allCases.first(where: { $0.rawValue.lowercased() == name }) else {
      simulatorHint("SIM_WEATHER", "There is no weather, because none is set. Start the app with SIM_WEATHER=<condition>:<degrees Celsius>, such as rain:12."); throw WeatherError.permissionDenied
    }
    self.place = place; self.wish = wish; degrees = parts.count > 1 ? Double(parts[1]) : nil
  }
  var today: Date { calendar.startOfDay(for: now) }
  var thisHour: Date { hour(now) }
  func hour(_ date: Date) -> Date { Date(timeIntervalSince1970: (date.timeIntervalSince1970 / 3600).rounded(.down) * 3600) }
  func dayOfYear(_ date: Date) -> Int { calendar.ordinality(of: .day, in: .year, for: date) ?? 1 }
  func dayCount(_ first: Date, _ end: Date) -> Int { let whole = calendar.dateComponents([.day], from: first, to: end).day ?? 0; return calendar.date(byAdding: .day, value: whole, to: first)! < end ? whole + 1 : whole }
  var baseline: Date { DateComponents(calendar: Calendar(identifier: .gregorian), timeZone: .gmt, year: 1970, month: 1, day: 1).date! }

  // MARK: Numbers that stay the same

  /// 0 to 1, always the same for the same day and purpose
  func chance(_ day: Date, _ salt: UInt64) -> Double {
    let days = UInt64(bitPattern: Int64((day.timeIntervalSince1970 / 86400).rounded(.down))), spot = UInt64(bitPattern: Int64(place.coordinate.latitude * 10) &* 4001 &+ Int64(place.coordinate.longitude * 10)); var x = days &* 0x9E3779B97F4A7C15 &+ spot &* 0xBF58476D1CE4E5B9 &+ salt &* 0x94D049BB133111EB
    x ^= x >> 30; x = x &* 0xBF58476D1CE4E5B9; x ^= x >> 27; x = x &* 0x94D049BB133111EB; x ^= x >> 31; return Double(x >> 11) / Double(1 << 53)
  }
  /// The usual lowest and highest temperature of a day of the year, by how far the place is from the equator
  func usual(_ day: Int) -> (Double, Double) {
    let latitude = place.coordinate.latitude, far = min(abs(latitude), 80) / 80, season = cos((Double(day) - 200) / 365.25 * 2 * .pi) * (latitude < 0 ? -1 : 1), middle = 27 - 33 * far * far - far * 4 + season * 20 * far
    return (middle - 5, middle + 5)
  }
  func usualRain(_ day: Int) -> (Double, Double) { let (low, high) = usual(day); return (2.4, low + high < 2 ? 12 : 0) }
  /// -1 at 3 in the morning, 1 at 3 in the afternoon
  static func warmth(_ hour: Double) -> Double { -cos((hour - 3) / 12 * .pi) }
  func range(_ day: Date) -> (low: Double, high: Double) {
    var (low, high) = usual(dayOfYear(day)); let step = chance(day, 1) * 8 - 4
    if let degrees { let now = Double(calendar.component(.hour, from: now)), shift = degrees - ((low + high) / 2 + (high - low) / 2 * Self.warmth(now)); low += shift; high += shift }
    if day != today { low += step; high += step + chance(day, 2) * 3 }; return (low, high)
  }
  func condition(_ day: Date) -> WeatherCondition { if day == today { return wish }; let wet: WeatherCondition = range(day).high < 1 ? .snow : .rain; let all: [WeatherCondition] = [.clear, .mostlyClear, .partlyCloudy, .mostlyCloudy, .cloudy, wet]; return all[Int(chance(day, 3) * 6)] }

  // MARK: What a condition means

  func falls(_ condition: WeatherCondition) -> (kind: Precipitation, perHour: Double) {
    switch condition {
    case .drizzle, .freezingDrizzle: (.rain, 0.4); case .rain, .freezingRain, .sunShowers, .isolatedThunderstorms, .scatteredThunderstorms: (.rain, 2); case .heavyRain, .thunderstorms, .strongStorms, .tropicalStorm, .hurricane: (.rain, 8)
    case .flurries, .sunFlurries: (.snow, 0.3); case .snow, .blowingSnow: (.snow, 1.5); case .heavySnow, .blizzard: (.snow, 4); case .hail: (.hail, 3); case .sleet: (.sleet, 1.5); case .wintryMix: (.mixed, 1.5); default: (.none, 0)
    }
  }
  func clouds(_ condition: WeatherCondition) -> Double { switch condition { case .clear, .hot, .frigid, .breezy, .windy: 0.04; case .mostlyClear: 0.2; case .partlyCloudy, .sunShowers, .sunFlurries: 0.45; case .haze, .smoky, .blowingDust: 0.3; case .mostlyCloudy, .isolatedThunderstorms, .scatteredThunderstorms: 0.75; default: 0.97 } }
  func sight(_ condition: WeatherCondition) -> Double { switch condition { case .foggy, .blizzard: 400; case .haze, .smoky, .blowingDust, .heavySnow, .blowingSnow: 3000; case .heavyRain, .snow, .thunderstorms, .strongStorms: 7000; default: 24000 } }
  func blows(_ condition: WeatherCondition) -> Double { switch condition { case .hurricane: 130; case .tropicalStorm: 80; case .windy, .blizzard, .strongStorms: 45; case .breezy, .blowingDust, .blowingSnow, .thunderstorms: 28; default: 9 } }
  func symbol(_ condition: WeatherCondition, _ day: Bool) -> String {
    switch condition {
    case .clear, .mostlyClear: day ? "sun.max" : "moon.stars"; case .hot: day ? "sun.max" : "moon.stars"; case .partlyCloudy: day ? "cloud.sun" : "cloud.moon"; case .mostlyCloudy, .cloudy: "cloud"; case .foggy: "cloud.fog"; case .haze: day ? "sun.haze" : "cloud.fog"; case .smoky: "smoke"; case .blowingDust: day ? "sun.dust" : "smoke"
    case .breezy, .windy: "wind"; case .drizzle, .freezingDrizzle: "cloud.drizzle"; case .rain, .freezingRain: "cloud.rain"; case .heavyRain: "cloud.heavyrain"; case .sunShowers: day ? "cloud.sun.rain" : "cloud.moon.rain"; case .isolatedThunderstorms, .scatteredThunderstorms: day ? "cloud.sun.bolt" : "cloud.moon.bolt"; case .thunderstorms, .strongStorms: "cloud.bolt.rain"
    case .frigid: "thermometer.snowflake"; case .hail: "cloud.hail"; case .flurries, .sunFlurries, .snow, .heavySnow: "cloud.snow"; case .sleet, .wintryMix: "cloud.sleet"; case .blizzard, .blowingSnow: "wind.snow"; case .hurricane: "hurricane"; case .tropicalStorm: "tropicalstorm"
    }
  }
  func wind(_ day: Date, _ condition: WeatherCondition, _ hour: Double = 12) -> Wind { let speed = blows(condition) * (0.8 + 0.4 * chance(day, 5)) + 2 * sin(hour / 4); return Wind(direction: Measurement(value: (chance(day, 6) * 360).rounded(), unit: .degrees), speed: Measurement(value: (speed * 100).rounded() / 100, unit: .kilometersPerHour), gust: Measurement(value: (speed * 160).rounded() / 100, unit: .kilometersPerHour)) }
  func layers(_ cover: Double) -> CloudCoverByAltitude { CloudCoverByAltitude(low: cover * 0.7, medium: cover * 0.8, high: cover) }

  // MARK: Forecasts

  func at(_ date: Date) -> HourWeather {
    let day = calendar.startOfDay(for: date), hour = date.timeIntervalSince(day) / 3600, sky = condition(day), (low, high) = range(day), heat = (low + high) / 2 + (high - low) / 2 * Self.warmth(hour), (kind, amount) = falls(sky), cover = clouds(sky), sun = height(date), light = sun > -0.833
    let damp = min(0.98, max(0.2, (kind == .none ? 0.55 : 0.88) - 0.12 * Self.warmth(hour))), dew = heat - (1 - damp) * 20, blow = wind(day, sky, hour), speed = blow.speed.value, feels = heat < 10 && speed > 5 ? 13.12 + 0.6215 * heat - 11.37 * pow(speed, 0.16) + 0.3965 * heat * pow(speed, 0.16) : heat + max(0, damp - 0.4) * max(0, heat - 20) * 0.5
    let push = sin(hour / 24 * 2 * .pi + chance(day, 7) * 6), turn = cos(hour / 24 * 2 * .pi + chance(day, 7) * 6), rays = max(0, sin(sun * .pi / 180)) * 12 * (1 - 0.6 * cover)
    return HourWeather(date: date, cloudCover: cover, cloudCoverByAltitude: layers(cover), condition: sky, symbolName: symbol(sky, light), dewPoint: celsius(dew), humidity: (damp * 100).rounded() / 100, isDaylight: light, precipitation: kind, precipitationChance: kind == .none ? (cover * 10).rounded() / 100 : 0.8, precipitationAmount: millimeters(amount), snowfallAmount: millimeters(kind == .snow ? amount * 10 : 0),
      pressure: Measurement(value: ((1014 - (kind == .none ? 0 : 9) + 2 * push) * 100).rounded() / 100, unit: .hectopascals), pressureTrend: turn > 0.4 ? .rising : turn < -0.4 ? .falling : .steady, temperature: celsius(heat), apparentTemperature: celsius(feels), uvIndex: UVIndex(value: Int(rays.rounded())), visibility: Measurement(value: sight(sky), unit: .meters), wind: blow)
  }
  var current: CurrentWeather {
    let one = at(now), speed = Measurement(value: one.precipitationAmount.value / 3_600_000, unit: UnitSpeed.metersPerSecond)
    return CurrentWeather(date: now, cloudCover: one.cloudCover, cloudCoverByAltitude: one.cloudCoverByAltitude, condition: one.condition, symbolName: one.symbolName, dewPoint: one.dewPoint, humidity: one.humidity, precipitationIntensity: speed, pressure: one.pressure, pressureTrend: one.pressureTrend, isDaylight: one.isDaylight, temperature: one.temperature, apparentTemperature: one.apparentTemperature, uvIndex: one.uvIndex, visibility: one.visibility, wind: one.wind, metadata: WeatherMetadata(self))
  }
  var minutes: [MinuteWeather] { let first = Date(timeIntervalSince1970: (now.timeIntervalSince1970 / 60).rounded(.down) * 60), one = at(now), speed = Measurement(value: one.precipitationAmount.value / 3_600_000, unit: UnitSpeed.metersPerSecond); return (0..<60).map { MinuteWeather(date: first.addingTimeInterval(Double($0) * 60), precipitation: one.precipitation, precipitationChance: one.precipitation == .none ? 0 : one.precipitationChance, precipitationIntensity: speed) } }
  var minuteSummary: String { let kind = falls(wish).kind; return kind == .none ? "No precipitation for the next hour." : "\(kind == .mixed ? "Mixed precipitation" : kind.description) for the next hour." }
  func hours(_ first: Date, count: Int) -> [HourWeather] { (0..<max(0, count)).map { at(first.addingTimeInterval(Double($0) * 3600)) } }
  func days(_ first: Date, count: Int) -> [DayWeather] { (0..<max(0, count)).map { day(calendar.date(byAdding: .day, value: $0, to: first)!) } }
  private func sums(_ kind: Precipitation, _ amount: Double) -> PrecipitationAmountByType {
    let part = { (want: Precipitation) in millimeters(kind == want ? amount : 0) }, snow = kind == .snow ? amount : 0
    return PrecipitationAmountByType(precipitation: millimeters(amount), rainfall: part(.rain), hail: part(.hail), mixed: part(.mixed), sleet: part(.sleet), snowfallAmount: SnowfallAmount(amount: millimeters(snow * 10), amountLiquidEquivalent: millimeters(snow), minimum: millimeters(snow * 7), maximum: millimeters(snow * 13), minimumLiquidEquivalent: millimeters(snow * 0.7), maximumLiquidEquivalent: millimeters(snow * 1.3)))
  }
  private func part(_ hours: [HourWeather]) -> DayPartForecast {
    let one = hours[0], warm = hours.map(\.temperature), damp = hours.map(\.humidity), sight = hours.map(\.visibility)
    return DayPartForecast(cloudCover: one.cloudCover, cloudCoverByAltitude: one.cloudCoverByAltitude, condition: one.condition, highTemperature: warm.max()!, lowTemperature: warm.min()!, precipitation: one.precipitation, precipitationAmountByType: sums(one.precipitation, one.precipitationAmount.value * Double(hours.count) / 3), precipitationChance: one.precipitationChance, maximumHumidity: damp.max()!, minimumHumidity: damp.min()!, maximumVisibility: sight.max()!, minimumVisibility: sight.min()!, wind: one.wind, highWindSpeed: hours.map(\.wind.speed).max()!)
  }
  func day(_ date: Date) -> DayWeather {
    let hours = hours(date, count: 24), next = self.hours(date.addingTimeInterval(19 * 3600), count: 12), hot = hours.max { $0.temperature < $1.temperature }!, cold = hours.min { $0.temperature < $1.temperature }!, one = hours[12], amount = one.precipitationAmount.value * 8, kind = one.precipitation, rest = date == today ? hours.filter { $0.date >= thisHour } : []
    return DayWeather(date: date, condition: one.condition, symbolName: symbol(one.condition, true), highTemperature: hot.temperature, highTemperatureTime: hot.date, lowTemperature: cold.temperature, lowTemperatureTime: cold.date, precipitation: kind, precipitationChance: one.precipitationChance, precipitationAmount: millimeters(amount), rainfallAmount: millimeters(kind == .rain ? amount : 0), snowfallAmount: millimeters(kind == .snow ? amount * 10 : 0), precipitationAmountByType: sums(kind, amount),
      sun: sun(date), moon: moon(date), uvIndex: UVIndex(value: hours.map(\.uvIndex.value).max()!), wind: one.wind, highWindSpeed: hours.map(\.wind.speed).max(), maximumHumidity: hours.map(\.humidity).max()!, minimumHumidity: hours.map(\.humidity).min()!, maximumVisibility: one.visibility, minimumVisibility: one.visibility, daytimeForecast: part(Array(hours[7..<19])), overnightForecast: part(next), restOfDayForecast: rest.isEmpty ? nil : part(rest))
  }
  var alerts: [WeatherAlert] {
    let severity: WeatherSeverity; switch wish { case .hurricane: severity = .extreme; case .blizzard, .tropicalStorm, .strongStorms: severity = .severe; case .heavySnow, .heavyRain, .freezingRain: severity = .moderate; default: return [] }
    return [WeatherAlert(detailsURL: URL(string: "https://weatherkit.apple.com/alertDetails/index.html")!, source: "tapsim", summary: wish.description + " Warning", region: nil, severity: severity, metadata: WeatherMetadata(self))]
  }
  var changes: WeatherChanges {
    let list = days(today, count: 10), way = { (a: Double, b: Double, step: Double) -> WeatherChange.Direction in b - a > step ? .increase : a - b > step ? .decrease : .steady }
    return WeatherChanges(changes: zip(list, list.dropFirst()).map { a, b in let rain = way(a.precipitationAmount.value, b.precipitationAmount.value, 1); return WeatherChange(date: b.date, highTemperature: way(a.highTemperature.value, b.highTemperature.value, 3), lowTemperature: way(a.lowTemperature.value, b.lowTemperature.value, 3), dayPrecipitationAmount: rain, nightPrecipitationAmount: rain) }, metadata: WeatherMetadata(self))
  }
  var comparisons: HistoricalComparisons {
    let one = day(today), (low, high) = usual(dayOfYear(today)), trend = { (now: Measurement<UnitTemperature>, mean: Double) in let step = now.value - mean; return Trend(baseline: TrendBaseline(kind: .mean, value: celsius(mean), startDate: baseline), currentValue: now, deviation: step > 8 ? .muchHigher : step > 3 ? .higher : step < -8 ? .muchLower : step < -3 ? .lower : .normal) }
    return HistoricalComparisons(comparisons: [.highTemperature(trend(one.highTemperature, high)), .lowTemperature(trend(one.lowTemperature, low))], metadata: WeatherMetadata(self))
  }

  // MARK: Sun and moon

  /// The sun's declination and the equation of time in minutes (NOAA's short formulas)
  private func path(_ date: Date) -> (tilt: Double, minutes: Double) {
    let g = 2 * Double.pi / 365.25 * ((date.timeIntervalSince1970 / 86400).truncatingRemainder(dividingBy: 365.25) - 0.5)
    return (0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2 * g) + 0.000907 * sin(2 * g) - 0.002697 * cos(3 * g) + 0.00148 * sin(3 * g), 229.18 * (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g) - 0.014615 * cos(2 * g) - 0.040849 * sin(2 * g)))
  }
  /// How many degrees the sun is over the horizon
  func height(_ date: Date) -> Double {
    let (tilt, minutes) = path(date), latitude = place.coordinate.latitude * .pi / 180, clock = (date.timeIntervalSince1970.truncatingRemainder(dividingBy: 86400)) / 60 + minutes + 4 * place.coordinate.longitude, turn = (clock / 4 - 180) * .pi / 180
    return asin(sin(latitude) * sin(tilt) + cos(latitude) * cos(tilt) * cos(turn)) * 180 / .pi
  }
  func sun(_ day: Date) -> SunEvents {
    let middle = day.addingTimeInterval(43200), (tilt, minutes) = path(middle), latitude = place.coordinate.latitude * .pi / 180, start = (middle.timeIntervalSince1970 / 86400).rounded(.down) * 86400
    var noon = start + (720 - 4 * place.coordinate.longitude - minutes) * 60; while noon < day.timeIntervalSince1970 { noon += 86400 }; while noon >= day.timeIntervalSince1970 + 86400 { noon -= 86400 }
    let span = { (degrees: Double) -> Double? in let x = (sin(degrees * .pi / 180) - sin(latitude) * sin(tilt)) / (cos(latitude) * cos(tilt)); return abs(x) > 1 ? nil : acos(x) * 180 / .pi * 240 }, time = { (seconds: Double) in Date(timeIntervalSince1970: seconds) }
    let rise = { (degrees: Double) in span(degrees).map { time(noon - $0) } }, set = { (degrees: Double) in span(degrees).map { time(noon + $0) } }
    return SunEvents(astronomicalDawn: rise(-18), nauticalDawn: rise(-12), civilDawn: rise(-6), sunrise: rise(-0.833), solarNoon: time(noon), sunset: set(-0.833), civilDusk: set(-6), nauticalDusk: set(-12), astronomicalDusk: set(-18), solarMidnight: time(noon + 43200))
  }
  /// The phase by the mean length of a month. The moon rises about 50 minutes later each day, at sunrise when it is new.
  func moon(_ day: Date) -> MoonEvents {
    let age = ((day.timeIntervalSince1970 + 43200 - 947_182_440) / 86400 / 29.530588853), turn = age - age.rounded(.down), late = turn * 86400, sun = sun(day), at = { (event: Date?) in event.map { (one: Date) -> Date in let time = one.addingTimeInterval(late); return time >= day.addingTimeInterval(86400) ? time.addingTimeInterval(-86400) : time } }
    // the four named moments last a day, the rest is between them
    let near = { (goal: Double) in abs(turn - goal) < 0.5 / 29.53 }, phase: MoonPhase = near(0) || near(1) ? .new : near(0.25) ? .firstQuarter : near(0.5) ? .full : near(0.75) ? .lastQuarter : turn < 0.25 ? .waxingCrescent : turn < 0.5 ? .waxingGibbous : turn < 0.75 ? .waningGibbous : .waningCrescent
    return MoonEvents(phase: phase, moonrise: at(sun.sunrise), moonset: at(sun.sunset))
  }
}
