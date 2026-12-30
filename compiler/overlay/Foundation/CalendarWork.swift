// What GNUstep's NSCalendar leaves to Swift's Calendar: see NSCalendar.m in the patch.
extension NSCalendar {
  private static func part(_ unit: UInt) -> Calendar.Component? {
    switch unit {
    case 1 << 1: .era
    case 1 << 2: .year
    case 1 << 3: .month
    case 1 << 4: .day
    case 1 << 5: .hour
    case 1 << 6: .minute
    case 1 << 7: .second
    case 1 << 8, 1 << 13: .weekOfYear
    case 1 << 9: .weekday
    case 1 << 10: .weekdayOrdinal
    case 1 << 11: .quarter
    case 1 << 12: .weekOfMonth
    case 1 << 14: .yearForWeekOfYear
    case 1 << 15: .nanosecond
    default: nil
    }
  }
  @objc(sim_rangeOfUnit:inUnit:forDate:) func simRange(_ smaller: UInt, _ larger: UInt, _ date: Date) -> NSRange {
    guard let a = Self.part(smaller), let b = Self.part(larger), let r = (self as Calendar).range(of: a, in: b, for: date) else { return NSRange(location: NSNotFound, length: NSNotFound) }
    return NSRange(location: r.lowerBound, length: r.count)
  }
  @objc(sim_ordinalityOfUnit:inUnit:forDate:) func simOrdinality(_ smaller: UInt, _ larger: UInt, _ date: Date) -> Int {
    guard let a = Self.part(smaller), let b = Self.part(larger) else { return NSNotFound }
    return (self as Calendar).ordinality(of: a, in: b, for: date) ?? NSNotFound
  }
  @objc(sim_intervalOfUnit:forDate:) func simInterval(_ unit: UInt, _ date: Date) -> NSDateInterval? {
    Self.part(unit).flatMap { (self as Calendar).dateInterval(of: $0, for: date) }.map { $0 as NSDateInterval }
  }
  @objc(sim_dateByAddingUnit:value:toDate:wraps:) func simAdd(_ unit: UInt, _ value: Int, _ date: Date, _ wraps: Bool) -> Date? {
    Self.part(unit).flatMap { (self as Calendar).date(byAdding: $0, value: value, to: date, wrappingComponents: wraps) }
  }
  @objc(sim_nextDateAfterDate:matchingComponents:options:) func simNext(_ date: Date, _ parts: NSDateComponents, _ options: UInt) -> Date? {
    let policy: Calendar.MatchingPolicy = options & 1 << 1 != 0 ? .strict : options & 1 << 8 != 0 ? .previousTimePreservingSmallerComponents : options & 1 << 9 != 0 ? .nextTimePreservingSmallerComponents : .nextTime
    return (self as Calendar).nextDate(after: date, matching: parts as DateComponents, matchingPolicy: policy, repeatedTimePolicy: options & 1 << 13 != 0 ? .last : .first, direction: options & 1 << 2 != 0 ? .backward : .forward)
  }
  @objc(sim_dateBySettingUnit:value:ofDate:) func simSet(_ unit: UInt, _ value: Int, _ date: Date) -> Date? {
    Self.part(unit).flatMap { (self as Calendar).date(bySetting: $0, value: value, of: date) }
  }
  @objc(sim_isDateInWeekend:) func simWeekend(_ date: Date) -> Bool { (self as Calendar).isDateInWeekend(date) }
  @objc(sim_date:matchesComponents:) func simMatches(_ date: Date, _ parts: NSDateComponents) -> Bool { (self as Calendar).date(date, matchesComponents: parts as DateComponents) }
}
