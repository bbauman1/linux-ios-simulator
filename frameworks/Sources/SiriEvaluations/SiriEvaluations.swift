// The names of Apple's SiriEvaluations, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("SiriEvaluations: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public enum SiriService: Sendable {
  public static func run(scenario: SiriScenario) async throws -> SiriScenarioSubject { throw _unavailable() }
}
public struct SiriExpectationEvaluator: @unchecked Sendable {
  public init() {  }
}
public struct SiriScenarioLoader: @unchecked Sendable {
  public var scenarios: [SiriScenario] = []
  private var _stream: (any AsyncSequence<SiriScenario, any Error>)?; public var stream: any AsyncSequence<SiriScenario, any Error> { get { _stream ?? _missing() } set { _stream = newValue } }
  public init(_ a: @escaping () -> SiriScenarioLoader) {  }
  init() {}
}
public enum SiriScenarioLoaderBuilder: Sendable {
  public static func buildArray(_ a: [SiriScenarioLoader]) -> SiriScenarioLoader { SiriScenarioLoader() }
  public static func buildBlock(_ a: SiriScenarioLoader...) -> SiriScenarioLoader { SiriScenarioLoader() }
  public static func buildEither(first: SiriScenarioLoader) -> SiriScenarioLoader { SiriScenarioLoader() }
  public static func buildEither(second: SiriScenarioLoader) -> SiriScenarioLoader { SiriScenarioLoader() }
  public static func buildOptional(_ a: SiriScenarioLoader?) -> SiriScenarioLoader { SiriScenarioLoader() }
}
public struct SiriScenario: @unchecked Sendable, Codable {
  public var turns: [UserTurn] = []
  public var input: String = ""
  public var expected: SiriScenarioSubject.ScenarioReport? = nil
  public init(_ a: @escaping () -> [UserTurn]) {  }
  public init(_ a: @escaping () -> [UserTurn], expectation: @escaping () -> SiriScenarioExpectationBuilder.Component) {  }
  init() {}
}
public enum SiriScenarioBuilder: Sendable {
  public static func buildArray(_ a: [[UserTurn]]) -> [UserTurn] { [] }
  public static func buildBlock(_ a: [UserTurn]...) -> [UserTurn] { [] }
  public static func buildEither(first: [UserTurn]) -> [UserTurn] { [] }
  public static func buildEither(second: [UserTurn]) -> [UserTurn] { [] }
  public static func buildExpression(_ a: UserTurn) -> [UserTurn] { [] }
  public static func buildOptional(_ a: [UserTurn]?) -> [UserTurn] { [] }
}
public enum SiriScenarioExpectationBuilder: Sendable {
  public static func buildArray(_ a: [SiriScenarioExpectationBuilder.Component]) -> SiriScenarioExpectationBuilder.Component { SiriScenarioExpectationBuilder.Component() }
  public static func buildBlock(_ a: SiriScenarioExpectationBuilder.Component...) -> SiriScenarioExpectationBuilder.Component { SiriScenarioExpectationBuilder.Component() }
  public static func buildEither(first: SiriScenarioExpectationBuilder.Component) -> SiriScenarioExpectationBuilder.Component { SiriScenarioExpectationBuilder.Component() }
  public static func buildEither(second: SiriScenarioExpectationBuilder.Component) -> SiriScenarioExpectationBuilder.Component { SiriScenarioExpectationBuilder.Component() }
  public static func buildOptional(_ a: SiriScenarioExpectationBuilder.Component?) -> SiriScenarioExpectationBuilder.Component { SiriScenarioExpectationBuilder.Component() }
}
extension SiriScenarioExpectationBuilder { public struct Component: @unchecked Sendable {
  init() {}
} }
public struct UserTurn: @unchecked Sendable, Codable, Identifiable {
  public var id: UUID = UUID()
  public var utterance: String = ""
  public init(_ a: String) {  }
  public init(_ a: String, _ b: @escaping () -> SiriTurnExpectationBuilder.Component) {  }
  init() {}
}
public enum SiriTurnExpectationBuilder: Sendable {
  public static func buildArray(_ a: [SiriTurnExpectationBuilder.Component]) -> SiriTurnExpectationBuilder.Component { SiriTurnExpectationBuilder.Component() }
  public static func buildBlock(_ a: SiriTurnExpectationBuilder.Component...) -> SiriTurnExpectationBuilder.Component { SiriTurnExpectationBuilder.Component() }
  public static func buildEither(first: SiriTurnExpectationBuilder.Component) -> SiriTurnExpectationBuilder.Component { SiriTurnExpectationBuilder.Component() }
  public static func buildEither(second: SiriTurnExpectationBuilder.Component) -> SiriTurnExpectationBuilder.Component { SiriTurnExpectationBuilder.Component() }
  public static func buildOptional(_ a: SiriTurnExpectationBuilder.Component?) -> SiriTurnExpectationBuilder.Component { SiriTurnExpectationBuilder.Component() }
}
extension SiriTurnExpectationBuilder { public struct Component: @unchecked Sendable {
  init() {}
} }
public struct Calls: @unchecked Sendable, Codable {
  public var ordering: Calls.Ordering = .ordered
  init() {}
}
public enum IntentExpectationBuilder: Sendable {
}
extension Calls { public enum Ordering: String, Sendable, Codable {
  case ordered
  case unordered
  case disallowed
} }
public struct Finds: @unchecked Sendable, Codable {
  init() {}
}
public enum EntityFindExpectationBuilder: Sendable {
}
public struct Loads: @unchecked Sendable, Codable {
  public var enforcement: Loads.Enforcement = .required
  init() {}
}
public enum SkillExpectationBuilder: Sendable {
}
extension Loads { public enum Enforcement: String, Sendable, Codable {
  case required
  case preferred
} }
public struct OnScreen: @unchecked Sendable, Codable {
  init() {}
}
public enum OnScreenEntityExpectationBuilder: Sendable {
}
public struct SiriResponse: @unchecked Sendable, Codable {
  public init(_ a: SiriResponse.Text...) {  }
  init() {}
}
extension SiriResponse { public struct Text: @unchecked Sendable {
  init() {}
  public static func contains(_ a: String, caseSensitive: Bool) -> SiriResponse.Text { SiriResponse.Text() }
} }
public struct SiriScenarioSubject: @unchecked Sendable {
  private var _value: SiriScenarioSubject.ScenarioReport?; public var value: SiriScenarioSubject.ScenarioReport { get { _value ?? SiriScenarioSubject.ScenarioReport() } set { _value = newValue } }
  private var _siriTranscript: SiriTranscript?; public var siriTranscript: SiriTranscript { get { _siriTranscript ?? SiriTranscript() } set { _siriTranscript = newValue } }
  init() {}
}
extension SiriScenarioSubject { public struct ScenarioReport: @unchecked Sendable, Codable {
  init() {}
} }
public struct SiriTranscript: @unchecked Sendable {
  public var turns: [SiriTranscript.Turn] = []
  init() {}
  public func turn(for a: UUID) -> SiriTranscript.Turn? { nil }
}
extension SiriTranscript { public struct Turn: @unchecked Sendable {
  public var id: UUID = UUID()
  init() {}
} }
extension SiriTranscript { public struct IntentInvocation: @unchecked Sendable {
  public var arguments: [String : String] = [:]
  public var outcome: SiriTranscript.IntentInvocation.Outcome = .unknown
  init() {}
} }
extension SiriTranscript.IntentInvocation { public enum Outcome: Sendable {
  case succeeded
  case failed
  case needsInput
  case awaitingConfirmation
  case unknown
  case unreported
  public var ran: Bool { false }
  public var committed: Bool { false }
} }
extension SiriTranscript { public struct Observation: @unchecked Sendable {
  public var timestamp: Date = Date(timeIntervalSince1970: 0)
  init() {}
} }
