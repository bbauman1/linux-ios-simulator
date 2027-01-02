// The names of Apple's CrashReportExtension, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CrashReportExtension: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol CrashReporterExtension {
  func processCrashReport(process: CrashedProcess)
}
extension CrashReporterExtension {
  public func processCrashReport(process: CrashedProcess) {  }
}
open class CrashedProcess: NSObject, @unchecked Sendable {
  private var _reason: CrashReason?; open var reason: CrashReason { get { if let it = _reason { return it }; let it: CrashReason = CrashReason(); _reason = it; return it } set { _reason = newValue } }
  open var binaryImages: [BinaryImageInfo] = []
  open func symbolicateAddress(_ a: UInt64) -> [SymbolicatedFrame] { [] }
  open func symbolicateAddresses(_ a: [UInt64]) -> [[SymbolicatedFrame]] { [] }
  open func symbolAddress(imageName: String? = nil, symbolName: String) -> UInt64 { 0 }
}
public struct CrashReason: @unchecked Sendable {
  public var codes: [UInt64] = []
  public var exception: Int32 = 0
  public init(exception: Int32, codes: [UInt64]) { self.exception = exception; self.codes = codes }
  init() {}
}
public struct BinaryImageInfo: @unchecked Sendable, Codable {
  public var baseAddress: UInt64 = 0
  public var path: String = ""
  public var size: UInt64 = 0
  public var uuid: UUID? = nil
  init() {}
}
public struct SymbolicatedFrame: @unchecked Sendable, Codable {
  public var sourceFile: String? = nil
  public var sourceLine: Int? = nil
  public var symbol: String = ""
  public var symbolOffset: UInt64 = 0
  public var isInline: Bool = false
  public init(symbol: String, symbolOffset: UInt64, sourceFile: String? = nil, sourceLine: Int? = nil, isInline: Bool) { self.symbol = symbol; self.symbolOffset = symbolOffset; self.sourceFile = sourceFile; self.sourceLine = sourceLine; self.isInline = isInline }
  init() {}
}
