// Names of MetricKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("MetricKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("MetricKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class MetricManager: NSObject, @unchecked Sendable {
  open var enabledStateReportingDomains: Set<StateReportingDomain> = []
  public var metricReports: some AsyncSequence<MetricReport, Never> { AsyncStream<MetricReport> { $0.finish() } }
  public var diagnosticReports: some AsyncSequence<DiagnosticReport, Never> { AsyncStream<DiagnosticReport> { $0.finish() } }
  public convenience init(enabledStateReportingDomains: Set<StateReportingDomain>) { self.init(); self.enabledStateReportingDomains = enabledStateReportingDomains }
  open func trackLaunchTask<Result, Failure>(id: LaunchTaskID, onTrackingError: ((MetricManager.LaunchTaskError) -> Void)? = nil, _ c: () async throws(Failure) -> Result) async throws(Failure) -> Result { _missing("trackLaunchTask") }
  open func trackLaunchTask<Result, Failure>(id: LaunchTaskID, onTrackingError: ((MetricManager.LaunchTaskError) -> Void)? = nil, _ c: () throws(Failure) -> Result) throws(Failure) -> Result { _missing("trackLaunchTask") }
}
extension MetricManager { public struct LaunchTaskError: Swift.Error, @unchecked Sendable {
  private var _taskID: LaunchTaskID?; public var taskID: LaunchTaskID { get { _taskID ?? LaunchTaskID() } set { _taskID = newValue } }
  public var reason: MetricManager.LaunchTaskError.Reason = .invalidID
  init() {}
} }
extension MetricManager.LaunchTaskError { public enum Reason: Sendable {
  case invalidID
  case maxCountExceeded
  case pastDeadline
  case duplicateTask
  case taskUnknown
  case internalFailure
} }
public struct LaunchTaskID: @unchecked Sendable {
  init() {}
}
extension MetricManager { public struct ReportedState: @unchecked Sendable {
  public var domain: String = ""
  public var label: String = ""
  private var _duration: Measurement<UnitDuration>?; public var duration: Measurement<UnitDuration> { get { _duration ?? Measurement(value: 0, unit: .baseUnit()) } set { _duration = newValue } }
  init() {}
} }
public struct MetricReport: @unchecked Sendable {
  private var _timeRange: DateInterval?; public var timeRange: DateInterval { get { _timeRange ?? DateInterval() } set { _timeRange = newValue } }
  public var environment: MetricReport.Environment? = nil
  public var intervalEntries: [MetricReport.IntervalEntry] = []
  public var stateEntries: [MetricReport.StateEntry] = []
  public static var encodingFormatKey: CodingUserInfoKey { _missing() }
  init() {}
}
extension MetricReport { public enum EncodingFormat: Sendable {
  case `default`
  case byStateReportingDomain
} }
extension MetricReport { public struct Environment: @unchecked Sendable {
  public var deviceType: String = ""
  private var _osVersion: OSVersion?; public var osVersion: OSVersion { get { _osVersion ?? OSVersion() } set { _osVersion = newValue } }
  public var platformArchitecture: String = ""
  public var regionFormat: String = ""
  public var latestApplicationVersion: String = ""
  public var includesMultipleApplicationVersions: Bool = false
  public var isTestFlightApp: Bool = false
  public var lowPowerModeEnabled: Bool = false
  public var hasExceededStateLimit: Bool = false
  public var applicationBuildVersion: String = ""
  public var bundleIdentifier: String = ""
  init() {}
} }
extension MetricReport { public struct IntervalEntry: @unchecked Sendable {
  private var _duration: Measurement<UnitDuration>?; public var duration: Measurement<UnitDuration> { get { _duration ?? Measurement(value: 0, unit: .baseUnit()) } set { _duration = newValue } }
  public var states: [MetricManager.ReportedState] = []
  public var values: [MetricResult] = []
  init() {}
} }
extension MetricReport { public struct StateEntry: @unchecked Sendable {
  private var _state: MetricManager.ReportedState?; public var state: MetricManager.ReportedState { get { _state ?? MetricManager.ReportedState() } set { _state = newValue } }
  public var values: [MetricResult] = []
  init() {}
} }
public struct DiagnosticReport: @unchecked Sendable {
  private var _timeRange: DateInterval?; public var timeRange: DateInterval { get { _timeRange ?? DateInterval() } set { _timeRange = newValue } }
  private var _environment: DiagnosticReport.Environment?; public var environment: DiagnosticReport.Environment { get { _environment ?? DiagnosticReport.Environment() } set { _environment = newValue } }
  private var _result: DiagnosticResult?; public var result: DiagnosticResult { get { _result ?? _missing() } set { _result = newValue } }
  init() {}
}
extension DiagnosticReport { public struct Environment: @unchecked Sendable {
  public var deviceType: String = ""
  private var _osVersion: OSVersion?; public var osVersion: OSVersion { get { _osVersion ?? OSVersion() } set { _osVersion = newValue } }
  public var platformArchitecture: String = ""
  public var regionFormat: String = ""
  public var applicationVersion: String = ""
  public var isTestFlightApp: Bool = false
  public var lowPowerModeEnabled: Bool = false
  public var states: [MetricManager.ReportedState] = []
  public var signpostData: [SignpostRecord] = []
  public var applicationBuildVersion: String = ""
  public var bundleIdentifier: String = ""
  public var pid: pid_t? = nil
  init() {}
} }
public enum MetricResult: Sendable {
  case hangTime(HangTimeMetric)
  case hitchTime(HitchTimeMetric)
  case foregroundTermination(ForegroundTerminationMetric)
  case backgroundTermination(BackgroundTerminationMetric)
  case totalForegroundTime(TotalForegroundTimeMetric)
  case totalBackgroundTime(TotalBackgroundTimeMetric)
  case totalBackgroundAudioTime(TotalBackgroundAudioTimeMetric)
  case totalBackgroundLocationTime(TotalBackgroundLocationTimeMetric)
  case locationActivityTime(LocationActivityTimeMetric)
  case signpostInterval(SignpostIntervalMetric)
  case cpuTime(CPUTimeMetric)
  case cpuInstructionsCount(CPUInstructionsCountMetric)
  case peakMemory(PeakMemoryMetric)
  case suspendedMemory(SuspendedMemoryMetric)
  case totalWiFiUpload(TotalWiFiUploadMetric)
  case totalWiFiDownload(TotalWiFiDownloadMetric)
  case totalCellularUpload(TotalCellularUploadMetric)
  case totalCellularDownload(TotalCellularDownloadMetric)
  case cellularConditionTime(CellularConditionTimeMetric)
  case timeToFirstDraw(TimeToFirstDrawMetric)
  case applicationResumeTime(ApplicationResumeTimeMetric)
  case optimizedTimeToFirstDraw(OptimizedTimeToFirstDrawMetric)
  case extendedLaunch(ExtendedLaunchMetric)
  case logicalDiskWrites(LogicalDiskWritesMetric)
  case totalFileCount(TotalFileCountMetric)
  case totalFileSize(TotalFileSizeMetric)
  case totalDiskSpaceCapacity(TotalDiskSpaceCapacityMetric)
  case pixelLuminance(PixelLuminanceMetric)
  case gpuTime(GPUTimeMetric)
  case metalFrameRate(MetalFrameRateMetric)
  public var metricGroup: MetricGroup { _missing() }
}
public struct MetricGroup: @unchecked Sendable {
  private var _which = ""
  public static var cpu: MetricGroup { var it = MetricGroup(); it._which = "cpu"; return it }
  public static var memory: MetricGroup { var it = MetricGroup(); it._which = "memory"; return it }
  public static var diskIO: MetricGroup { var it = MetricGroup(); it._which = "diskIO"; return it }
  public static var networkTransfer: MetricGroup { var it = MetricGroup(); it._which = "networkTransfer"; return it }
  public static var display: MetricGroup { var it = MetricGroup(); it._which = "display"; return it }
  public static var animation: MetricGroup { var it = MetricGroup(); it._which = "animation"; return it }
  public static var applicationResponsiveness: MetricGroup { var it = MetricGroup(); it._which = "applicationResponsiveness"; return it }
  public static var cellularCondition: MetricGroup { var it = MetricGroup(); it._which = "cellularCondition"; return it }
  public static var locationActivity: MetricGroup { var it = MetricGroup(); it._which = "locationActivity"; return it }
  public static var gpu: MetricGroup { var it = MetricGroup(); it._which = "gpu"; return it }
  public static var signpost: MetricGroup { var it = MetricGroup(); it._which = "signpost"; return it }
  public static var appLaunch: MetricGroup { var it = MetricGroup(); it._which = "appLaunch"; return it }
  public static var appRuntime: MetricGroup { var it = MetricGroup(); it._which = "appRuntime"; return it }
  public static var appTermination: MetricGroup { var it = MetricGroup(); it._which = "appTermination"; return it }
  public static var diskSpaceUsage: MetricGroup { var it = MetricGroup(); it._which = "diskSpaceUsage"; return it }
  public static var frameStatistics: MetricGroup { var it = MetricGroup(); it._which = "frameStatistics"; return it }
  init() {}
}
public enum DiagnosticResult: Sendable {
  case appLaunch(AppLaunchDiagnostic)
  case cpuException(CPUExceptionDiagnostic)
  case crash(CrashDiagnostic)
  case diskWriteException(DiskWriteExceptionDiagnostic)
  case hang(HangDiagnostic)
  case memoryException(MemoryExceptionDiagnostic)
}
public struct CallStackTree: @unchecked Sendable {
  private var _callStackThreads: ContiguousArray<CallStackThread>?; public var callStackThreads: ContiguousArray<CallStackThread> { get { _callStackThreads ?? _missing() } set { _callStackThreads = newValue } }
  public var callStackPerThread: Bool = false
  public var binaryInfo: [UUID : CallStackTree.BinaryInfo] = [:]
  init() {}
  public func forEachFrame(_ a: @escaping (CallStackFrame) throws -> Void) rethrows { _idle() }
}
public struct CallStackThread: @unchecked Sendable {
  private var _rootFrames: ContiguousArray<CallStackFrame>?; public var rootFrames: ContiguousArray<CallStackFrame> { get { _rootFrames ?? _missing() } set { _rootFrames = newValue } }
  public var threadAttributed: Bool? = nil
  init() {}
}
public struct CallStackFrame: @unchecked Sendable {
  public var binaryUUID: UUID? = nil
  public var address: UInt64? = nil
  public var offsetIntoBinaryTextSegment: UInt64? = nil
  public var sampleCount: Int? = nil
  private var _subFrames: ContiguousArray<CallStackFrame>?; public var subFrames: ContiguousArray<CallStackFrame> { get { _subFrames ?? _missing() } set { _subFrames = newValue } }
  init() {}
  public func binaryName(from: CallStackTree) -> String? { _idle(); return nil }
}
extension CallStackTree { public struct BinaryInfo: @unchecked Sendable {
  public var uuid: UUID = UUID()
  public var name: String = ""
  init() {}
} }
public struct CrashDiagnostic: @unchecked Sendable {
  private var _callStackTree: CallStackTree?; public var callStackTree: CallStackTree { get { _callStackTree ?? CallStackTree() } set { _callStackTree = newValue } }
  public var exceptionType: Int? = nil
  public var exceptionCode: UInt64? = nil
  public var signal: Int? = nil
  public var exceptionReason: CrashDiagnostic.ObjectiveCExceptionReason? = nil
  public var virtualMemoryRegionInfo: String? = nil
  public var terminationCategory: CrashDiagnostic.TerminationCategory? = nil
  public var terminationReason: CrashDiagnostic.TerminationReason? = nil
  init() {}
}
extension CrashDiagnostic { public struct ObjectiveCExceptionReason: @unchecked Sendable {
  public var composedMessage: String = ""
  public var formatString: String = ""
  public var arguments: [String] = []
  public var exceptionType: String = ""
  public var className: String = ""
  public var exceptionName: String = ""
  init() {}
} }
extension CrashDiagnostic { public struct TerminationCategory: @unchecked Sendable {
  private var _which = ""
  public static var badAccess: CrashDiagnostic.TerminationCategory { var it = TerminationCategory(); it._which = "badAccess"; return it }
  public static var abnormal: CrashDiagnostic.TerminationCategory { var it = TerminationCategory(); it._which = "abnormal"; return it }
  public static var illegalInstruction: CrashDiagnostic.TerminationCategory { var it = TerminationCategory(); it._which = "illegalInstruction"; return it }
  public static var watchdog: CrashDiagnostic.TerminationCategory { var it = TerminationCategory(); it._which = "watchdog"; return it }
  public static var taskTimeout: CrashDiagnostic.TerminationCategory { var it = TerminationCategory(); it._which = "taskTimeout"; return it }
  public static var fileLock: CrashDiagnostic.TerminationCategory { var it = TerminationCategory(); it._which = "fileLock"; return it }
  init() {}
} }
extension CrashDiagnostic { public struct TerminationReason: @unchecked Sendable {
  init() {}
} }
public struct HangDiagnostic: @unchecked Sendable {
  private var _callStackTree: CallStackTree?; public var callStackTree: CallStackTree { get { _callStackTree ?? CallStackTree() } set { _callStackTree = newValue } }
  private var _hangDuration: Measurement<UnitDuration>?; public var hangDuration: Measurement<UnitDuration> { get { _hangDuration ?? Measurement(value: 0, unit: .baseUnit()) } set { _hangDuration = newValue } }
  init() {}
}
public struct CPUExceptionDiagnostic: @unchecked Sendable {
  private var _callStackTree: CallStackTree?; public var callStackTree: CallStackTree { get { _callStackTree ?? CallStackTree() } set { _callStackTree = newValue } }
  private var _totalCPUTime: Measurement<UnitDuration>?; public var totalCPUTime: Measurement<UnitDuration> { get { _totalCPUTime ?? Measurement(value: 0, unit: .baseUnit()) } set { _totalCPUTime = newValue } }
  private var _totalSampledTime: Measurement<UnitDuration>?; public var totalSampledTime: Measurement<UnitDuration> { get { _totalSampledTime ?? Measurement(value: 0, unit: .baseUnit()) } set { _totalSampledTime = newValue } }
  init() {}
}
public struct DiskWriteExceptionDiagnostic: @unchecked Sendable {
  private var _callStackTree: CallStackTree?; public var callStackTree: CallStackTree { get { _callStackTree ?? CallStackTree() } set { _callStackTree = newValue } }
  private var _totalBytesWritten: Measurement<UnitInformationStorage>?; public var totalBytesWritten: Measurement<UnitInformationStorage> { get { _totalBytesWritten ?? Measurement(value: 0, unit: .baseUnit()) } set { _totalBytesWritten = newValue } }
  init() {}
}
public struct AppLaunchDiagnostic: @unchecked Sendable {
  private var _callStackTree: CallStackTree?; public var callStackTree: CallStackTree { get { _callStackTree ?? CallStackTree() } set { _callStackTree = newValue } }
  private var _launchDuration: Measurement<UnitDuration>?; public var launchDuration: Measurement<UnitDuration> { get { _launchDuration ?? Measurement(value: 0, unit: .baseUnit()) } set { _launchDuration = newValue } }
  init() {}
}
public struct MemoryExceptionDiagnostic: @unchecked Sendable {
  private var _callStackTree: CallStackTree?; public var callStackTree: CallStackTree { get { _callStackTree ?? CallStackTree() } set { _callStackTree = newValue } }
  init() {}
}
public struct TotalForegroundTimeMetric: @unchecked Sendable {
  private var _value: Measurement<UnitDuration>?; public var value: Measurement<UnitDuration> { get { _value ?? Measurement(value: 0, unit: .baseUnit()) } set { _value = newValue } }
  init() {}
}
public struct TotalBackgroundTimeMetric: @unchecked Sendable {
  private var _value: Measurement<UnitDuration>?; public var value: Measurement<UnitDuration> { get { _value ?? Measurement(value: 0, unit: .baseUnit()) } set { _value = newValue } }
  init() {}
}
public struct TotalBackgroundAudioTimeMetric: @unchecked Sendable {
  private var _value: Measurement<UnitDuration>?; public var value: Measurement<UnitDuration> { get { _value ?? Measurement(value: 0, unit: .baseUnit()) } set { _value = newValue } }
  init() {}
}
public struct TotalBackgroundLocationTimeMetric: @unchecked Sendable {
  private var _value: Measurement<UnitDuration>?; public var value: Measurement<UnitDuration> { get { _value ?? Measurement(value: 0, unit: .baseUnit()) } set { _value = newValue } }
  init() {}
}
public struct LocationActivityTimeMetric: @unchecked Sendable {
  private var _bestAccuracyForNavigation: Measurement<UnitDuration>?; public var bestAccuracyForNavigation: Measurement<UnitDuration> { get { _bestAccuracyForNavigation ?? Measurement(value: 0, unit: .baseUnit()) } set { _bestAccuracyForNavigation = newValue } }
  private var _bestAccuracy: Measurement<UnitDuration>?; public var bestAccuracy: Measurement<UnitDuration> { get { _bestAccuracy ?? Measurement(value: 0, unit: .baseUnit()) } set { _bestAccuracy = newValue } }
  private var _tenMeters: Measurement<UnitDuration>?; public var tenMeters: Measurement<UnitDuration> { get { _tenMeters ?? Measurement(value: 0, unit: .baseUnit()) } set { _tenMeters = newValue } }
  private var _oneHundredMeter: Measurement<UnitDuration>?; public var oneHundredMeter: Measurement<UnitDuration> { get { _oneHundredMeter ?? Measurement(value: 0, unit: .baseUnit()) } set { _oneHundredMeter = newValue } }
  private var _oneKilometer: Measurement<UnitDuration>?; public var oneKilometer: Measurement<UnitDuration> { get { _oneKilometer ?? Measurement(value: 0, unit: .baseUnit()) } set { _oneKilometer = newValue } }
  private var _threeKilometers: Measurement<UnitDuration>?; public var threeKilometers: Measurement<UnitDuration> { get { _threeKilometers ?? Measurement(value: 0, unit: .baseUnit()) } set { _threeKilometers = newValue } }
  private var _reducedAccuracy: Measurement<UnitDuration>?; public var reducedAccuracy: Measurement<UnitDuration> { get { _reducedAccuracy ?? Measurement(value: 0, unit: .baseUnit()) } set { _reducedAccuracy = newValue } }
  init() {}
}
public struct CellularConditionTimeMetric: @unchecked Sendable {
  init() {}
}
public struct TimeToFirstDrawMetric: @unchecked Sendable {
  init() {}
}
public struct OptimizedTimeToFirstDrawMetric: @unchecked Sendable {
  init() {}
}
public struct ApplicationResumeTimeMetric: @unchecked Sendable {
  init() {}
}
public struct ExtendedLaunchMetric: @unchecked Sendable {
  init() {}
}
public struct HangTimeMetric: @unchecked Sendable {
  init() {}
}
public struct HitchTimeMetric: @unchecked Sendable {
  private var _totalHitchTime: Measurement<UnitDuration>?; public var totalHitchTime: Measurement<UnitDuration> { get { _totalHitchTime ?? Measurement(value: 0, unit: .baseUnit()) } set { _totalHitchTime = newValue } }
  private var _totalAnimationTime: Measurement<UnitDuration>?; public var totalAnimationTime: Measurement<UnitDuration> { get { _totalAnimationTime ?? Measurement(value: 0, unit: .baseUnit()) } set { _totalAnimationTime = newValue } }
  init() {}
}
public struct CPUTimeMetric: @unchecked Sendable {
  private var _value: Measurement<UnitDuration>?; public var value: Measurement<UnitDuration> { get { _value ?? Measurement(value: 0, unit: .baseUnit()) } set { _value = newValue } }
  init() {}
}
public struct CPUInstructionsCountMetric: @unchecked Sendable {
  public var value: Int = 0
  init() {}
}
public struct PeakMemoryMetric: @unchecked Sendable {
  private var _value: Measurement<UnitInformationStorage>?; public var value: Measurement<UnitInformationStorage> { get { _value ?? Measurement(value: 0, unit: .baseUnit()) } set { _value = newValue } }
  init() {}
}
public struct SuspendedMemoryMetric: @unchecked Sendable {
  init() {}
}
public struct GPUTimeMetric: @unchecked Sendable {
  private var _value: Measurement<UnitDuration>?; public var value: Measurement<UnitDuration> { get { _value ?? Measurement(value: 0, unit: .baseUnit()) } set { _value = newValue } }
  init() {}
}
public struct MetalFrameRateMetric: @unchecked Sendable {
  private var _framesPerSecond: Measurement<UnitFrequency>?; public var framesPerSecond: Measurement<UnitFrequency> { get { _framesPerSecond ?? Measurement(value: 0, unit: .baseUnit()) } set { _framesPerSecond = newValue } }
  public var frameCount: Int = 0
  private var _activeDrawingDuration: Measurement<UnitDuration>?; public var activeDrawingDuration: Measurement<UnitDuration> { get { _activeDrawingDuration ?? Measurement(value: 0, unit: .baseUnit()) } set { _activeDrawingDuration = newValue } }
  public var layerName: String = ""
  init() {}
}
public struct PixelLuminanceMetric: @unchecked Sendable {
  init() {}
}
open class AveragePixelLuminance: NSObject, @unchecked Sendable {
  public static func baseUnit() -> AveragePixelLuminance { _idle(); return AveragePixelLuminance() }
}
public struct TotalWiFiUploadMetric: @unchecked Sendable {
  private var _value: Measurement<UnitInformationStorage>?; public var value: Measurement<UnitInformationStorage> { get { _value ?? Measurement(value: 0, unit: .baseUnit()) } set { _value = newValue } }
  init() {}
}
public struct TotalWiFiDownloadMetric: @unchecked Sendable {
  private var _value: Measurement<UnitInformationStorage>?; public var value: Measurement<UnitInformationStorage> { get { _value ?? Measurement(value: 0, unit: .baseUnit()) } set { _value = newValue } }
  init() {}
}
public struct TotalCellularUploadMetric: @unchecked Sendable {
  private var _value: Measurement<UnitInformationStorage>?; public var value: Measurement<UnitInformationStorage> { get { _value ?? Measurement(value: 0, unit: .baseUnit()) } set { _value = newValue } }
  init() {}
}
public struct TotalCellularDownloadMetric: @unchecked Sendable {
  private var _value: Measurement<UnitInformationStorage>?; public var value: Measurement<UnitInformationStorage> { get { _value ?? Measurement(value: 0, unit: .baseUnit()) } set { _value = newValue } }
  init() {}
}
public struct LogicalDiskWritesMetric: @unchecked Sendable {
  private var _value: Measurement<UnitInformationStorage>?; public var value: Measurement<UnitInformationStorage> { get { _value ?? Measurement(value: 0, unit: .baseUnit()) } set { _value = newValue } }
  init() {}
}
public struct TotalDiskSpaceCapacityMetric: @unchecked Sendable {
  private var _capacity: Measurement<UnitInformationStorage>?; public var capacity: Measurement<UnitInformationStorage> { get { _capacity ?? Measurement(value: 0, unit: .baseUnit()) } set { _capacity = newValue } }
  private var _spaceUsed: Measurement<UnitInformationStorage>?; public var spaceUsed: Measurement<UnitInformationStorage> { get { _spaceUsed ?? Measurement(value: 0, unit: .baseUnit()) } set { _spaceUsed = newValue } }
  init() {}
}
public struct TotalFileCountMetric: @unchecked Sendable {
  public var binaryFileCount: Int = 0
  public var dataFileCount: Int = 0
  init() {}
}
public struct TotalFileSizeMetric: @unchecked Sendable {
  private var _binaryFileSize: Measurement<UnitInformationStorage>?; public var binaryFileSize: Measurement<UnitInformationStorage> { get { _binaryFileSize ?? Measurement(value: 0, unit: .baseUnit()) } set { _binaryFileSize = newValue } }
  private var _cacheFolderSize: Measurement<UnitInformationStorage>?; public var cacheFolderSize: Measurement<UnitInformationStorage> { get { _cacheFolderSize ?? Measurement(value: 0, unit: .baseUnit()) } set { _cacheFolderSize = newValue } }
  private var _cloneSize: Measurement<UnitInformationStorage>?; public var cloneSize: Measurement<UnitInformationStorage> { get { _cloneSize ?? Measurement(value: 0, unit: .baseUnit()) } set { _cloneSize = newValue } }
  private var _dataFileSize: Measurement<UnitInformationStorage>?; public var dataFileSize: Measurement<UnitInformationStorage> { get { _dataFileSize ?? Measurement(value: 0, unit: .baseUnit()) } set { _dataFileSize = newValue } }
  init() {}
}
public struct ForegroundTerminationMetric: @unchecked Sendable {
  public var normalTerminationCount: Int = 0
  public var memoryLimitTerminationCount: Int = 0
  public var badAccessTerminationCount: Int = 0
  public var abnormalTerminationCount: Int = 0
  public var illegalInstructionTerminationCount: Int = 0
  public var watchdogTerminationCount: Int = 0
  init() {}
}
public struct BackgroundTerminationMetric: @unchecked Sendable {
  public var normalTerminationCount: Int = 0
  public var memoryLimitTerminationCount: Int = 0
  public var highCPUTerminationCount: Int = 0
  public var systemPressureTerminationCount: Int = 0
  public var badAccessTerminationCount: Int = 0
  public var abnormalTerminationCount: Int = 0
  public var illegalInstructionTerminationCount: Int = 0
  public var watchdogTerminationCount: Int = 0
  public var fileLockTerminationCount: Int = 0
  public var taskTimeoutTerminationCount: Int = 0
  init() {}
}
public struct SignpostIntervalMetric: @unchecked Sendable {
  public var signpostName: String = ""
  public var signpostCategory: String = ""
  public var totalCount: Int = 0
  public var cpuTime: Measurement<UnitDuration>? = nil
  public var logicalWrites: Measurement<UnitInformationStorage>? = nil
  public var totalHitchTime: Measurement<UnitDuration>? = nil
  public var totalAnimationTime: Measurement<UnitDuration>? = nil
  init() {}
}
public struct StateReportingDomain: Hashable, @unchecked Sendable {
  init() {}
}
public struct SignpostRecord: @unchecked Sendable {
  public var subsystem: String = ""
  public var category: String = ""
  public var name: String = ""
  private var _interval: DateInterval?; public var interval: DateInterval { get { _interval ?? DateInterval() } set { _interval = newValue } }
  init() {}
}
public struct Histogram: @unchecked Sendable {
  init() {}
}
extension Histogram { public struct Bucket: @unchecked Sendable {
  public var count: Int = 0
  init() {}
} }
public struct AverageStatistics: @unchecked Sendable {
  public var count: Int = 0
  public var standardDeviation: Double? = nil
  init() {}
}
open class SignalBars: NSObject, @unchecked Sendable {
  public static func baseUnit() -> SignalBars { _idle(); return SignalBars() }
}
open class HitchTimeRatio: NSObject, @unchecked Sendable {
  public static func baseUnit() -> HitchTimeRatio { _idle(); return HitchTimeRatio() }
}
public struct OSVersion: @unchecked Sendable {
  public var buildNumber: String = ""
  public var number: String = ""
  public var platform: String = ""
  init() {}
}
extension MXMetricManager {
  public static func extendLaunchMeasurement(forTaskID: MXLaunchTaskID) throws { throw _unavailable() }
  public static func finishExtendedLaunchMeasurement(forTaskID: MXLaunchTaskID) throws { throw _unavailable() }
}
public struct MXLaunchTaskID: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
extension MXMetricPayload {
}
extension MXDiagnosticPayload {
}
extension MXMetricManagerSubscriber {
}
open class MXCellularConditionMetric: NSObject, @unchecked Sendable {
}
open class MXUnitSignalBars: NSObject, @unchecked Sendable {
  public static let bars: MXUnitSignalBars = MXUnitSignalBars()
}
open class MXDisplayMetric: NSObject, @unchecked Sendable {
}
open class MXUnitAveragePixelLuminance: NSObject, @unchecked Sendable {
  public static let apl: MXUnitAveragePixelLuminance = MXUnitAveragePixelLuminance()
}
open class MXGPUMetric: NSObject, @unchecked Sendable {
  private var _cumulativeGPUTime: Measurement<UnitDuration>?; open var cumulativeGPUTime: Measurement<UnitDuration> { get { if let it = _cumulativeGPUTime { return it }; let it: Measurement<UnitDuration> = Measurement(value: 0, unit: .baseUnit()); _cumulativeGPUTime = it; return it } set { _cumulativeGPUTime = newValue } }
}
open class MXLocationActivityMetric: NSObject, @unchecked Sendable {
  private var _cumulativeBestAccuracyForNavigationTime: Measurement<UnitDuration>?; open var cumulativeBestAccuracyForNavigationTime: Measurement<UnitDuration> { get { if let it = _cumulativeBestAccuracyForNavigationTime { return it }; let it: Measurement<UnitDuration> = Measurement(value: 0, unit: .baseUnit()); _cumulativeBestAccuracyForNavigationTime = it; return it } set { _cumulativeBestAccuracyForNavigationTime = newValue } }
  private var _cumulativeBestAccuracyTime: Measurement<UnitDuration>?; open var cumulativeBestAccuracyTime: Measurement<UnitDuration> { get { if let it = _cumulativeBestAccuracyTime { return it }; let it: Measurement<UnitDuration> = Measurement(value: 0, unit: .baseUnit()); _cumulativeBestAccuracyTime = it; return it } set { _cumulativeBestAccuracyTime = newValue } }
  private var _cumulativeNearestTenMetersAccuracyTime: Measurement<UnitDuration>?; open var cumulativeNearestTenMetersAccuracyTime: Measurement<UnitDuration> { get { if let it = _cumulativeNearestTenMetersAccuracyTime { return it }; let it: Measurement<UnitDuration> = Measurement(value: 0, unit: .baseUnit()); _cumulativeNearestTenMetersAccuracyTime = it; return it } set { _cumulativeNearestTenMetersAccuracyTime = newValue } }
  private var _cumulativeHundredMetersAccuracyTime: Measurement<UnitDuration>?; open var cumulativeHundredMetersAccuracyTime: Measurement<UnitDuration> { get { if let it = _cumulativeHundredMetersAccuracyTime { return it }; let it: Measurement<UnitDuration> = Measurement(value: 0, unit: .baseUnit()); _cumulativeHundredMetersAccuracyTime = it; return it } set { _cumulativeHundredMetersAccuracyTime = newValue } }
  private var _cumulativeKilometerAccuracyTime: Measurement<UnitDuration>?; open var cumulativeKilometerAccuracyTime: Measurement<UnitDuration> { get { if let it = _cumulativeKilometerAccuracyTime { return it }; let it: Measurement<UnitDuration> = Measurement(value: 0, unit: .baseUnit()); _cumulativeKilometerAccuracyTime = it; return it } set { _cumulativeKilometerAccuracyTime = newValue } }
  private var _cumulativeThreeKilometersAccuracyTime: Measurement<UnitDuration>?; open var cumulativeThreeKilometersAccuracyTime: Measurement<UnitDuration> { get { if let it = _cumulativeThreeKilometersAccuracyTime { return it }; let it: Measurement<UnitDuration> = Measurement(value: 0, unit: .baseUnit()); _cumulativeThreeKilometersAccuracyTime = it; return it } set { _cumulativeThreeKilometersAccuracyTime = newValue } }
}
open class MXAppRunTimeMetric: NSObject, @unchecked Sendable {
  private var _cumulativeForegroundTime: Measurement<UnitDuration>?; open var cumulativeForegroundTime: Measurement<UnitDuration> { get { if let it = _cumulativeForegroundTime { return it }; let it: Measurement<UnitDuration> = Measurement(value: 0, unit: .baseUnit()); _cumulativeForegroundTime = it; return it } set { _cumulativeForegroundTime = newValue } }
  private var _cumulativeBackgroundTime: Measurement<UnitDuration>?; open var cumulativeBackgroundTime: Measurement<UnitDuration> { get { if let it = _cumulativeBackgroundTime { return it }; let it: Measurement<UnitDuration> = Measurement(value: 0, unit: .baseUnit()); _cumulativeBackgroundTime = it; return it } set { _cumulativeBackgroundTime = newValue } }
  private var _cumulativeBackgroundAudioTime: Measurement<UnitDuration>?; open var cumulativeBackgroundAudioTime: Measurement<UnitDuration> { get { if let it = _cumulativeBackgroundAudioTime { return it }; let it: Measurement<UnitDuration> = Measurement(value: 0, unit: .baseUnit()); _cumulativeBackgroundAudioTime = it; return it } set { _cumulativeBackgroundAudioTime = newValue } }
  private var _cumulativeBackgroundLocationTime: Measurement<UnitDuration>?; open var cumulativeBackgroundLocationTime: Measurement<UnitDuration> { get { if let it = _cumulativeBackgroundLocationTime { return it }; let it: Measurement<UnitDuration> = Measurement(value: 0, unit: .baseUnit()); _cumulativeBackgroundLocationTime = it; return it } set { _cumulativeBackgroundLocationTime = newValue } }
}
open class MXForegroundExitData: NSObject, @unchecked Sendable {
  open var cumulativeNormalAppExitCount: Int = 0
  open var cumulativeAbnormalExitCount: Int = 0
  open var cumulativeAppWatchdogExitCount: Int = 0
  open var cumulativeMemoryResourceLimitExitCount: Int = 0
  open var cumulativeBadAccessExitCount: Int = 0
  open var cumulativeIllegalInstructionExitCount: Int = 0
}
open class MXBackgroundExitData: NSObject, @unchecked Sendable {
  open var cumulativeNormalAppExitCount: Int = 0
  open var cumulativeAbnormalExitCount: Int = 0
  open var cumulativeAppWatchdogExitCount: Int = 0
  open var cumulativeCPUResourceLimitExitCount: Int = 0
  open var cumulativeMemoryResourceLimitExitCount: Int = 0
  open var cumulativeMemoryPressureExitCount: Int = 0
  open var cumulativeSuspendedWithLockedFileExitCount: Int = 0
  open var cumulativeBadAccessExitCount: Int = 0
  open var cumulativeIllegalInstructionExitCount: Int = 0
  open var cumulativeBackgroundTaskAssertionTimeoutExitCount: Int = 0
}
open class MXAnimationMetric: NSObject, @unchecked Sendable {
}
open class MXDiskSpaceUsageMetric: NSObject, @unchecked Sendable {
  open var totalBinaryFileCount: Int = 0
  open var totalDataFileCount: Int = 0
  private var _totalBinaryFileSize: Measurement<UnitInformationStorage>?; open var totalBinaryFileSize: Measurement<UnitInformationStorage> { get { if let it = _totalBinaryFileSize { return it }; let it: Measurement<UnitInformationStorage> = Measurement(value: 0, unit: .baseUnit()); _totalBinaryFileSize = it; return it } set { _totalBinaryFileSize = newValue } }
  private var _totalCacheFolderSize: Measurement<UnitInformationStorage>?; open var totalCacheFolderSize: Measurement<UnitInformationStorage> { get { if let it = _totalCacheFolderSize { return it }; let it: Measurement<UnitInformationStorage> = Measurement(value: 0, unit: .baseUnit()); _totalCacheFolderSize = it; return it } set { _totalCacheFolderSize = newValue } }
  private var _totalCloneSize: Measurement<UnitInformationStorage>?; open var totalCloneSize: Measurement<UnitInformationStorage> { get { if let it = _totalCloneSize { return it }; let it: Measurement<UnitInformationStorage> = Measurement(value: 0, unit: .baseUnit()); _totalCloneSize = it; return it } set { _totalCloneSize = newValue } }
  private var _totalDataFileSize: Measurement<UnitInformationStorage>?; open var totalDataFileSize: Measurement<UnitInformationStorage> { get { if let it = _totalDataFileSize { return it }; let it: Measurement<UnitInformationStorage> = Measurement(value: 0, unit: .baseUnit()); _totalDataFileSize = it; return it } set { _totalDataFileSize = newValue } }
  private var _totalDiskSpaceCapacity: Measurement<UnitInformationStorage>?; open var totalDiskSpaceCapacity: Measurement<UnitInformationStorage> { get { if let it = _totalDiskSpaceCapacity { return it }; let it: Measurement<UnitInformationStorage> = Measurement(value: 0, unit: .baseUnit()); _totalDiskSpaceCapacity = it; return it } set { _totalDiskSpaceCapacity = newValue } }
  private var _totalDiskSpaceUsedSize: Measurement<UnitInformationStorage>?; open var totalDiskSpaceUsedSize: Measurement<UnitInformationStorage> { get { if let it = _totalDiskSpaceUsedSize { return it }; let it: Measurement<UnitInformationStorage> = Measurement(value: 0, unit: .baseUnit()); _totalDiskSpaceUsedSize = it; return it } set { _totalDiskSpaceUsedSize = newValue } }
}
open class MXAppLaunchDiagnostic: NSObject, @unchecked Sendable {
  private var _callStackTree: MXCallStackTree?; open var callStackTree: MXCallStackTree { get { if let it = _callStackTree { return it }; let it: MXCallStackTree = MXCallStackTree(); _callStackTree = it; return it } set { _callStackTree = newValue } }
  private var _launchDuration: Measurement<UnitDuration>?; open var launchDuration: Measurement<UnitDuration> { get { if let it = _launchDuration { return it }; let it: Measurement<UnitDuration> = Measurement(value: 0, unit: .baseUnit()); _launchDuration = it; return it } set { _launchDuration = newValue } }
}
open class MXSignpostIntervalData: NSObject, @unchecked Sendable {
  open var cumulativeCPUTime: Measurement<UnitDuration>? = nil
  open var cumulativeLogicalWrites: Measurement<UnitInformationStorage>? = nil
  open var cumulativeHitchTimeRatio: Measurement<Unit>? = nil
}
extension MXCallStackTree {
}
extension MXMetaData {
  public func dictionaryRepresentation() -> [AnyHashable : Any] { _idle(); return [:] }
}
open class MXAverage: NSObject, @unchecked Sendable {
  open var sampleCount: Int = 0
  open var standardDeviation: Double = 0
}
open class MXHistogram: NSObject, @unchecked Sendable {
  private var _bucketEnumerator: NSEnumerator?; open var bucketEnumerator: NSEnumerator { get { _bucketEnumerator ?? _missing() } set { _bucketEnumerator = newValue } }
  open var totalBucketCount: Int = 0
}
open class MXHistogramBucket: NSObject, @unchecked Sendable {
  open var bucketCount: Int = 0
}
extension MXDiagnostic {
}
extension MXMetric {
  public func dictionaryRepresentation() -> [AnyHashable : Any] { _idle(); return [:] }
}
public struct MXError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "MXErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var launchTaskDuplicated: MXError.Code { .launchTaskDuplicated }
  public static var launchTaskInternalFailure: MXError.Code { .launchTaskInternalFailure }
  public static var launchTaskInvalidID: MXError.Code { .launchTaskInvalidID }
  public static var launchTaskMaxCount: MXError.Code { .launchTaskMaxCount }
  public static var launchTaskPastDeadline: MXError.Code { .launchTaskPastDeadline }
  public static var launchTaskUnknown: MXError.Code { .launchTaskUnknown }
}
extension MXError { public enum Code: Int, Sendable {
  case launchTaskDuplicated
  case launchTaskInternalFailure
  case launchTaskInvalidID
  case launchTaskMaxCount
  case launchTaskPastDeadline
  case launchTaskUnknown
} }
open class MXCrashDiagnosticObjectiveCExceptionReason: NSObject, @unchecked Sendable {
  open var arguments: [String] = []
  open var className: String = ""
  open var composedMessage: String = ""
  open var exceptionName: String = ""
  open var exceptionType: String = ""
  open var formatString: String = ""
  open func dictionaryRepresentation() -> [AnyHashable : Any] { _idle(); return [:] }
  open func jsonRepresentation() -> Data { _idle(); return Data() }
}
open class MXSignpostRecord: NSObject, @unchecked Sendable {
  open var beginTimeStamp: Date = Date(timeIntervalSince1970: 0)
  open var category: String = ""
  open var duration: Measurement<UnitDuration>? = nil
  open var endTimeStamp: Date? = nil
  open var isInterval: Bool = false
  open var name: String = ""
  open var subsystem: String = ""
  open func dictionaryRepresentation() -> [AnyHashable : Any] { _idle(); return [:] }
  open func jsonRepresentation() -> Data { _idle(); return Data() }
}
public let MXErrorDomain: String = "MXErrorDomain"
