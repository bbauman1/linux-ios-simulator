import Foundation

// Calendars, on Foundation's. Core Foundation's own would not see what is set on an NSCalendar.

public func CFCalendarCopyCurrent() -> CFCalendar! { Calendar.current as NSCalendar }
public func CFCalendarCreateWithIdentifier(_ allocator: CFAllocator!, _ identifier: CFCalendarIdentifier!) -> CFCalendar! { NSCalendar(identifier: NSCalendar.Identifier(rawValue: identifier.rawValue as String)) }
public func CFCalendarGetIdentifier(_ calendar: CFCalendar!) -> CFCalendarIdentifier! { CFCalendarIdentifier(rawValue: calendar.calendarIdentifier.rawValue as NSString) }
public func CFCalendarCopyTimeZone(_ calendar: CFCalendar!) -> CFTimeZone! { calendar.timeZone as NSTimeZone }
public func CFCalendarSetTimeZone(_ calendar: CFCalendar!, _ zone: CFTimeZone!) { calendar.timeZone = zone as TimeZone }
public func CFCalendarCopyLocale(_ calendar: CFCalendar!) -> CFLocale! { calendar.locale.map { $0 as NSLocale } }
public func CFCalendarSetLocale(_ calendar: CFCalendar!, _ locale: CFLocale!) { calendar.locale = locale as Locale }
public func CFCalendarGetFirstWeekday(_ calendar: CFCalendar!) -> CFIndex { calendar.firstWeekday }
public func CFCalendarSetFirstWeekday(_ calendar: CFCalendar!, _ day: CFIndex) { calendar.firstWeekday = day }
public func CFCalendarGetMinimumDaysInFirstWeek(_ calendar: CFCalendar!) -> CFIndex { calendar.minimumDaysInFirstWeek }
public func CFCalendarSetMinimumDaysInFirstWeek(_ calendar: CFCalendar!, _ days: CFIndex) { calendar.minimumDaysInFirstWeek = days }
private func plain(_ range: NSRange) -> CFRange { range.location == NSNotFound ? CFRange(location: kCFNotFound, length: kCFNotFound) : CFRange(location: range.location, length: range.length) }
private func unit(_ unit: CFCalendarUnit) -> NSCalendar.Unit { NSCalendar.Unit(rawValue: unit.rawValue) }
public func CFCalendarGetMinimumRangeOfUnit(_ calendar: CFCalendar!, _ of: CFCalendarUnit) -> CFRange { plain(calendar.minimumRange(of: unit(of))) }
public func CFCalendarGetMaximumRangeOfUnit(_ calendar: CFCalendar!, _ of: CFCalendarUnit) -> CFRange { plain(calendar.maximumRange(of: unit(of))) }
public func CFCalendarGetRangeOfUnit(_ calendar: CFCalendar!, _ smaller: CFCalendarUnit, _ bigger: CFCalendarUnit, _ at: CFAbsoluteTime) -> CFRange { plain(calendar.range(of: unit(smaller), in: unit(bigger), for: Date(timeIntervalSinceReferenceDate: at))) }
public func CFCalendarGetOrdinalityOfUnit(_ calendar: CFCalendar!, _ smaller: CFCalendarUnit, _ bigger: CFCalendarUnit, _ at: CFAbsoluteTime) -> CFIndex { let found = calendar.ordinality(of: unit(smaller), in: unit(bigger), for: Date(timeIntervalSinceReferenceDate: at)); return found == NSNotFound ? kCFNotFound : found }
public func CFCalendarGetTimeRangeOfUnit(_ calendar: CFCalendar!, _ of: CFCalendarUnit, _ at: CFAbsoluteTime, _ start: UnsafeMutablePointer<CFAbsoluteTime>!, _ length: UnsafeMutablePointer<CFTimeInterval>!) -> Bool {
  let all: [(CFCalendarUnit, Calendar.Component)] = [(.era, .era), (.year, .year), (.month, .month), (.day, .day), (.hour, .hour), (.minute, .minute), (.second, .second), (.weekday, .weekday), (.quarter, .quarter), (.weekOfMonth, .weekOfMonth), (.weekOfYear, .weekOfYear), (.yearForWeekOfYear, .yearForWeekOfYear)]
  guard let part = all.first(where: { $0.0 == of })?.1, let found = (calendar as Calendar).dateInterval(of: part, for: Date(timeIntervalSinceReferenceDate: at)) else { return false }
  start?.pointee = found.start.timeIntervalSinceReferenceDate; length?.pointee = found.duration; return true
}

// MARK: What errors say
public func CFErrorCopyFailureReason(_ error: CFError!) -> CFString! { error.localizedFailureReason.map { $0 as NSString } }
public func CFErrorCopyRecoverySuggestion(_ error: CFError!) -> CFString! { error.localizedRecoverySuggestion.map { $0 as NSString } }
