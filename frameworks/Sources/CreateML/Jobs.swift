import Combine
import CoreML
import Foundation

// Training while the app goes on: jobs, sessions, checkpoints and progress

public enum MLPhase: String, Sendable, Codable { case initialized, extractingFeatures, training, evaluating, inferencing }

public struct MLTrainingSessionParameters: Sendable {
  public let sessionDirectory: URL?
  public var reportInterval: Int, checkpointInterval: Int, iterations: Int
  public init(sessionDirectory: URL? = nil, reportInterval: Int = 5, checkpointInterval: Int = 10, iterations: Int = 1000) { self.sessionDirectory = sessionDirectory; self.reportInterval = reportInterval; self.checkpointInterval = checkpointInterval; self.iterations = iterations }
}

public struct MLCheckpoint: Hashable, Codable, @unchecked Sendable {
  public var phase: MLPhase = .initialized, iteration = 0, date = Date(), url = URL(fileURLWithPath: "/"), metrics: [MLProgress.Metric: Any] = [:]
  public static func == (a: Self, b: Self) -> Bool { a.url == b.url && a.phase == b.phase && a.iteration == b.iteration && a.date == b.date }
  public func hash(into hasher: inout Hasher) { hasher.combine(url); hasher.combine(iteration) }
  init() {}
  enum CodingKeys: CodingKey { case phase, iteration, date, url, metrics }
  public init(from decoder: any Decoder) throws {
    let box = try decoder.container(keyedBy: CodingKeys.self); phase = try box.decode(MLPhase.self, forKey: .phase); iteration = try box.decode(Int.self, forKey: .iteration); date = try box.decode(Date.self, forKey: .date); url = try box.decode(URL.self, forKey: .url)
    metrics = Dictionary(uniqueKeysWithValues: try box.decode([String: Double].self, forKey: .metrics).compactMap { name, value in MLProgress.Metric(rawValue: name).map { ($0, value) } })
  }
  public func encode(to encoder: any Encoder) throws {
    var box = encoder.container(keyedBy: CodingKeys.self); try box.encode(phase, forKey: .phase); try box.encode(iteration, forKey: .iteration); try box.encode(date, forKey: .date); try box.encode(url, forKey: .url); try box.encode(MLProgress.numbers(metrics), forKey: .metrics)
  }
}

public struct MLProgress: Codable, @unchecked Sendable {
  public enum Metric: String, Sendable, CaseIterable, Codable { case accuracy, contentLoss, loss, maximumError, rootMeanSquaredError, styleLoss, stylizedImageURL, validationAccuracy, validationLoss, validationMaximumError, validationRootMeanSquaredError }
  public var elapsedTime: TimeInterval = 0, phase: MLPhase, itemCount = 0, totalItemCount: Int?, metrics: [Metric: Any] = [:]
  private static func key(_ name: String) -> ProgressUserInfoKey { ProgressUserInfoKey(rawValue: "com.apple.createml." + name) }
  public static let elapsedTimeKey = key("elapsedTime"), phaseKey = key("phase"), itemCountKey = key("itemCount"), totalItemCountKey = key("totalItemCount"), accuracyKey = key("accuracy"), lossKey = key("loss"), validationAccuracyKey = key("validationAccuracy"), validationLossKey = key("validationLoss")
  public static let contentLossKey = key("contentLoss"), styleLossKey = key("styleLoss"), stylizedImageKey = key("stylizedImageURL"), maximumErrorKey = key("maximumError"), rootMeanSquaredErrorKey = key("rootMeanSquaredError"), validationMaximumErrorKey = key("validationMaximumError"), validationRootMeanSquaredErrorKey = key("validationRootMeanSquaredError")
  public init(phase: MLPhase) { self.phase = phase }
  /// nil if it isn't the progress of a training
  public init?(progress: Progress) {
    guard let phase = progress.userInfo[Self.phaseKey] as? MLPhase else { return nil }; self.phase = phase; elapsedTime = progress.userInfo[Self.elapsedTimeKey] as? TimeInterval ?? 0; itemCount = progress.userInfo[Self.itemCountKey] as? Int ?? 0; totalItemCount = progress.userInfo[Self.totalItemCountKey] as? Int
    for metric in Metric.allCases { if let value = progress.userInfo[Self.key(metric.rawValue)] { metrics[metric] = value } }
  }
  func write(_ progress: Progress) {
    progress.setUserInfoObject(phase, forKey: Self.phaseKey); progress.setUserInfoObject(elapsedTime, forKey: Self.elapsedTimeKey); progress.setUserInfoObject(itemCount, forKey: Self.itemCountKey); progress.setUserInfoObject(totalItemCount, forKey: Self.totalItemCountKey)
    for (metric, value) in metrics { progress.setUserInfoObject(value, forKey: Self.key(metric.rawValue)) }
  }
  static func numbers(_ metrics: [Metric: Any]) -> [String: Double] { Dictionary(uniqueKeysWithValues: metrics.compactMap { metric, value in (value as? Double).map { (metric.rawValue, $0) } }) }
  enum CodingKeys: CodingKey { case elapsedTime, phase, itemCount, totalItemCount, metrics }
  public init(from decoder: any Decoder) throws {
    let box = try decoder.container(keyedBy: CodingKeys.self); phase = try box.decode(MLPhase.self, forKey: .phase); elapsedTime = try box.decode(TimeInterval.self, forKey: .elapsedTime); itemCount = try box.decode(Int.self, forKey: .itemCount); totalItemCount = try box.decodeIfPresent(Int.self, forKey: .totalItemCount)
    for (name, value) in try box.decode([String: Double].self, forKey: .metrics) { if let metric = Metric(rawValue: name) { metrics[metric] = value } }
  }
  public func encode(to encoder: any Encoder) throws {
    var box = encoder.container(keyedBy: CodingKeys.self); try box.encode(phase, forKey: .phase); try box.encode(elapsedTime, forKey: .elapsedTime); try box.encode(itemCount, forKey: .itemCount); try box.encodeIfPresent(totalItemCount, forKey: .totalItemCount); try box.encode(Self.numbers(metrics), forKey: .metrics)
  }
}

/// Stands beside a training: passes on how far it is, and stops it when asked to
final class Coach: @unchecked Sendable {
  private let lock = NSLock(); private var stopped = false
  let parameters: MLTrainingSessionParameters?, start = Date()
  var progress: Progress?, phase: (MLPhase) -> Void = { _ in }, saved: (MLCheckpoint) -> Void = { _ in }
  /// Makes the model file of what has been learned so far
  var file: ((Learned) -> [UInt8])?
  init(_ parameters: MLTrainingSessionParameters? = nil) { self.parameters = parameters }
  var isCanceled: Bool { lock.withLock { stopped } }
  func cancel() { lock.withLock { stopped = true } }
  func check() throws { if isCanceled { throw MLCreateError.cancelled } }
  func enter(_ now: MLPhase, of total: Int? = nil) { guard let progress else { return }; phase(now); var all = MLProgress(phase: now); all.elapsedTime = -start.timeIntervalSinceNow; all.totalItemCount = total; all.write(progress); if let total { progress.totalUnitCount = Int64(total) } }
  func report(_ round: Int, _ total: Int, _ metrics: [MLProgress.Metric: Any]) {
    guard let progress, round == total || round % max(parameters?.reportInterval ?? 1, 1) == 0 || round == 1 else { return }
    var all = MLProgress(phase: .training); all.elapsedTime = -start.timeIntervalSinceNow; all.itemCount = round; all.totalItemCount = total; all.metrics = metrics; all.write(progress); progress.completedUnitCount = Int64(min(round, total))
  }
  func keep(_ round: Int, _ learned: Learned, _ metrics: [MLProgress.Metric: Any]) {
    guard let folder = parameters?.sessionDirectory, let file, round % max(parameters?.checkpointInterval ?? 1, 1) == 0 else { return }; save(round, file(learned), metrics, folder)
  }
  func save(_ round: Int, _ data: [UInt8], _ metrics: [MLProgress.Metric: Any], _ folder: URL) {
    var point = MLCheckpoint(); point.phase = .training; point.iteration = round; point.metrics = metrics; point.url = folder.appendingPathComponent("checkpoints").appendingPathComponent("\(round).mlmodel")
    do { try FileManager.default.createDirectory(at: point.url.deletingLastPathComponent(), withIntermediateDirectories: true); try Data(data).write(to: point.url); saved(point) } catch { FileHandle.standardError.write(Data("CreateML: can't save a checkpoint: \(error)\n".utf8)) }
  }
}

/// A training that is under way
public final class MLJob<Result>: NSObject, @unchecked Sendable {
  public let startDate = Date(), progress = Progress(totalUnitCount: 0)
  private let coach: Coach, phases = CurrentValueSubject<MLPhase, Never>(.initialized), points = PassthroughSubject<MLCheckpoint, Never>(), outcome = CurrentValueSubject<Swift.Result<Result, any Error>?, Never>(nil)
  public var phase: AnyPublisher<MLPhase, Never> { phases.eraseToAnyPublisher() }
  public var checkpoints: AnyPublisher<MLCheckpoint, Never> { points.eraseToAnyPublisher() }
  public var result: AnyPublisher<Result, any Error> { outcome.compactMap { $0 }.first().setFailureType(to: (any Error).self).tryMap { try $0.get() }.eraseToAnyPublisher() }
  public var isCanceled: Bool { coach.isCanceled }
  public func cancel() { coach.cancel(); progress.cancel() }
  init(_ parameters: MLTrainingSessionParameters, saved: @escaping (MLCheckpoint) -> Void = { _ in }, _ body: @escaping (Coach) throws -> Result) {
    coach = Coach(parameters); super.init(); coach.progress = progress; let coach = coach; progress.cancellationHandler = { coach.cancel() }
    coach.phase = { [weak self] in self?.phases.send($0) }; coach.saved = { [weak self] in saved($0); self?.points.send($0) }
    nonisolated(unsafe) let body = body
    let thread = Thread { let found = Swift.Result { try body(coach) }; self.points.send(completion: .finished); self.phases.send(completion: .finished); self.outcome.send(found) }
    thread.stackSize = 8 << 20; thread.name = "Create ML"; thread.start()
  }
}

/// What a session has done so far. Its checkpoints are models in the session's folder.
public final class MLTrainingSession<Task>: NSObject, @unchecked Sendable {
  public let parameters: MLTrainingSessionParameters, date: Date
  public private(set) var phase = MLPhase.initialized, iteration = 0, checkpoints: [MLCheckpoint] = []
  /// nil in a session that was read from its folder, because the training data isn't kept there
  let train: ((Coach) throws -> Task)?
  private struct Saved: Codable { var date: Date, phase: MLPhase, iteration: Int, checkpoints: [MLCheckpoint] }
  private static func file(_ folder: URL) -> URL { folder.appendingPathComponent("session.json") }
  init(_ parameters: MLTrainingSessionParameters, _ train: @escaping (Coach) throws -> Task) throws {
    self.parameters = parameters; self.train = train; let saved = parameters.sessionDirectory.flatMap { try? JSONDecoder().decode(Saved.self, from: Data(contentsOf: Self.file($0))) }; date = saved?.date ?? Date(); super.init()
    if let saved { take(saved) } else { try write() }
  }
  init(restoring parameters: MLTrainingSessionParameters) throws {
    guard let folder = parameters.sessionDirectory else { throw MLCreateError.generic(reason: "The session has no folder") }
    guard let saved = try? JSONDecoder().decode(Saved.self, from: Data(contentsOf: Self.file(folder))) else { throw MLCreateError.io(reason: "There is no session in \(folder.path)") }
    self.parameters = parameters; train = nil; date = saved.date; super.init(); take(saved)
  }
  private func take(_ saved: Saved) { phase = saved.phase; iteration = saved.iteration; checkpoints = saved.checkpoints.filter { FileManager.default.fileExists(atPath: $0.url.path) } }
  private func write() throws { guard let folder = parameters.sessionDirectory else { return }; try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); try JSONEncoder().encode(Saved(date: date, phase: phase, iteration: iteration, checkpoints: checkpoints)).write(to: Self.file(folder)) }
  public func removeCheckpoints(_ predicate: (MLCheckpoint) -> Bool) throws { for point in checkpoints where predicate(point) { try? FileManager.default.removeItem(at: point.url) }; checkpoints.removeAll(where: predicate); try write() }
  public func reuseExtractedFeatures(from session: MLTrainingSession<Task>) throws { guard session.phase != .initialized, session.phase != .extractingFeatures else { throw MLCreateError.generic(reason: "The other session hasn't extracted its features yet") } }
  func add(_ point: MLCheckpoint) { checkpoints.removeAll { $0.iteration == point.iteration }; checkpoints.append(point); phase = point.phase; iteration = point.iteration; try? write() }
  /// `restored` makes a result of the newest checkpoint
  func job(_ restored: @escaping (MLCheckpoint) throws -> Task) throws -> MLJob<Task> {
    if let train { return MLJob(parameters, saved: { self.add($0) }, train) }
    guard let last = checkpoints.max(by: { $0.iteration < $1.iteration }) else { throw MLCreateError.generic(reason: "The session has no checkpoint, and its training data isn't kept") }; return MLJob(parameters) { _ in try restored(last) }
  }
}

public enum MLCreateError: Error, LocalizedError, CustomNSError, CustomStringConvertible, CustomDebugStringConvertible {
  case cancelled, incompatibleParameters(parameter: String, originalValue: String, newValue: String), modifiedTrainingData, io(reason: String), type(reason: String), generic(reason: String)
  public static var errorDomain: String { MLCreateErrorDomain }
  public var errorCode: Int { switch self { case .generic: 0; case .io: 1; case .type: 2; case .cancelled: 3; case .incompatibleParameters: 4; case .modifiedTrainingData: 5 } }
  public var description: String {
    switch self {
    case .cancelled: "The training was canceled."
    case .incompatibleParameters(let parameter, let old, let new): "The session was made with \(old) for \(parameter), not \(new)."
    case .modifiedTrainingData: "The training data isn't what the session was made with."
    case .io(let reason), .type(let reason), .generic(let reason): reason
    }
  }
  public var debugDescription: String { description }
  public var errorDescription: String? { description }
  public var failureReason: String? { description }
  public var errorUserInfo: [String: Any] { [NSLocalizedDescriptionKey: description, NSLocalizedFailureReasonErrorKey: description] }
}
public let MLCreateErrorDomain = "com.apple.CreateML"
public func timestampSeed() -> Int { Int(Date().timeIntervalSince1970) }

public struct MLModelMetadata: Sendable {
  public var author: String, shortDescription: String, license: String?, version: String, additional: [String: String]?
  public init(author: String = NSFullUserName(), shortDescription: String = "A model trained using CreateML for use with CoreML.", license: String? = nil, version: String = "1", additional: [String: String]? = nil) { self.author = author; self.shortDescription = shortDescription; self.license = license; self.version = version; self.additional = additional }
}

public enum MLSplitStrategy: Sendable {
  case automatic, fixed(ratio: Double, seed: Int?)
  /// Fewer than 50 examples are all used to learn from; of more than 200, a twentieth is kept back.
  public func resolve(count: Int) -> (ratio: Double, seed: Int) { switch self { case .automatic: (count < 50 ? 0 : count < 200 ? 0.1 : 0.05, 42); case .fixed(let ratio, let seed): (ratio, seed ?? timestampSeed()) } }
}
