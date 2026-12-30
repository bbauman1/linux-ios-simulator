import CoreLocation
import WeatherKit

@main struct WeatherKitTests {
  static func main() async throws {
    let london = CLLocation(latitude: 51.5, longitude: -0.12), service = WeatherService.shared; unsetenv("SIM_WEATHER")
    do { _ = try await service.weather(for: london); check(false, "no weather without the setting") } catch { same(error as? WeatherError, .permissionDenied, "refused") }
    do { _ = try await service.weather(for: london, including: .hourly).forecast; check(false, "none by the hour") } catch { check(error is WeatherError, "refused by the hour") }
    let legal = try await service.attribution; check(legal.legalPageURL.scheme == "https", "legal page")

    setenv("SIM_WEATHER", "rain:12", 1); let all = try await service.weather(for: london), now = all.currentWeather
    same(now.condition, .rain, "condition"); same(now.condition.description, "Rain", "word"); check(abs(now.temperature.converted(to: .celsius).value - 12) < 1.5, "temperature \(now.temperature)"); check(all.minuteForecast?.contains { $0.precipitationChance >= 0.3 } == true, "will rain"); same(all.minuteForecast?.count, 60, "minutes")
    same(all.hourlyForecast.count, 243, "hours"); same(all.dailyForecast.count, 10, "days"); same(all.hourlyForecast[1].date.timeIntervalSince(all.hourlyForecast[0].date), 3600, "an hour apart"); check(all.hourlyForecast[0].date <= Date(), "starts now"); same(all.dailyForecast.first?.condition, .rain, "today")
    check(all.dailyForecast.allSatisfy { $0.lowTemperature < $0.highTemperature }, "low and high"); check(Set(all.dailyForecast.map(\.condition)).count > 1, "days differ")
    let again = try await service.weather(for: london); same(again.dailyForecast.map(\.highTemperature), all.dailyForecast.map(\.highTemperature), "the same again")
    let (current, daily, alerts) = try await service.weather(for: london, including: .current, .daily, .alerts); same(current.symbolName, "cloud.rain", "symbol"); same(daily.count, 10, "three questions at once"); same(alerts?.count, 0, "no alert")
    let copy = try JSONDecoder().decode(Weather.self, from: JSONEncoder().encode(all)); check(copy.dailyForecast.count == 10 && copy.currentWeather.condition == .rain, "saved and read")
    setenv("SIM_WEATHER", "hurricane", 1); let storm = try await service.weather(for: london, including: .alerts); same(storm?.first?.severity, .extreme, "alert"); same(storm?.first?.summary, "Hurricane Warning", "its words")

    // sun and moon on days with known answers (UTC)
    let time = { (text: String) in ISO8601DateFormatter().date(from: text)! }, day = time("2024-06-21T00:00:00Z"), june = try await service.weather(for: london, including: .daily(startDate: day, endDate: time("2024-06-22T00:00:00Z"))); same(june.count, 1, "one day")
    if let sun = june.first?.sun, Calendar.current.timeZone.secondsFromGMT(for: day) == 0 { check(abs(sun.sunrise!.timeIntervalSince(time("2024-06-21T03:43:00Z"))) < 180, "sunrise \(sun.sunrise!)"); check(abs(sun.sunset!.timeIntervalSince(time("2024-06-21T20:21:00Z"))) < 180, "sunset \(sun.sunset!)"); check(sun.astronomicalDusk == nil, "never quite dark in June") }
    let moon = try await service.weather(for: london, including: .daily(startDate: time("2024-02-20T00:00:00Z"), endDate: time("2024-02-28T00:00:00Z"))).map(\.moon.phase); same(moon.first, .waxingGibbous, "before full"); check(moon.contains(.full), "full on 24 February"); same(moon.last, .waningGibbous, "after full"); same(MoonPhase.full.symbolName, "moonphase.full.moon", "moon symbol")
    let hours = try await service.weather(for: london, including: .hourly(startDate: day, endDate: time("2024-06-22T00:00:00Z"))); same(hours.count, 24, "a day of hours"); check(!hours[1].isDaylight && hours[12].isDaylight, "night and noon"); check(hours[12].uvIndex.value > hours[5].uvIndex.value && hours[1].uvIndex.value == 0, "sunlight")

    let (warm, wet) = try await service.dailyStatistics(for: london, startDay: 364, endDay: 2, including: .temperature, .precipitation); same(warm.days.map(\.day), [364, 365, 366, 1, 2], "over new year"); same(wet.count, 5, "rain too")
    let months = try await service.monthlyStatistics(for: london, including: .temperature); check(months.months[6].averageHighTemperature > months.months[0].averageHighTemperature, "July is warmer"); let south = try await service.monthlyStatistics(for: CLLocation(latitude: -34, longitude: 151), including: .temperature); check(south.months[6].averageHighTemperature < south.months[0].averageHighTemperature, "not in Sydney")
    same(UVIndex.ExposureCategory.high.rangeValue, 6...7, "sunburn"); same(Wind.CompassDirection.northNortheast.abbreviation, "NNE", "wind"); same(WeatherCondition.scatteredThunderstorms.description, "Scattered Thunderstorms", "words")
    finish("WeatherKit")
  }
}
