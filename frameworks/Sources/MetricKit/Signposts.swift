@_exported import Foundation
import os

// Marks for the daily reports. iOS counts them there and shows them to Instruments; here they go where `os_signpost`'s go.
extension MXMetricManager {
  public class func makeLogHandle(category: String) -> OSLog { OSLog(subsystem: "com.apple.metrickit.log", category: category) }
}
public func mxSignpost(_ type: OSSignpostType, dso: UnsafeRawPointer = #dsohandle, log: OSLog, name: StaticString, signpostID: OSSignpostID = .exclusive,
                       _ format: StaticString = "%{public, signpost:metrics}@", _ arguments: [any CVarArg] = []) {
  os_signpost(type, dso: dso, log: log, name: name, signpostID: signpostID)
}
public func mxSignpostAnimationIntervalBegin(dso: UnsafeRawPointer = #dsohandle, log: OSLog, name: StaticString, signpostID: OSSignpostID = .exclusive,
                                             _ format: StaticString = "isAnimation=YES \n%{public, signpost:metrics}@", _ arguments: [any CVarArg] = []) {
  os_signpost(.begin, dso: dso, log: log, name: name, signpostID: signpostID)
}
