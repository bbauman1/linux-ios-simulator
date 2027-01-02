import Foundation
@_exported import UIKit
import UniformTypeIdentifiers
@_exported import XCTest

// What Apple's XCTest has and Linux's lacks. simbuild adds this module to tests.

/// Something to keep with a test. Set SIM_TEST_ATTACHMENTS to a folder to get the files; without it they are dropped.
open class XCTAttachment: NSObject {
  public enum Lifetime: Int, Sendable { case keepAlways, deleteOnSuccess }
  public enum ImageQuality: Int, Sendable { case original, medium, low }
  open var name: String?, userInfo: [AnyHashable: Any]?, lifetime = Lifetime.deleteOnSuccess
  public let uniformTypeIdentifier: String
  let payload: () -> Data?
  init(type: String, name: String?, _ payload: @escaping () -> Data?) { uniformTypeIdentifier = type; self.payload = payload; super.init(); self.name = name }

  public convenience init(uniformTypeIdentifier type: String?, name: String?, payload: Data?, userInfo: [AnyHashable: Any]? = nil) { self.init(type: type ?? "public.data", name: name) { payload }; self.userInfo = userInfo }
  public convenience init(data: Data) { self.init(type: "public.data", name: nil) { data } }
  public convenience init(data: Data, uniformTypeIdentifier: String) { self.init(type: uniformTypeIdentifier, name: nil) { data } }
  public convenience init(string: String) { self.init(type: "public.plain-text", name: nil) { Data(string.utf8) } }
  public convenience init(plistObject: Any) { self.init(type: "com.apple.property-list", name: nil) { try? PropertyListSerialization.data(fromPropertyList: plistObject, format: .xml, options: 0) } }
  public convenience init(contentsOfFile url: URL) { self.init(contentsOfFile: url, uniformTypeIdentifier: UTType(filenameExtension: url.pathExtension)?.identifier ?? "public.data") }
  public convenience init(contentsOfFile url: URL, uniformTypeIdentifier: String) { let data = try? Data(contentsOf: url); self.init(type: uniformTypeIdentifier, name: url.lastPathComponent) { data } }
  public convenience init(image: UIImage) { self.init(type: "public.png", name: nil) { image.pngData() } }
  public convenience init(image: UIImage, quality: ImageQuality) { if quality == .original { self.init(image: image) } else { self.init(type: "public.jpeg", name: nil) { image.jpegData(compressionQuality: quality == .medium ? 0.6 : 0.3) } } }

  private static let lock = NSLock()
  nonisolated(unsafe) private static var count = 0
  func keep() {
    guard let folder = ProcessInfo.processInfo.environment["SIM_TEST_ATTACHMENTS"], !folder.isEmpty, let data = payload() else { return }
    let number = Self.lock.withLock { Self.count += 1; return Self.count }, ending = UTType(uniformTypeIdentifier)?.preferredFilenameExtension
    var file = "\(number) " + (name ?? "attachment").replacingOccurrences(of: "/", with: "-")
    if let ending, !file.hasSuffix("." + ending) { file += "." + ending }
    try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true); try? data.write(to: URL(fileURLWithPath: folder).appendingPathComponent(file))
  }
}

public protocol XCTActivity: AnyObject {
  var name: String { get }
  func add(_ attachment: XCTAttachment)
}
extension XCTestCase: XCTActivity { public func add(_ attachment: XCTAttachment) { attachment.keep() } }
private final class Activity: NSObject, XCTActivity {
  let name: String
  init(_ name: String) { self.name = name }
  func add(_ attachment: XCTAttachment) { attachment.keep() }
}
open class XCTContext: NSObject {
  @preconcurrency @MainActor open class func runActivity<Result>(named name: String, block: @MainActor (any XCTActivity) throws -> Result) rethrows -> Result { try block(Activity(name)) }
}

public struct XCTSourceCodeLocation: Sendable, Hashable {
  public let fileURL: URL, lineNumber: Int
  public init(fileURL: URL, lineNumber: Int) { self.fileURL = fileURL; self.lineNumber = lineNumber }
  public init(filePath: String, lineNumber: Int) { self.init(fileURL: URL(fileURLWithPath: filePath), lineNumber: lineNumber) }
  public init(filePath: StaticString, lineNumber: UInt) { self.init(filePath: "\(filePath)", lineNumber: Int(lineNumber)) }
}
public struct XCTSourceCodeContext: Sendable {
  public var location: XCTSourceCodeLocation?
  public init(location: XCTSourceCodeLocation? = nil) { self.location = location }
}
public struct XCTIssue {
  public enum IssueType: Int, Sendable { case assertionFailure, thrownError, uncaughtException, performanceRegression, system, unmatchedExpectedFailure }
  public var type: IssueType, compactDescription: String, detailedDescription: String?, sourceCodeContext: XCTSourceCodeContext, associatedError: (any Error)?, attachments: [XCTAttachment]
  public init(type: IssueType, compactDescription: String, detailedDescription: String? = nil, sourceCodeContext: XCTSourceCodeContext = .init(), associatedError: (any Error)? = nil, attachments: [XCTAttachment] = []) {
    self.type = type; self.compactDescription = compactDescription; self.detailedDescription = detailedDescription; self.sourceCodeContext = sourceCodeContext; self.associatedError = associatedError; self.attachments = attachments
  }
  public mutating func add(_ attachment: XCTAttachment) { attachments.append(attachment) }
}
nonisolated(unsafe) private var allowances: [ObjectIdentifier: TimeInterval] = [:]
private let allowancesLock = NSLock()
extension XCTestCase {
  /// How long a test may take. Xcode only minds it if a test plan asks for that, and nothing stops a test here.
  public var executionTimeAllowance: TimeInterval {
    get { allowancesLock.withLock { allowances[ObjectIdentifier(self)] ?? 600 } }
    set { allowancesLock.withLock { allowances[ObjectIdentifier(self)] = max(60, (newValue / 60).rounded(.up) * 60) } }
  }
}
extension XCTestCase {
  public func record(_ issue: XCTIssue) {
    for one in issue.attachments { one.keep() }
    let place = issue.sourceCodeContext.location
    recordFailure(withDescription: issue.detailedDescription ?? issue.compactDescription, inFile: place?.fileURL.path ?? "<unknown>", atLine: place?.lineNumber ?? 0, expected: issue.type == .assertionFailure)
  }
}

// MARK: Measuring. Only time is measured, whatever is asked for.

public struct XCTPerformanceMeasurementTimestamp: Sendable {
  public let absoluteTime: UInt64, date: Date
  public init(absoluteTime: UInt64, date: Date) { self.absoluteTime = absoluteTime; self.date = date }
  public init() { self.init(absoluteTime: DispatchTime.now().uptimeNanoseconds, date: Date()) }
}
public struct XCTPerformanceMeasurement {
  public enum Polarity: Int, Sendable { case prefersSmaller = -1, unspecified = 0, prefersLarger = 1 }
  public let identifier: String, displayName: String, value: Measurement<Unit>, doubleValue: Double, unitSymbol: String, polarity: Polarity
  public init(identifier: String, displayName: String, value: Measurement<Unit>, polarity: Polarity = .prefersSmaller) {
    (self.identifier, self.displayName, self.value, doubleValue, unitSymbol, self.polarity) = (identifier, displayName, value, value.value, value.unit.symbol, polarity)
  }
  public init(identifier: String, displayName: String, doubleValue: Double, unitSymbol: String, polarity: Polarity = .prefersSmaller) {
    self.init(identifier: identifier, displayName: displayName, value: Measurement(value: doubleValue, unit: Unit(symbol: unitSymbol)), polarity: polarity)
  }
}
public protocol XCTMetric: NSObjectProtocol {
  func reportMeasurements(from startTime: XCTPerformanceMeasurementTimestamp, to endTime: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement]
  func willBeginMeasuring()
  func didStopMeasuring()
}
extension XCTMetric {
  public func reportMeasurements(from startTime: XCTPerformanceMeasurementTimestamp, to endTime: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] { [] }
  public func willBeginMeasuring() {}
  public func didStopMeasuring() {}
}
open class XCTClockMetric: NSObject, XCTMetric { public override init() { super.init() } }
open class XCTCPUMetric: NSObject, XCTMetric { public override init() { super.init() }; public init(limitingToCurrentThread: Bool) { super.init() }; public init(application: XCUIApplication) { super.init() } }
open class XCTMemoryMetric: NSObject, XCTMetric { public override init() { super.init() }; public init(application: XCUIApplication) { super.init() } }
open class XCTStorageMetric: NSObject, XCTMetric { public override init() { super.init() }; public init(application: XCUIApplication) { super.init() } }
open class XCTMeasureOptions: NSObject {
  public struct InvocationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let manuallyStart = Self(rawValue: 1), manuallyStop = Self(rawValue: 2) }
  open var iterationCount = 5, invocationOptions: InvocationOptions = []
  public override init() { super.init() }
  open class var `default`: XCTMeasureOptions { XCTMeasureOptions() }
}
extension XCTestCase {
  public class var defaultMetrics: [any XCTMetric] { [XCTClockMetric()] }
  public class var defaultMeasureOptions: XCTMeasureOptions { .default }
  public func measure(metrics: [any XCTMetric], block: () -> Void) { measure(metrics: metrics, options: .default, block: block) }
  public func measure(options: XCTMeasureOptions, block: () -> Void) { measure(metrics: Self.defaultMetrics, options: options, block: block) }
  public func measure(metrics: [any XCTMetric], options: XCTMeasureOptions, block: () -> Void) {
    // XCTest keeps the times. A metric of the test's own gets its calls and has its results printed.
    let own = metrics.filter { !"\(type(of: $0))".hasPrefix("XCT") }
    let block = own.isEmpty ? block : {
      let start = XCTPerformanceMeasurementTimestamp()
      own.forEach { $0.willBeginMeasuring() }
      block()
      own.forEach { $0.didStopMeasuring() }
      let end = XCTPerformanceMeasurementTimestamp()
      for one in own { for found in (try? one.reportMeasurements(from: start, to: end)) ?? [] { print("\(found.displayName): \(found.doubleValue) \(found.unitSymbol)") } }
    }
    if options.invocationOptions.isEmpty { return measure(block: block) }
    measureMetrics(Self.defaultPerformanceMetrics, automaticallyStartMeasuring: !options.invocationOptions.contains(.manuallyStart), for: block)
  }
}

extension XCTestCase: @retroactive CustomStringConvertible {
  /// As Xcode writes it: -[MyTests testThis]. The XCTest of Swift on Linux calls the same test MyTests.testThis.
  public var description: String {
    guard let dot = name.lastIndex(of: ".") else { return name }
    return "-[\(name[..<dot]) \(name[name.index(after: dot)...])]"
  }
}
/// For the list of tests that Swift packages used to carry for Linux, in a package that has only the list. Nothing calls the list.
public func testCase(_ list: @escaping () -> [XCTestCaseEntry]) -> XCTestCaseEntry { (XCTestCase.self, []) }
