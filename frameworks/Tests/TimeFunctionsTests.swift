import CoreMedia

@main struct TimeFunctionsTests {
  static func main() {
    let t = CMTime(value: 1, timescale: 2), one = CMTimeRange(start: .zero, duration: CMTime(value: 10, timescale: 1)), other = CMTimeRange(start: CMTime(value: 100, timescale: 1), duration: CMTime(value: 5, timescale: 1))
    same([CMTIME_IS_VALID(t), CMTIME_IS_INVALID(t), CMTIME_IS_NUMERIC(t), CMTIME_IS_INDEFINITE(.indefinite), CMTIME_IS_POSITIVEINFINITY(.positiveInfinity), CMTIME_IS_NUMERIC(.positiveInfinity), CMTIME_IS_VALID(.invalid)], [true, false, true, true, true, false, false], "checks")
    same([CMTIMERANGE_IS_VALID(one), CMTIMERANGE_IS_INVALID(.invalid), CMTIMERANGE_IS_EMPTY(.zero), CMTIMERANGE_IS_EMPTY(one)], [true, true, true, false], "checks of ranges")
    same(CMTimeClampToRange(CMTime(value: 30, timescale: 1), range: one), one.end, "after the end"); same(CMTimeClampToRange(CMTime(value: -3, timescale: 1), range: one), .zero, "before the start"); same(CMTimeClampToRange(t, range: one), t, "inside")
    same(CMTimeMapDurationFromRangeToRange(t, fromRange: one, toRange: other), CMTime(value: 1, timescale: 4), "half as long"); same(CMTimeMapTimeFromRangeToRange(CMTime(value: 4, timescale: 1), fromRange: one, toRange: other), CMTime(value: 102, timescale: 1), "another range")
    check(!CMTimeMapDurationFromRangeToRange(t, fromRange: .zero, toRange: one).isValid, "from nothing")
    same(CMTimeMakeFromDictionary(CMTimeCopyAsDictionary(t)), t, "through a dictionary"); same(CMTimeRangeMakeFromDictionary(CMTimeRangeCopyAsDictionary(other)!), other, "a range through a dictionary"); check(!CMTimeMakeFromDictionary(nil).isValid, "no dictionary")
    same(CMTimeCopyDescription(time: t).map { "\($0)" }, "{1/2 = 0.500}", "in words"); same(CMTimeRangeGetUnion(one, otherRange: other).duration.seconds, 105, "both")
    finish("TimeFunctionsTests")
  }
}
