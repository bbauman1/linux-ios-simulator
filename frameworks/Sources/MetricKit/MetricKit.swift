@_exported import Foundation

// iOS delivers these reports about once a day. Here none comes, so the classes are there for apps that wait for them.

public protocol MXMetricManagerSubscriber: NSObjectProtocol {
  func didReceive(_ payloads: [MXMetricPayload])
  func didReceive(_ payloads: [MXDiagnosticPayload])
}
extension MXMetricManagerSubscriber {
  public func didReceive(_ payloads: [MXMetricPayload]) {}
  public func didReceive(_ payloads: [MXDiagnosticPayload]) {}
}
open class MXMetricManager: NSObject, @unchecked Sendable {
  public static let shared = MXMetricManager()
  open var pastPayloads: [MXMetricPayload] { [] }
  open var pastDiagnosticPayloads: [MXDiagnosticPayload] { [] }
  open func add(_ subscriber: any MXMetricManagerSubscriber) {}
  open func remove(_ subscriber: any MXMetricManagerSubscriber) {}
}
open class MXMetaData: NSObject, @unchecked Sendable {
  open var regionFormat: String { "" }
  open var osVersion: String { "" }
  open var deviceType: String { "" }
  open var applicationBuildVersion: String { "" }
  open var platformArchitecture: String { "" }
  open func jsonRepresentation() -> Data { Data("{}".utf8) }
}
open class MXMetric: NSObject, @unchecked Sendable { open func jsonRepresentation() -> Data { Data("{}".utf8) } }
open class MXCPUMetric: MXMetric, @unchecked Sendable { open var cumulativeCPUTime: Measurement<UnitDuration> { Measurement(value: 0, unit: .seconds) } }
open class MXMemoryMetric: MXMetric, @unchecked Sendable { open var peakMemoryUsage: Measurement<UnitInformationStorage> { Measurement(value: 0, unit: .bytes) } }
open class MXDiskIOMetric: MXMetric, @unchecked Sendable { open var cumulativeLogicalWrites: Measurement<UnitInformationStorage> { Measurement(value: 0, unit: .bytes) } }
open class MXAppLaunchMetric: MXMetric, @unchecked Sendable {
  open var histogrammedTimeToFirstDraw: MXHistogram<UnitDuration> { MXHistogram() }
  open var histogrammedOptimizedTimeToFirstDraw: MXHistogram<UnitDuration> { MXHistogram() }
  open var histogrammedApplicationResumeTime: MXHistogram<UnitDuration> { MXHistogram() }
  open var histogrammedExtendedLaunch: MXHistogram<UnitDuration> { MXHistogram() }
}
open class MXAppResponsivenessMetric: MXMetric, @unchecked Sendable { open var histogrammedApplicationHangTime: MXHistogram<UnitDuration> { MXHistogram() } }
open class MXForegroundExitData: NSObject, @unchecked Sendable {
  open var cumulativeNormalAppExitCount: Int { 0 }
  open var cumulativeMemoryResourceLimitExitCount: Int { 0 }
  open var cumulativeBadAccessExitCount: Int { 0 }
  open var cumulativeAbnormalExitCount: Int { 0 }
  open var cumulativeIllegalInstructionExitCount: Int { 0 }
  open var cumulativeAppWatchdogExitCount: Int { 0 }
}
open class MXBackgroundExitData: NSObject, @unchecked Sendable {
  open var cumulativeNormalAppExitCount: Int { 0 }
  open var cumulativeMemoryResourceLimitExitCount: Int { 0 }
  open var cumulativeCPUResourceLimitExitCount: Int { 0 }
  open var cumulativeMemoryPressureExitCount: Int { 0 }
  open var cumulativeBadAccessExitCount: Int { 0 }
  open var cumulativeAbnormalExitCount: Int { 0 }
  open var cumulativeIllegalInstructionExitCount: Int { 0 }
  open var cumulativeAppWatchdogExitCount: Int { 0 }
  open var cumulativeSuspendedWithLockedFileExitCount: Int { 0 }
  open var cumulativeBackgroundTaskAssertionTimeoutExitCount: Int { 0 }
}
open class MXAppExitMetric: MXMetric, @unchecked Sendable {
  open var foregroundExitData: MXForegroundExitData { MXForegroundExitData() }
  open var backgroundExitData: MXBackgroundExitData { MXBackgroundExitData() }
}
open class MXNetworkTransferMetric: MXMetric, @unchecked Sendable {}
open class MXSignpostMetric: MXMetric, @unchecked Sendable {}
open class MXMetricPayload: NSObject, @unchecked Sendable {
  open var latestApplicationVersion: String { "" }
  open var includesMultipleApplicationVersions: Bool { false }
  open var timeStampBegin: Date { .distantPast }
  open var timeStampEnd: Date { .distantPast }
  open var cpuMetrics: MXCPUMetric? { nil }
  open var memoryMetrics: MXMemoryMetric? { nil }
  open var diskIOMetrics: MXDiskIOMetric? { nil }
  open var applicationLaunchMetrics: MXAppLaunchMetric? { nil }
  open var applicationResponsivenessMetrics: MXAppResponsivenessMetric? { nil }
  open var applicationExitMetrics: MXAppExitMetric? { nil }
  open var networkTransferMetrics: MXNetworkTransferMetric? { nil }
  open var signpostMetrics: [MXSignpostMetric]? { nil }
  open var applicationTimeMetrics: MXAppRunTimeMetric? { nil }
  open var gpuMetrics: MXGPUMetric? { nil }
  open var cellularConditionMetrics: MXCellularConditionMetric? { nil }
  open var locationActivityMetrics: MXLocationActivityMetric? { nil }
  open var displayMetrics: MXDisplayMetric? { nil }
  open var animationMetrics: MXAnimationMetric? { nil }
  open var diskSpaceUsageMetrics: MXDiskSpaceUsageMetric? { nil }
  open var metaData: MXMetaData? { nil }
  open func jsonRepresentation() -> Data { Data("{}".utf8) }
  open func dictionaryRepresentation() -> [AnyHashable: Any] { [:] }
}
open class MXCallStackTree: NSObject, @unchecked Sendable { open func jsonRepresentation() -> Data { Data("{}".utf8) } }
open class MXDiagnostic: NSObject, @unchecked Sendable {
  open var metaData: MXMetaData { MXMetaData() }
  open var applicationVersion: String { "" }
  open func jsonRepresentation() -> Data { Data("{}".utf8) }
  open func dictionaryRepresentation() -> [AnyHashable: Any] { [:] }
}
open class MXCrashDiagnostic: MXDiagnostic, @unchecked Sendable {
  open var callStackTree: MXCallStackTree { MXCallStackTree() }
  open var terminationReason: String? { nil }
  open var virtualMemoryRegionInfo: String? { nil }
  open var exceptionType: NSNumber? { nil }
  open var exceptionCode: NSNumber? { nil }
  open var signal: NSNumber? { nil }
}
open class MXHangDiagnostic: MXDiagnostic, @unchecked Sendable {
  open var callStackTree: MXCallStackTree { MXCallStackTree() }
  open var hangDuration: Measurement<UnitDuration> { Measurement(value: 0, unit: .seconds) }
}
open class MXCPUExceptionDiagnostic: MXDiagnostic, @unchecked Sendable {
  open var callStackTree: MXCallStackTree { MXCallStackTree() }
  open var totalCPUTime: Measurement<UnitDuration> { Measurement(value: 0, unit: .seconds) }
  open var totalSampledTime: Measurement<UnitDuration> { Measurement(value: 0, unit: .seconds) }
}
open class MXDiskWriteExceptionDiagnostic: MXDiagnostic, @unchecked Sendable {
  open var callStackTree: MXCallStackTree { MXCallStackTree() }
  open var totalWritesCaused: Measurement<UnitInformationStorage> { Measurement(value: 0, unit: .bytes) }
}
open class MXDiagnosticPayload: NSObject, @unchecked Sendable {
  open var crashDiagnostics: [MXCrashDiagnostic]? { nil }
  open var hangDiagnostics: [MXHangDiagnostic]? { nil }
  open var cpuExceptionDiagnostics: [MXCPUExceptionDiagnostic]? { nil }
  open var diskWriteExceptionDiagnostics: [MXDiskWriteExceptionDiagnostic]? { nil }
  open var appLaunchDiagnostics: [MXAppLaunchDiagnostic]? { nil }
  open var timeStampBegin: Date { .distantPast }
  open var timeStampEnd: Date { .distantPast }
  open func jsonRepresentation() -> Data { Data("{}".utf8) }
  open func dictionaryRepresentation() -> [AnyHashable: Any] { [:] }
}
