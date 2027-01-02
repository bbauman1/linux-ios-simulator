import Foundation
import TabularData

/// How often a classifier is wrong, and which labels it confuses
public struct MLClassifierMetrics: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  public private(set) var classificationError: Double, confusionDataFrame: DataFrame, precisionRecallDataFrame: DataFrame, error: (any Error)?
  public var isValid: Bool { error == nil }
  public var confusion: MLDataTable { MLDataTable(confusionDataFrame) }
  public var precisionRecall: MLDataTable { MLDataTable(precisionRecallDataFrame) }
  public init(classificationError: Double, confusion: MLDataTable, precisionRecall: MLDataTable) { self.classificationError = classificationError; confusionDataFrame = confusion.frame; precisionRecallDataFrame = precisionRecall.frame }
  init() { self.init([], []) }
  init(error: any Error) { self.init(); classificationError = .infinity; self.error = error }
  init(_ real: [String], _ said: [String]) {
    var counts: [[String]: Int] = [:]; for (a, b) in zip(real, said) { counts[[a, b], default: 0] += 1 }
    let wrong = zip(real, said).count { $0 != $1 }, pairs = counts.keys.sorted { $0.lexicographicallyPrecedes($1) }, labels = Set(real + said).sorted()
    classificationError = real.isEmpty ? 0 : Double(wrong) / Double(real.count)
    confusionDataFrame = DataFrame(columns: [Column(name: "True Label", contents: pairs.map { $0[0] }).eraseToAnyColumn(), Column(name: "Predicted", contents: pairs.map { $0[1] }).eraseToAnyColumn(), Column(name: "Count", contents: pairs.map { counts[$0]! }).eraseToAnyColumn()])
    func share(_ label: String, _ among: [String: Int]) -> Double { among[label].map { Double(counts[[label, label]] ?? 0) / Double($0) } ?? .nan }
    let given = Dictionary(said.map { ($0, 1) }, uniquingKeysWith: +), there = Dictionary(real.map { ($0, 1) }, uniquingKeysWith: +)
    precisionRecallDataFrame = DataFrame(columns: [Column(name: "Class", contents: labels).eraseToAnyColumn(), Column(name: "Precision", contents: labels.map { share($0, given) }).eraseToAnyColumn(), Column(name: "Recall", contents: labels.map { share($0, there) }).eraseToAnyColumn()])
  }
  public var description: String {
    if let error { return "The metrics are invalid: \(error)" }
    return "Number of examples: \(confusionDataFrame.rows.reduce(0) { $0 + ($1["Count"] as? Int ?? 0) })\nNumber of classes: \(precisionRecallDataFrame.rows.count)\nAccuracy: \(String(format: "%.2f", (1 - classificationError) * 100))%\n\n\(confusionDataFrame)\n\(precisionRecallDataFrame)"
  }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }
}

/// How far a regressor is off
public struct MLRegressorMetrics: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  public private(set) var maximumError: Double, rootMeanSquaredError: Double, error: (any Error)?
  public var isValid: Bool { error == nil }
  public init(maximumError: Double, rootMeanSquaredError: Double) { self.maximumError = maximumError; self.rootMeanSquaredError = rootMeanSquaredError }
  init() { self.init(maximumError: 0, rootMeanSquaredError: 0) }
  init(error: any Error) { self.init(maximumError: .infinity, rootMeanSquaredError: .infinity); self.error = error }
  init(_ real: [Double], _ said: [Double]) {
    let off = zip(real, said).map { abs($0 - $1) }; self.init(maximumError: off.max() ?? 0, rootMeanSquaredError: off.isEmpty ? 0 : (off.reduce(0) { $0 + $1 * $1 } / Double(off.count)).squareRoot())
  }
  public var description: String { error.map { "The metrics are invalid: \($0)" } ?? "Maximum error: \(maximumError)\nRoot mean squared error: \(rootMeanSquaredError)" }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }
}
