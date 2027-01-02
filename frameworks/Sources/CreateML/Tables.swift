// Written by scripts/createml-tables.py
import CoreML
import Foundation
import TabularData

public struct MLDecisionTreeClassifier: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  private var trained: Trained
  public var model: MLModel { get { trained.model } set { trained.model = newValue } }
  public var targetColumn: String { get { trained.target } set { trained.target = newValue } }
  public var featureColumns: [String] { get { trained.features } set { trained.features = newValue } }
  public let modelParameters: ModelParameters, trainingMetrics: MLClassifierMetrics, validationMetrics: MLClassifierMetrics
  private init(_ table: DataFrame, _ target: String, _ names: [String]?, _ parameters: ModelParameters, _ coach: Coach) throws {
    let (trained, learning, check) = try learn(table, target, names, parameters.checking, parameters.recipe, isClassifier: true, coach); self.trained = trained; modelParameters = parameters; trainingMetrics = trained.classes(learning); validationMetrics = check.map(trained.classes) ?? MLClassifierMetrics()
  }
  public init(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { try self.init(trainingData, targetColumn, featureColumns, parameters, Coach()) }
  public init(trainingData: MLDataTable, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { if let error = trainingData.error { throw error }; try self.init(trainingData.frame, targetColumn, featureColumns, parameters, Coach()) }
  public init(checkpoint: MLCheckpoint) throws { trained = try Trained(checkpoint); modelParameters = ModelParameters(validation: .none); trainingMetrics = MLClassifierMetrics(); validationMetrics = MLClassifierMetrics() }
  public static var _defaultSessionParameters: MLTrainingSessionParameters { MLTrainingSessionParameters() }
  public static func makeTrainingSession(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLTrainingSession<Self> {
    try MLTrainingSession(sessionParameters) { try Self(trainingData, targetColumn, featureColumns, parameters, $0) }
  }
  public static func train(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLJob<Self> {
    try resume(makeTrainingSession(trainingData: trainingData, targetColumn: targetColumn, featureColumns: featureColumns, parameters: parameters, sessionParameters: sessionParameters))
  }
  public static func resume(_ session: MLTrainingSession<Self>) throws -> MLJob<Self> { try session.job { try Self(checkpoint: $0) } }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<Self> { try MLTrainingSession(restoring: sessionParameters) }
  public func predictions(from data: DataFrame) throws -> AnyColumn { try trained.column(data) }
  public func predictions(from data: MLDataTable) throws -> MLUntypedColumn { MLUntypedColumn(values: try trained.column(data.frame).map { $0.map(MLDataValue.init(any:)) ?? .invalid }) }
  public func evaluation(on labeledData: DataFrame) -> MLClassifierMetrics { trained.classes(labeledData) }
  public func evaluation(on labeledData: MLDataTable) -> MLClassifierMetrics { trained.classes(labeledData.frame) }
  public func write(to fileURL: URL, metadata: MLModelMetadata? = nil) throws { try trained.write(fileURL, metadata) }
  public func write(toFile path: String, metadata: MLModelMetadata? = nil) throws { try write(to: URL(fileURLWithPath: path), metadata: metadata) }
  public var description: String { "MLDecisionTreeClassifier\n\nParameters\n\(modelParameters)\n\nPerformance on Training Data\n\(trainingMetrics)\n\nPerformance on Validation Data\n\(validationMetrics)" }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }

  public struct ModelParameters: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
    public enum ValidationData: @unchecked Sendable { case split(strategy: MLSplitStrategy), table(MLDataTable), dataFrame(DataFrame), none }
    public var validation: ValidationData, maxDepth: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int
    public var validationData: MLDataTable? {
      get { switch validation { case .table(let table): table; case .dataFrame(let frame): MLDataTable(frame); case .none: MLDataTable(); case .split: nil } }
      set { validation = newValue.map { $0.size.rows == 0 ? .none : .table($0) } ?? .split(strategy: .automatic) }
    }
    public init(validation: ValidationData = .split(strategy: .automatic), maxDepth: Int = 6, minLossReduction: Double = 0, minChildWeight: Double = 0.1, randomSeed: Int = 42) { self.validation = validation; self.maxDepth = maxDepth; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed }
    public init(validationData: MLDataTable?, maxDepth: Int = 6, minLossReduction: Double = 0, minChildWeight: Double = 0.1, randomSeed: Int = 42) { validation = .none; self.maxDepth = maxDepth; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.validationData = validationData }
    var checking: Checking { switch validation { case .split(let how): .split(how); case .table(let table): .frame(table.frame); case .dataFrame(let frame): .frame(frame); case .none: .none } }
    var recipe: Recipe { .trees(TreeRules(depth: maxDepth, minGain: minLossReduction, minWeight: minChildWeight, seed: randomSeed)) }
    public var description: String { "maxDepth: \(maxDepth)" + "\n" + "minLossReduction: \(minLossReduction)" + "\n" + "minChildWeight: \(minChildWeight)" + "\n" + "randomSeed: \(randomSeed)" }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }
}

public struct MLRandomForestClassifier: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  private var trained: Trained
  public var model: MLModel { get { trained.model } set { trained.model = newValue } }
  public var targetColumn: String { get { trained.target } set { trained.target = newValue } }
  public var featureColumns: [String] { get { trained.features } set { trained.features = newValue } }
  public let modelParameters: ModelParameters, trainingMetrics: MLClassifierMetrics, validationMetrics: MLClassifierMetrics
  private init(_ table: DataFrame, _ target: String, _ names: [String]?, _ parameters: ModelParameters, _ coach: Coach) throws {
    let (trained, learning, check) = try learn(table, target, names, parameters.checking, parameters.recipe, isClassifier: true, coach); self.trained = trained; modelParameters = parameters; trainingMetrics = trained.classes(learning); validationMetrics = check.map(trained.classes) ?? MLClassifierMetrics()
  }
  public init(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { try self.init(trainingData, targetColumn, featureColumns, parameters, Coach()) }
  public init(trainingData: MLDataTable, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { if let error = trainingData.error { throw error }; try self.init(trainingData.frame, targetColumn, featureColumns, parameters, Coach()) }
  public init(checkpoint: MLCheckpoint) throws { trained = try Trained(checkpoint); modelParameters = ModelParameters(validation: .none); trainingMetrics = MLClassifierMetrics(); validationMetrics = MLClassifierMetrics() }
  public static var _defaultSessionParameters: MLTrainingSessionParameters { MLTrainingSessionParameters() }
  public static func makeTrainingSession(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLTrainingSession<Self> {
    try MLTrainingSession(sessionParameters) { try Self(trainingData, targetColumn, featureColumns, parameters, $0) }
  }
  public static func train(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLJob<Self> {
    try resume(makeTrainingSession(trainingData: trainingData, targetColumn: targetColumn, featureColumns: featureColumns, parameters: parameters, sessionParameters: sessionParameters))
  }
  public static func resume(_ session: MLTrainingSession<Self>) throws -> MLJob<Self> { try session.job { try Self(checkpoint: $0) } }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<Self> { try MLTrainingSession(restoring: sessionParameters) }
  public func predictions(from data: DataFrame) throws -> AnyColumn { try trained.column(data) }
  public func predictions(from data: MLDataTable) throws -> MLUntypedColumn { MLUntypedColumn(values: try trained.column(data.frame).map { $0.map(MLDataValue.init(any:)) ?? .invalid }) }
  public func evaluation(on labeledData: DataFrame) -> MLClassifierMetrics { trained.classes(labeledData) }
  public func evaluation(on labeledData: MLDataTable) -> MLClassifierMetrics { trained.classes(labeledData.frame) }
  public func write(to fileURL: URL, metadata: MLModelMetadata? = nil) throws { try trained.write(fileURL, metadata) }
  public func write(toFile path: String, metadata: MLModelMetadata? = nil) throws { try write(to: URL(fileURLWithPath: path), metadata: metadata) }
  public var description: String { "MLRandomForestClassifier\n\nParameters\n\(modelParameters)\n\nPerformance on Training Data\n\(trainingMetrics)\n\nPerformance on Validation Data\n\(validationMetrics)" }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }

  public struct ModelParameters: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
    public enum ValidationData: @unchecked Sendable { case split(strategy: MLSplitStrategy), table(MLDataTable), dataFrame(DataFrame), none }
    public var validation: ValidationData, maxDepth: Int, maxIterations: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int, rowSubsample: Double, columnSubsample: Double
    public var validationData: MLDataTable? {
      get { switch validation { case .table(let table): table; case .dataFrame(let frame): MLDataTable(frame); case .none: MLDataTable(); case .split: nil } }
      set { validation = newValue.map { $0.size.rows == 0 ? .none : .table($0) } ?? .split(strategy: .automatic) }
    }
    public init(validation: ValidationData = .split(strategy: .automatic), maxDepth: Int = 6, maxIterations: Int = 10, minLossReduction: Double = 0, minChildWeight: Double = 0.1, randomSeed: Int = 42, rowSubsample: Double = 0.8, columnSubsample: Double = 0.8) { self.validation = validation; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample }
    public init(validationData: MLDataTable?, maxDepth: Int = 6, maxIterations: Int = 10, minLossReduction: Double = 0, minChildWeight: Double = 0.1, randomSeed: Int = 42, rowSubsample: Double = 0.8, columnSubsample: Double = 0.8) { validation = .none; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample; self.validationData = validationData }
    var checking: Checking { switch validation { case .split(let how): .split(how); case .table(let table): .frame(table.frame); case .dataFrame(let frame): .frame(frame); case .none: .none } }
    var recipe: Recipe { .trees(TreeRules(depth: maxDepth, rounds: maxIterations, minGain: minLossReduction, minWeight: minChildWeight, seed: randomSeed, rows: rowSubsample, columns: columnSubsample, isForest: true)) }
    public var description: String { "maxDepth: \(maxDepth)" + "\n" + "maxIterations: \(maxIterations)" + "\n" + "minLossReduction: \(minLossReduction)" + "\n" + "minChildWeight: \(minChildWeight)" + "\n" + "randomSeed: \(randomSeed)" + "\n" + "rowSubsample: \(rowSubsample)" + "\n" + "columnSubsample: \(columnSubsample)" }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }
}

public struct MLBoostedTreeClassifier: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  private var trained: Trained
  public var model: MLModel { get { trained.model } set { trained.model = newValue } }
  public var targetColumn: String { get { trained.target } set { trained.target = newValue } }
  public var featureColumns: [String] { get { trained.features } set { trained.features = newValue } }
  public let modelParameters: ModelParameters, trainingMetrics: MLClassifierMetrics, validationMetrics: MLClassifierMetrics
  private init(_ table: DataFrame, _ target: String, _ names: [String]?, _ parameters: ModelParameters, _ coach: Coach) throws {
    let (trained, learning, check) = try learn(table, target, names, parameters.checking, parameters.recipe, isClassifier: true, coach); self.trained = trained; modelParameters = parameters; trainingMetrics = trained.classes(learning); validationMetrics = check.map(trained.classes) ?? MLClassifierMetrics()
  }
  public init(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { try self.init(trainingData, targetColumn, featureColumns, parameters, Coach()) }
  public init(trainingData: MLDataTable, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { if let error = trainingData.error { throw error }; try self.init(trainingData.frame, targetColumn, featureColumns, parameters, Coach()) }
  public init(checkpoint: MLCheckpoint) throws { trained = try Trained(checkpoint); modelParameters = ModelParameters(validation: .none); trainingMetrics = MLClassifierMetrics(); validationMetrics = MLClassifierMetrics() }
  public static var _defaultSessionParameters: MLTrainingSessionParameters { MLTrainingSessionParameters() }
  public static func makeTrainingSession(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLTrainingSession<Self> {
    try MLTrainingSession(sessionParameters) { try Self(trainingData, targetColumn, featureColumns, parameters, $0) }
  }
  public static func train(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLJob<Self> {
    try resume(makeTrainingSession(trainingData: trainingData, targetColumn: targetColumn, featureColumns: featureColumns, parameters: parameters, sessionParameters: sessionParameters))
  }
  public static func resume(_ session: MLTrainingSession<Self>) throws -> MLJob<Self> { try session.job { try Self(checkpoint: $0) } }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<Self> { try MLTrainingSession(restoring: sessionParameters) }
  public func predictions(from data: DataFrame) throws -> AnyColumn { try trained.column(data) }
  public func predictions(from data: MLDataTable) throws -> MLUntypedColumn { MLUntypedColumn(values: try trained.column(data.frame).map { $0.map(MLDataValue.init(any:)) ?? .invalid }) }
  public func evaluation(on labeledData: DataFrame) -> MLClassifierMetrics { trained.classes(labeledData) }
  public func evaluation(on labeledData: MLDataTable) -> MLClassifierMetrics { trained.classes(labeledData.frame) }
  public func write(to fileURL: URL, metadata: MLModelMetadata? = nil) throws { try trained.write(fileURL, metadata) }
  public func write(toFile path: String, metadata: MLModelMetadata? = nil) throws { try write(to: URL(fileURLWithPath: path), metadata: metadata) }
  public var description: String { "MLBoostedTreeClassifier\n\nParameters\n\(modelParameters)\n\nPerformance on Training Data\n\(trainingMetrics)\n\nPerformance on Validation Data\n\(validationMetrics)" }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }

  public struct ModelParameters: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
    public enum ValidationData: @unchecked Sendable { case split(strategy: MLSplitStrategy), table(MLDataTable), dataFrame(DataFrame), none }
    public var validation: ValidationData, maxDepth: Int, maxIterations: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int, stepSize: Double, earlyStoppingRounds: Int?, rowSubsample: Double, columnSubsample: Double
    public var validationData: MLDataTable? {
      get { switch validation { case .table(let table): table; case .dataFrame(let frame): MLDataTable(frame); case .none: MLDataTable(); case .split: nil } }
      set { validation = newValue.map { $0.size.rows == 0 ? .none : .table($0) } ?? .split(strategy: .automatic) }
    }
    public init(validation: ValidationData = .split(strategy: .automatic), maxDepth: Int = 6, maxIterations: Int = 10, minLossReduction: Double = 0, minChildWeight: Double = 0.1, randomSeed: Int = 42, stepSize: Double = 0.3, earlyStoppingRounds: Int? = nil, rowSubsample: Double = 1.0, columnSubsample: Double = 1.0) { self.validation = validation; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.stepSize = stepSize; self.earlyStoppingRounds = earlyStoppingRounds; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample }
    public init(validationData: MLDataTable?, maxDepth: Int = 6, maxIterations: Int = 10, minLossReduction: Double = 0, minChildWeight: Double = 0.1, randomSeed: Int = 42, stepSize: Double = 0.3, earlyStoppingRounds: Int? = nil, rowSubsample: Double = 1.0, columnSubsample: Double = 1.0) { validation = .none; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.stepSize = stepSize; self.earlyStoppingRounds = earlyStoppingRounds; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample; self.validationData = validationData }
    var checking: Checking { switch validation { case .split(let how): .split(how); case .table(let table): .frame(table.frame); case .dataFrame(let frame): .frame(frame); case .none: .none } }
    var recipe: Recipe { .trees(TreeRules(depth: maxDepth, rounds: maxIterations, minGain: minLossReduction, minWeight: minChildWeight, seed: randomSeed, step: stepSize, patience: earlyStoppingRounds, rows: rowSubsample, columns: columnSubsample)) }
    public var description: String { "maxDepth: \(maxDepth)" + "\n" + "maxIterations: \(maxIterations)" + "\n" + "minLossReduction: \(minLossReduction)" + "\n" + "minChildWeight: \(minChildWeight)" + "\n" + "randomSeed: \(randomSeed)" + "\n" + "stepSize: \(stepSize)" + "\n" + "earlyStoppingRounds: \(earlyStoppingRounds.map(String.init) ?? "nil")" + "\n" + "rowSubsample: \(rowSubsample)" + "\n" + "columnSubsample: \(columnSubsample)" }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }
}

public struct MLDecisionTreeRegressor: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  private var trained: Trained
  public var model: MLModel { get { trained.model } set { trained.model = newValue } }
  public var targetColumn: String { get { trained.target } set { trained.target = newValue } }
  public var featureColumns: [String] { get { trained.features } set { trained.features = newValue } }
  public let modelParameters: ModelParameters, trainingMetrics: MLRegressorMetrics, validationMetrics: MLRegressorMetrics
  private init(_ table: DataFrame, _ target: String, _ names: [String]?, _ parameters: ModelParameters, _ coach: Coach) throws {
    let (trained, learning, check) = try learn(table, target, names, parameters.checking, parameters.recipe, isClassifier: false, coach); self.trained = trained; modelParameters = parameters; trainingMetrics = trained.numbers(learning); validationMetrics = check.map(trained.numbers) ?? MLRegressorMetrics()
  }
  public init(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { try self.init(trainingData, targetColumn, featureColumns, parameters, Coach()) }
  public init(trainingData: MLDataTable, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { if let error = trainingData.error { throw error }; try self.init(trainingData.frame, targetColumn, featureColumns, parameters, Coach()) }
  public init(checkpoint: MLCheckpoint) throws { trained = try Trained(checkpoint); modelParameters = ModelParameters(validation: .none); trainingMetrics = MLRegressorMetrics(); validationMetrics = MLRegressorMetrics() }
  public static var _defaultSessionParameters: MLTrainingSessionParameters { MLTrainingSessionParameters() }
  public static func makeTrainingSession(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLTrainingSession<Self> {
    try MLTrainingSession(sessionParameters) { try Self(trainingData, targetColumn, featureColumns, parameters, $0) }
  }
  public static func train(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLJob<Self> {
    try resume(makeTrainingSession(trainingData: trainingData, targetColumn: targetColumn, featureColumns: featureColumns, parameters: parameters, sessionParameters: sessionParameters))
  }
  public static func resume(_ session: MLTrainingSession<Self>) throws -> MLJob<Self> { try session.job { try Self(checkpoint: $0) } }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<Self> { try MLTrainingSession(restoring: sessionParameters) }
  public func predictions(from data: DataFrame) throws -> AnyColumn { try trained.column(data) }
  public func predictions(from data: MLDataTable) throws -> MLUntypedColumn { MLUntypedColumn(values: try trained.column(data.frame).map { $0.map(MLDataValue.init(any:)) ?? .invalid }) }
  public func evaluation(on labeledData: DataFrame) -> MLRegressorMetrics { trained.numbers(labeledData) }
  public func evaluation(on labeledData: MLDataTable) -> MLRegressorMetrics { trained.numbers(labeledData.frame) }
  public func write(to fileURL: URL, metadata: MLModelMetadata? = nil) throws { try trained.write(fileURL, metadata) }
  public func write(toFile path: String, metadata: MLModelMetadata? = nil) throws { try write(to: URL(fileURLWithPath: path), metadata: metadata) }
  public var description: String { "MLDecisionTreeRegressor\n\nParameters\n\(modelParameters)\n\nPerformance on Training Data\n\(trainingMetrics)\n\nPerformance on Validation Data\n\(validationMetrics)" }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }

  public struct ModelParameters: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
    public enum ValidationData: @unchecked Sendable { case split(strategy: MLSplitStrategy), table(MLDataTable), dataFrame(DataFrame), none }
    public var validation: ValidationData, maxDepth: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int
    public var validationData: MLDataTable? {
      get { switch validation { case .table(let table): table; case .dataFrame(let frame): MLDataTable(frame); case .none: MLDataTable(); case .split: nil } }
      set { validation = newValue.map { $0.size.rows == 0 ? .none : .table($0) } ?? .split(strategy: .automatic) }
    }
    public init(validation: ValidationData, maxDepth: Int = 6, minLossReduction: Double = 0, minChildWeight: Double = 0.1, randomSeed: Int = 42) { self.validation = validation; self.maxDepth = maxDepth; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed }
    public init(validationData: MLDataTable? = nil, maxDepth: Int = 6, minLossReduction: Double = 0, minChildWeight: Double = 0.1, randomSeed: Int = 42) { validation = .none; self.maxDepth = maxDepth; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.validationData = validationData }
    var checking: Checking { switch validation { case .split(let how): .split(how); case .table(let table): .frame(table.frame); case .dataFrame(let frame): .frame(frame); case .none: .none } }
    var recipe: Recipe { .trees(TreeRules(depth: maxDepth, minGain: minLossReduction, minWeight: minChildWeight, seed: randomSeed)) }
    public var description: String { "maxDepth: \(maxDepth)" + "\n" + "minLossReduction: \(minLossReduction)" + "\n" + "minChildWeight: \(minChildWeight)" + "\n" + "randomSeed: \(randomSeed)" }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }
}

public struct MLRandomForestRegressor: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  private var trained: Trained
  public var model: MLModel { get { trained.model } set { trained.model = newValue } }
  public var targetColumn: String { get { trained.target } set { trained.target = newValue } }
  public var featureColumns: [String] { get { trained.features } set { trained.features = newValue } }
  public let modelParameters: ModelParameters, trainingMetrics: MLRegressorMetrics, validationMetrics: MLRegressorMetrics
  private init(_ table: DataFrame, _ target: String, _ names: [String]?, _ parameters: ModelParameters, _ coach: Coach) throws {
    let (trained, learning, check) = try learn(table, target, names, parameters.checking, parameters.recipe, isClassifier: false, coach); self.trained = trained; modelParameters = parameters; trainingMetrics = trained.numbers(learning); validationMetrics = check.map(trained.numbers) ?? MLRegressorMetrics()
  }
  public init(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { try self.init(trainingData, targetColumn, featureColumns, parameters, Coach()) }
  public init(trainingData: MLDataTable, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { if let error = trainingData.error { throw error }; try self.init(trainingData.frame, targetColumn, featureColumns, parameters, Coach()) }
  public init(checkpoint: MLCheckpoint) throws { trained = try Trained(checkpoint); modelParameters = ModelParameters(validation: .none); trainingMetrics = MLRegressorMetrics(); validationMetrics = MLRegressorMetrics() }
  public static var _defaultSessionParameters: MLTrainingSessionParameters { MLTrainingSessionParameters() }
  public static func makeTrainingSession(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLTrainingSession<Self> {
    try MLTrainingSession(sessionParameters) { try Self(trainingData, targetColumn, featureColumns, parameters, $0) }
  }
  public static func train(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLJob<Self> {
    try resume(makeTrainingSession(trainingData: trainingData, targetColumn: targetColumn, featureColumns: featureColumns, parameters: parameters, sessionParameters: sessionParameters))
  }
  public static func resume(_ session: MLTrainingSession<Self>) throws -> MLJob<Self> { try session.job { try Self(checkpoint: $0) } }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<Self> { try MLTrainingSession(restoring: sessionParameters) }
  public func predictions(from data: DataFrame) throws -> AnyColumn { try trained.column(data) }
  public func predictions(from data: MLDataTable) throws -> MLUntypedColumn { MLUntypedColumn(values: try trained.column(data.frame).map { $0.map(MLDataValue.init(any:)) ?? .invalid }) }
  public func evaluation(on labeledData: DataFrame) -> MLRegressorMetrics { trained.numbers(labeledData) }
  public func evaluation(on labeledData: MLDataTable) -> MLRegressorMetrics { trained.numbers(labeledData.frame) }
  public func write(to fileURL: URL, metadata: MLModelMetadata? = nil) throws { try trained.write(fileURL, metadata) }
  public func write(toFile path: String, metadata: MLModelMetadata? = nil) throws { try write(to: URL(fileURLWithPath: path), metadata: metadata) }
  public var description: String { "MLRandomForestRegressor\n\nParameters\n\(modelParameters)\n\nPerformance on Training Data\n\(trainingMetrics)\n\nPerformance on Validation Data\n\(validationMetrics)" }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }

  public struct ModelParameters: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
    public enum ValidationData: @unchecked Sendable { case split(strategy: MLSplitStrategy), table(MLDataTable), dataFrame(DataFrame), none }
    public var validation: ValidationData, maxDepth: Int, maxIterations: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int, rowSubsample: Double, columnSubsample: Double
    public var validationData: MLDataTable? {
      get { switch validation { case .table(let table): table; case .dataFrame(let frame): MLDataTable(frame); case .none: MLDataTable(); case .split: nil } }
      set { validation = newValue.map { $0.size.rows == 0 ? .none : .table($0) } ?? .split(strategy: .automatic) }
    }
    public init(validation: ValidationData, maxDepth: Int = 6, maxIterations: Int = 10, minLossReduction: Double = 0, minChildWeight: Double = 0.1, randomSeed: Int = 42, rowSubsample: Double = 0.8, columnSubsample: Double = 0.8) { self.validation = validation; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample }
    public init(validationData: MLDataTable? = nil, maxDepth: Int = 6, maxIterations: Int = 10, minLossReduction: Double = 0, minChildWeight: Double = 0.1, randomSeed: Int = 42, rowSubsample: Double = 0.8, columnSubsample: Double = 0.8) { validation = .none; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample; self.validationData = validationData }
    var checking: Checking { switch validation { case .split(let how): .split(how); case .table(let table): .frame(table.frame); case .dataFrame(let frame): .frame(frame); case .none: .none } }
    var recipe: Recipe { .trees(TreeRules(depth: maxDepth, rounds: maxIterations, minGain: minLossReduction, minWeight: minChildWeight, seed: randomSeed, rows: rowSubsample, columns: columnSubsample, isForest: true)) }
    public var description: String { "maxDepth: \(maxDepth)" + "\n" + "maxIterations: \(maxIterations)" + "\n" + "minLossReduction: \(minLossReduction)" + "\n" + "minChildWeight: \(minChildWeight)" + "\n" + "randomSeed: \(randomSeed)" + "\n" + "rowSubsample: \(rowSubsample)" + "\n" + "columnSubsample: \(columnSubsample)" }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }
}

public struct MLBoostedTreeRegressor: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  private var trained: Trained
  public var model: MLModel { get { trained.model } set { trained.model = newValue } }
  public var targetColumn: String { get { trained.target } set { trained.target = newValue } }
  public var featureColumns: [String] { get { trained.features } set { trained.features = newValue } }
  public let modelParameters: ModelParameters, trainingMetrics: MLRegressorMetrics, validationMetrics: MLRegressorMetrics
  private init(_ table: DataFrame, _ target: String, _ names: [String]?, _ parameters: ModelParameters, _ coach: Coach) throws {
    let (trained, learning, check) = try learn(table, target, names, parameters.checking, parameters.recipe, isClassifier: false, coach); self.trained = trained; modelParameters = parameters; trainingMetrics = trained.numbers(learning); validationMetrics = check.map(trained.numbers) ?? MLRegressorMetrics()
  }
  public init(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { try self.init(trainingData, targetColumn, featureColumns, parameters, Coach()) }
  public init(trainingData: MLDataTable, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { if let error = trainingData.error { throw error }; try self.init(trainingData.frame, targetColumn, featureColumns, parameters, Coach()) }
  public init(checkpoint: MLCheckpoint) throws { trained = try Trained(checkpoint); modelParameters = ModelParameters(validation: .none); trainingMetrics = MLRegressorMetrics(); validationMetrics = MLRegressorMetrics() }
  public static var _defaultSessionParameters: MLTrainingSessionParameters { MLTrainingSessionParameters() }
  public static func makeTrainingSession(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLTrainingSession<Self> {
    try MLTrainingSession(sessionParameters) { try Self(trainingData, targetColumn, featureColumns, parameters, $0) }
  }
  public static func train(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLJob<Self> {
    try resume(makeTrainingSession(trainingData: trainingData, targetColumn: targetColumn, featureColumns: featureColumns, parameters: parameters, sessionParameters: sessionParameters))
  }
  public static func resume(_ session: MLTrainingSession<Self>) throws -> MLJob<Self> { try session.job { try Self(checkpoint: $0) } }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<Self> { try MLTrainingSession(restoring: sessionParameters) }
  public func predictions(from data: DataFrame) throws -> AnyColumn { try trained.column(data) }
  public func predictions(from data: MLDataTable) throws -> MLUntypedColumn { MLUntypedColumn(values: try trained.column(data.frame).map { $0.map(MLDataValue.init(any:)) ?? .invalid }) }
  public func evaluation(on labeledData: DataFrame) -> MLRegressorMetrics { trained.numbers(labeledData) }
  public func evaluation(on labeledData: MLDataTable) -> MLRegressorMetrics { trained.numbers(labeledData.frame) }
  public func write(to fileURL: URL, metadata: MLModelMetadata? = nil) throws { try trained.write(fileURL, metadata) }
  public func write(toFile path: String, metadata: MLModelMetadata? = nil) throws { try write(to: URL(fileURLWithPath: path), metadata: metadata) }
  public var description: String { "MLBoostedTreeRegressor\n\nParameters\n\(modelParameters)\n\nPerformance on Training Data\n\(trainingMetrics)\n\nPerformance on Validation Data\n\(validationMetrics)" }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }

  public struct ModelParameters: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
    public enum ValidationData: @unchecked Sendable { case split(strategy: MLSplitStrategy), table(MLDataTable), dataFrame(DataFrame), none }
    public var validation: ValidationData, maxDepth: Int, maxIterations: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int, stepSize: Double, earlyStoppingRounds: Int?, rowSubsample: Double, columnSubsample: Double
    public var validationData: MLDataTable? {
      get { switch validation { case .table(let table): table; case .dataFrame(let frame): MLDataTable(frame); case .none: MLDataTable(); case .split: nil } }
      set { validation = newValue.map { $0.size.rows == 0 ? .none : .table($0) } ?? .split(strategy: .automatic) }
    }
    public init(validation: ValidationData, maxDepth: Int = 6, maxIterations: Int = 10, minLossReduction: Double = 0, minChildWeight: Double = 0.1, randomSeed: Int = 42, stepSize: Double = 0.3, earlyStoppingRounds: Int? = nil, rowSubsample: Double = 1.0, columnSubsample: Double = 1.0) { self.validation = validation; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.stepSize = stepSize; self.earlyStoppingRounds = earlyStoppingRounds; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample }
    public init(validationData: MLDataTable? = nil, maxDepth: Int = 6, maxIterations: Int = 10, minLossReduction: Double = 0, minChildWeight: Double = 0.1, randomSeed: Int = 42, stepSize: Double = 0.3, earlyStoppingRounds: Int? = nil, rowSubsample: Double = 1.0, columnSubsample: Double = 1.0) { validation = .none; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.stepSize = stepSize; self.earlyStoppingRounds = earlyStoppingRounds; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample; self.validationData = validationData }
    var checking: Checking { switch validation { case .split(let how): .split(how); case .table(let table): .frame(table.frame); case .dataFrame(let frame): .frame(frame); case .none: .none } }
    var recipe: Recipe { .trees(TreeRules(depth: maxDepth, rounds: maxIterations, minGain: minLossReduction, minWeight: minChildWeight, seed: randomSeed, step: stepSize, patience: earlyStoppingRounds, rows: rowSubsample, columns: columnSubsample)) }
    public var description: String { "maxDepth: \(maxDepth)" + "\n" + "maxIterations: \(maxIterations)" + "\n" + "minLossReduction: \(minLossReduction)" + "\n" + "minChildWeight: \(minChildWeight)" + "\n" + "randomSeed: \(randomSeed)" + "\n" + "stepSize: \(stepSize)" + "\n" + "earlyStoppingRounds: \(earlyStoppingRounds.map(String.init) ?? "nil")" + "\n" + "rowSubsample: \(rowSubsample)" + "\n" + "columnSubsample: \(columnSubsample)" }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }
}

public struct MLLogisticRegressionClassifier: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  private var trained: Trained
  public var model: MLModel { get { trained.model } set { trained.model = newValue } }
  public var targetColumn: String { get { trained.target } set { trained.target = newValue } }
  public var featureColumns: [String] { get { trained.features } set { trained.features = newValue } }
  public let modelParameters: ModelParameters, trainingMetrics: MLClassifierMetrics, validationMetrics: MLClassifierMetrics
  private init(_ table: DataFrame, _ target: String, _ names: [String]?, _ parameters: ModelParameters, _ coach: Coach) throws {
    let (trained, learning, check) = try learn(table, target, names, parameters.checking, parameters.recipe, isClassifier: true, coach); self.trained = trained; modelParameters = parameters; trainingMetrics = trained.classes(learning); validationMetrics = check.map(trained.classes) ?? MLClassifierMetrics()
  }
  public init(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { try self.init(trainingData, targetColumn, featureColumns, parameters, Coach()) }
  public init(trainingData: MLDataTable, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { if let error = trainingData.error { throw error }; try self.init(trainingData.frame, targetColumn, featureColumns, parameters, Coach()) }
  public init(checkpoint: MLCheckpoint) throws { trained = try Trained(checkpoint); modelParameters = ModelParameters(validation: .none); trainingMetrics = MLClassifierMetrics(); validationMetrics = MLClassifierMetrics() }
  public static var _defaultSessionParameters: MLTrainingSessionParameters { MLTrainingSessionParameters() }
  public static func makeTrainingSession(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLTrainingSession<Self> {
    try MLTrainingSession(sessionParameters) { try Self(trainingData, targetColumn, featureColumns, parameters, $0) }
  }
  public static func train(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLJob<Self> {
    try resume(makeTrainingSession(trainingData: trainingData, targetColumn: targetColumn, featureColumns: featureColumns, parameters: parameters, sessionParameters: sessionParameters))
  }
  public static func resume(_ session: MLTrainingSession<Self>) throws -> MLJob<Self> { try session.job { try Self(checkpoint: $0) } }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<Self> { try MLTrainingSession(restoring: sessionParameters) }
  public func predictions(from data: DataFrame) throws -> AnyColumn { try trained.column(data) }
  public func predictions(from data: MLDataTable) throws -> MLUntypedColumn { MLUntypedColumn(values: try trained.column(data.frame).map { $0.map(MLDataValue.init(any:)) ?? .invalid }) }
  public func evaluation(on labeledData: DataFrame) -> MLClassifierMetrics { trained.classes(labeledData) }
  public func evaluation(on labeledData: MLDataTable) -> MLClassifierMetrics { trained.classes(labeledData.frame) }
  public func write(to fileURL: URL, metadata: MLModelMetadata? = nil) throws { try trained.write(fileURL, metadata) }
  public func write(toFile path: String, metadata: MLModelMetadata? = nil) throws { try write(to: URL(fileURLWithPath: path), metadata: metadata) }
  public var description: String { "MLLogisticRegressionClassifier\n\nParameters\n\(modelParameters)\n\nPerformance on Training Data\n\(trainingMetrics)\n\nPerformance on Validation Data\n\(validationMetrics)" }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }

  public struct ModelParameters: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
    public enum ValidationData: @unchecked Sendable { case split(strategy: MLSplitStrategy), table(MLDataTable), dataFrame(DataFrame), none }
    public var validation: ValidationData, maxIterations: Int, l1Penalty: Double, l2Penalty: Double, stepSize: Double, convergenceThreshold: Double, featureRescaling: Bool
    public var validationData: MLDataTable? {
      get { switch validation { case .table(let table): table; case .dataFrame(let frame): MLDataTable(frame); case .none: MLDataTable(); case .split: nil } }
      set { validation = newValue.map { $0.size.rows == 0 ? .none : .table($0) } ?? .split(strategy: .automatic) }
    }
    public init(validation: ValidationData = .split(strategy: .automatic), maxIterations: Int = 10, l1Penalty: Double = 0, l2Penalty: Double = 0.01, stepSize: Double = 1.0, convergenceThreshold: Double = 0.01, featureRescaling: Bool = true) { self.validation = validation; self.maxIterations = maxIterations; self.l1Penalty = l1Penalty; self.l2Penalty = l2Penalty; self.stepSize = stepSize; self.convergenceThreshold = convergenceThreshold; self.featureRescaling = featureRescaling }
    public init(validationData: MLDataTable?, maxIterations: Int = 10, l1Penalty: Double = 0, l2Penalty: Double = 0.01, stepSize: Double = 1.0, convergenceThreshold: Double = 0.01, featureRescaling: Bool = true) { validation = .none; self.maxIterations = maxIterations; self.l1Penalty = l1Penalty; self.l2Penalty = l2Penalty; self.stepSize = stepSize; self.convergenceThreshold = convergenceThreshold; self.featureRescaling = featureRescaling; self.validationData = validationData }
    var checking: Checking { switch validation { case .split(let how): .split(how); case .table(let table): .frame(table.frame); case .dataFrame(let frame): .frame(frame); case .none: .none } }
    var recipe: Recipe { .logistic(l1: l1Penalty, l2: l2Penalty, rounds: maxIterations, rescaling: featureRescaling) }
    public var description: String { "maxIterations: \(maxIterations)" + "\n" + "l1Penalty: \(l1Penalty)" + "\n" + "l2Penalty: \(l2Penalty)" + "\n" + "stepSize: \(stepSize)" + "\n" + "convergenceThreshold: \(convergenceThreshold)" + "\n" + "featureRescaling: \(featureRescaling)" }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }
}

public struct MLLinearRegressor: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  private var trained: Trained
  public var model: MLModel { get { trained.model } set { trained.model = newValue } }
  public var targetColumn: String { get { trained.target } set { trained.target = newValue } }
  public var featureColumns: [String] { get { trained.features } set { trained.features = newValue } }
  public let modelParameters: ModelParameters, trainingMetrics: MLRegressorMetrics, validationMetrics: MLRegressorMetrics
  private init(_ table: DataFrame, _ target: String, _ names: [String]?, _ parameters: ModelParameters, _ coach: Coach) throws {
    let (trained, learning, check) = try learn(table, target, names, parameters.checking, parameters.recipe, isClassifier: false, coach); self.trained = trained; modelParameters = parameters; trainingMetrics = trained.numbers(learning); validationMetrics = check.map(trained.numbers) ?? MLRegressorMetrics()
  }
  public init(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { try self.init(trainingData, targetColumn, featureColumns, parameters, Coach()) }
  public init(trainingData: MLDataTable, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { if let error = trainingData.error { throw error }; try self.init(trainingData.frame, targetColumn, featureColumns, parameters, Coach()) }
  public init(checkpoint: MLCheckpoint) throws { trained = try Trained(checkpoint); modelParameters = ModelParameters(validation: .none); trainingMetrics = MLRegressorMetrics(); validationMetrics = MLRegressorMetrics() }
  public static var _defaultSessionParameters: MLTrainingSessionParameters { MLTrainingSessionParameters() }
  public static func makeTrainingSession(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLTrainingSession<Self> {
    try MLTrainingSession(sessionParameters) { try Self(trainingData, targetColumn, featureColumns, parameters, $0) }
  }
  public static func train(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLJob<Self> {
    try resume(makeTrainingSession(trainingData: trainingData, targetColumn: targetColumn, featureColumns: featureColumns, parameters: parameters, sessionParameters: sessionParameters))
  }
  public static func resume(_ session: MLTrainingSession<Self>) throws -> MLJob<Self> { try session.job { try Self(checkpoint: $0) } }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<Self> { try MLTrainingSession(restoring: sessionParameters) }
  public func predictions(from data: DataFrame) throws -> AnyColumn { try trained.column(data) }
  public func predictions(from data: MLDataTable) throws -> MLUntypedColumn { MLUntypedColumn(values: try trained.column(data.frame).map { $0.map(MLDataValue.init(any:)) ?? .invalid }) }
  public func evaluation(on labeledData: DataFrame) -> MLRegressorMetrics { trained.numbers(labeledData) }
  public func evaluation(on labeledData: MLDataTable) -> MLRegressorMetrics { trained.numbers(labeledData.frame) }
  public func write(to fileURL: URL, metadata: MLModelMetadata? = nil) throws { try trained.write(fileURL, metadata) }
  public func write(toFile path: String, metadata: MLModelMetadata? = nil) throws { try write(to: URL(fileURLWithPath: path), metadata: metadata) }
  public var description: String { "MLLinearRegressor\n\nParameters\n\(modelParameters)\n\nPerformance on Training Data\n\(trainingMetrics)\n\nPerformance on Validation Data\n\(validationMetrics)" }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }

  public struct ModelParameters: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
    public enum ValidationData: @unchecked Sendable { case split(strategy: MLSplitStrategy), table(MLDataTable), dataFrame(DataFrame), none }
    public var validation: ValidationData, maxIterations: Int, l1Penalty: Double, l2Penalty: Double, stepSize: Double, convergenceThreshold: Double, featureRescaling: Bool
    public var validationData: MLDataTable? {
      get { switch validation { case .table(let table): table; case .dataFrame(let frame): MLDataTable(frame); case .none: MLDataTable(); case .split: nil } }
      set { validation = newValue.map { $0.size.rows == 0 ? .none : .table($0) } ?? .split(strategy: .automatic) }
    }
    public init(validation: ValidationData, maxIterations: Int = 10, l1Penalty: Double = 0, l2Penalty: Double = 0.01, stepSize: Double = 1.0, convergenceThreshold: Double = 0.01, featureRescaling: Bool = true) { self.validation = validation; self.maxIterations = maxIterations; self.l1Penalty = l1Penalty; self.l2Penalty = l2Penalty; self.stepSize = stepSize; self.convergenceThreshold = convergenceThreshold; self.featureRescaling = featureRescaling }
    public init(validationData: MLDataTable? = nil, maxIterations: Int = 10, l1Penalty: Double = 0, l2Penalty: Double = 0.01, stepSize: Double = 1.0, convergenceThreshold: Double = 0.01, featureRescaling: Bool = true) { validation = .none; self.maxIterations = maxIterations; self.l1Penalty = l1Penalty; self.l2Penalty = l2Penalty; self.stepSize = stepSize; self.convergenceThreshold = convergenceThreshold; self.featureRescaling = featureRescaling; self.validationData = validationData }
    var checking: Checking { switch validation { case .split(let how): .split(how); case .table(let table): .frame(table.frame); case .dataFrame(let frame): .frame(frame); case .none: .none } }
    var recipe: Recipe { .line(l1: l1Penalty, l2: l2Penalty, rescaling: featureRescaling) }
    public var description: String { "maxIterations: \(maxIterations)" + "\n" + "l1Penalty: \(l1Penalty)" + "\n" + "l2Penalty: \(l2Penalty)" + "\n" + "stepSize: \(stepSize)" + "\n" + "convergenceThreshold: \(convergenceThreshold)" + "\n" + "featureRescaling: \(featureRescaling)" }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }
}
