#!/usr/bin/env python3
# Writes Sources/CreateML/Tables.swift: eight models that differ only in their names and settings.
import os
TREE = [('maxDepth', 'Int', '6')]
REST = [('minLossReduction', 'Double', '0'), ('minChildWeight', 'Double', '0.1'), ('randomSeed', 'Int', '42')]
MANY = TREE + [('maxIterations', 'Int', '10')] + REST
def sub(x): return [('rowSubsample', 'Double', x), ('columnSubsample', 'Double', x)]
BOOST = MANY + [('stepSize', 'Double', '0.3'), ('earlyStoppingRounds', 'Int?', 'nil')] + sub('1.0')
LINE = [('maxIterations', 'Int', '10'), ('l1Penalty', 'Double', '0'), ('l2Penalty', 'Double', '0.01'), ('stepSize', 'Double', '1.0'), ('convergenceThreshold', 'Double', '0.01'), ('featureRescaling', 'Bool', 'true')]
one = '.trees(TreeRules(depth: maxDepth, minGain: minLossReduction, minWeight: minChildWeight, seed: randomSeed))'
forest = '.trees(TreeRules(depth: maxDepth, rounds: maxIterations, minGain: minLossReduction, minWeight: minChildWeight, seed: randomSeed, rows: rowSubsample, columns: columnSubsample, isForest: true))'
boost = '.trees(TreeRules(depth: maxDepth, rounds: maxIterations, minGain: minLossReduction, minWeight: minChildWeight, seed: randomSeed, step: stepSize, patience: earlyStoppingRounds, rows: rowSubsample, columns: columnSubsample))'
KINDS = [('DecisionTree', TREE + REST, one), ('RandomForest', MANY + sub('0.8'), forest), ('BoostedTree', BOOST, boost)]
ALL = [(a + b, s, r) for b in ('Classifier', 'Regressor') for a, s, r in KINDS]
ALL += [('LogisticRegressionClassifier', LINE, '.logistic(l1: l1Penalty, l2: l2Penalty, rounds: maxIterations, rescaling: featureRescaling)'), ('LinearRegressor', LINE, '.line(l1: l1Penalty, l2: l2Penalty, rescaling: featureRescaling)')]
out = ['// Written by scripts/createml-tables.py', 'import CoreML', 'import Foundation', 'import TabularData', '']
for name, settings, recipe in ALL:
    isClassifier = name.endswith('Classifier'); M = 'MLClassifierMetrics' if isClassifier else 'MLRegressorMetrics'; n = 'ML' + name; measure = 'classes' if isClassifier else 'numbers'
    args = ', '.join(f'{a}: {t} = {d}' for a, t, d in settings); take = '; '.join(f'self.{a} = {a}' for a, _, _ in settings)
    first = '' if not isClassifier else ' = .split(strategy: .automatic)'; older = '' if isClassifier else ' = nil'
    out.append(f'''public struct {n}: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {{
  private var trained: Trained
  public var model: MLModel {{ get {{ trained.model }} set {{ trained.model = newValue }} }}
  public var targetColumn: String {{ get {{ trained.target }} set {{ trained.target = newValue }} }}
  public var featureColumns: [String] {{ get {{ trained.features }} set {{ trained.features = newValue }} }}
  public let modelParameters: ModelParameters, trainingMetrics: {M}, validationMetrics: {M}
  private init(_ table: DataFrame, _ target: String, _ names: [String]?, _ parameters: ModelParameters, _ coach: Coach) throws {{
    let (trained, learning, check) = try learn(table, target, names, parameters.checking, parameters.recipe, isClassifier: {str(isClassifier).lower()}, coach); self.trained = trained; modelParameters = parameters; trainingMetrics = trained.{measure}(learning); validationMetrics = check.map(trained.{measure}) ?? {M}()
  }}
  public init(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws {{ try self.init(trainingData, targetColumn, featureColumns, parameters, Coach()) }}
  public init(trainingData: MLDataTable, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws {{ if let error = trainingData.error {{ throw error }}; try self.init(trainingData.frame, targetColumn, featureColumns, parameters, Coach()) }}
  public init(checkpoint: MLCheckpoint) throws {{ trained = try Trained(checkpoint); modelParameters = ModelParameters(validation: .none); trainingMetrics = {M}(); validationMetrics = {M}() }}
  public static var _defaultSessionParameters: MLTrainingSessionParameters {{ MLTrainingSessionParameters() }}
  public static func makeTrainingSession(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLTrainingSession<Self> {{
    try MLTrainingSession(sessionParameters) {{ try Self(trainingData, targetColumn, featureColumns, parameters, $0) }}
  }}
  public static func train(trainingData: DataFrame, targetColumn: String, featureColumns: [String]? = nil, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLJob<Self> {{
    try resume(makeTrainingSession(trainingData: trainingData, targetColumn: targetColumn, featureColumns: featureColumns, parameters: parameters, sessionParameters: sessionParameters))
  }}
  public static func resume(_ session: MLTrainingSession<Self>) throws -> MLJob<Self> {{ try session.job {{ try Self(checkpoint: $0) }} }}
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<Self> {{ try MLTrainingSession(restoring: sessionParameters) }}
  public func predictions(from data: DataFrame) throws -> AnyColumn {{ try trained.column(data) }}
  public func predictions(from data: MLDataTable) throws -> MLUntypedColumn {{ MLUntypedColumn(values: try trained.column(data.frame).map {{ $0.map(MLDataValue.init(any:)) ?? .invalid }}) }}
  public func evaluation(on labeledData: DataFrame) -> {M} {{ trained.{measure}(labeledData) }}
  public func evaluation(on labeledData: MLDataTable) -> {M} {{ trained.{measure}(labeledData.frame) }}
  public func write(to fileURL: URL, metadata: MLModelMetadata? = nil) throws {{ try trained.write(fileURL, metadata) }}
  public func write(toFile path: String, metadata: MLModelMetadata? = nil) throws {{ try write(to: URL(fileURLWithPath: path), metadata: metadata) }}
  public var description: String {{ "{n}\\n\\nParameters\\n\\(modelParameters)\\n\\nPerformance on Training Data\\n\\(trainingMetrics)\\n\\nPerformance on Validation Data\\n\\(validationMetrics)" }}
  public var debugDescription: String {{ description }}
  public var playgroundDescription: Any {{ description }}

  public struct ModelParameters: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {{
    public enum ValidationData: @unchecked Sendable {{ case split(strategy: MLSplitStrategy), table(MLDataTable), dataFrame(DataFrame), none }}
    public var validation: ValidationData, {', '.join(f'{a}: {t}' for a, t, _ in settings)}
    public var validationData: MLDataTable? {{
      get {{ switch validation {{ case .table(let table): table; case .dataFrame(let frame): MLDataTable(frame); case .none: MLDataTable(); case .split: nil }} }}
      set {{ validation = newValue.map {{ $0.size.rows == 0 ? .none : .table($0) }} ?? .split(strategy: .automatic) }}
    }}
    public init(validation: ValidationData{first}, {args}) {{ self.validation = validation; {take} }}
    public init(validationData: MLDataTable?{older}, {args}) {{ validation = .none; {take}; self.validationData = validationData }}
    var checking: Checking {{ switch validation {{ case .split(let how): .split(how); case .table(let table): .frame(table.frame); case .dataFrame(let frame): .frame(frame); case .none: .none }} }}
    var recipe: Recipe {{ {recipe} }}
    public var description: String {{ {' + "\\n" + '.join(f'"{a}: \\({a if not t.endswith("?") else a + ".map(String.init) ?? " + chr(34) + "nil" + chr(34)})"' for a, t, _ in settings)} }}
    public var debugDescription: String {{ description }}
    public var playgroundDescription: Any {{ description }}
  }}
}}
''')
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../Sources/CreateML/Tables.swift'), 'w').write('\n'.join(out))
