import ObjectiveC

public typealias UnitDuration = NSUnitDuration   // FoundationEssentials has a small one for its own use.
extension NSUnitDuration {
  private static func make(_ symbol: String, _ seconds: Double) -> NSUnitDuration { NSUnitDuration(symbol: symbol, converter: UnitConverterLinear(coefficient: seconds)) }
  public static let milliseconds = make("ms", 1e-3)
  public static let microseconds = make("µs", 1e-6)
  public static let nanoseconds = make("ns", 1e-9)
  public static let picoseconds = make("ps", 1e-12)
}

/// Sizes of data. GNUstep has no class for them. The base unit is the bit, as on Apple's systems.
@objc(NSUnitInformationStorage) public final class UnitInformationStorage: NSDimension, @unchecked Sendable {
  private static func make(_ symbol: String, _ bits: Double) -> UnitInformationStorage { UnitInformationStorage(symbol: symbol, converter: UnitConverterLinear(coefficient: bits)) }
  public override class func baseUnit() -> Self { unsafeDowncast(bits, to: Self.self) }
  public static let bytes = make("B", 8)
  public static let bits = make("bit", 1)
  public static let nibbles = make("nibble", 4)
  public static let kilobytes = make("kB", 8e3)
  public static let kilobits = make("kb", 1e3)
  public static let megabytes = make("MB", 8e6)
  public static let megabits = make("Mb", 1e6)
  public static let gigabytes = make("GB", 8e9)
  public static let gigabits = make("Gb", 1e9)
  public static let terabytes = make("TB", 8e12)
  public static let terabits = make("Tb", 1e12)
  public static let petabytes = make("PB", 8e15)
  public static let petabits = make("Pb", 1e15)
  public static let exabytes = make("EB", 8e18)
  public static let exabits = make("Eb", 1e18)
  public static let zettabytes = make("ZB", 8e21)
  public static let zettabits = make("Zb", 1e21)
  public static let yottabytes = make("YB", 8e24)
  public static let yottabits = make("Yb", 1e24)
  public static let kibibytes = make("KiB", 0x1p13)
  public static let kibibits = make("Kib", 0x1p10)
  public static let mebibytes = make("MiB", 0x1p23)
  public static let mebibits = make("Mib", 0x1p20)
  public static let gibibytes = make("GiB", 0x1p33)
  public static let gibibits = make("Gib", 0x1p30)
  public static let tebibytes = make("TiB", 0x1p43)
  public static let tebibits = make("Tib", 0x1p40)
  public static let pebibytes = make("PiB", 0x1p53)
  public static let pebibits = make("Pib", 0x1p50)
  public static let exbibytes = make("EiB", 0x1p63)
  public static let exbibits = make("Eib", 0x1p60)
  public static let zebibytes = make("ZiB", 0x1p73)
  public static let zebibits = make("Zib", 0x1p70)
  public static let yobibytes = make("YiB", 0x1p83)
  public static let yobibits = make("Yib", 0x1p80)
}
