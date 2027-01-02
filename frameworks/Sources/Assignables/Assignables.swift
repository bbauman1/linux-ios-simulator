// The names of Apple's Assignables, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import SwiftUI
@_exported import CoreGraphics

func _missing<T>(_ what: String = #function) -> T { fatalError("Assignables: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct AssignableDocument: Hashable, Identifiable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { h.combine(String(describing: self)) }
  public var id: UUID = UUID()
  public var isMultiPageDocument: Bool = false
  public var isPartial: Bool = false
  public var questions: [AssignableDocument.Question] = []
  public var pagesDebugDescription: String = ""
  public var authors: [AnyUserIdentity] = []
  public var pages: [AssignableDocument.Page] = []
  public init(pdfURL: URL, id: String? = nil) throws {  }
  public init(pdfURL: URL, authors: [some UserIdentity], id: String? = nil) throws {  }
  init() {}
  public func appendQuestion(pageID: AssignableDocument.Page.ID, rect: CGRect, maxScore: Double? = nil) -> AssignableDocument.Question.ID { _missing("appendQuestion") }
  public func questions(on: AssignableDocument.Page.ID) -> [AssignableDocument.Question] { [] }
  public func removeQuestion(_ a: AssignableDocument.Question.ID) -> AssignableDocument.Question? { nil }
  public func computeMaxScore(defaultQuestionMaxScore: Double? = nil) -> Double? { nil }
  public func merge(_ a: AssignableDocument) async throws -> Bool { throw _unavailable() }
  public func merge(other: AssignableDocument) throws -> Bool { throw _unavailable() }
  public func assign(to: AnyUserIdentity) throws -> AssignedWorkDocument { throw _unavailable() }
  public func makeAssignedWorkDocument() throws -> AssignedWorkDocument { throw _unavailable() }
  public func makeAssignedWorkDocument(id: String) throws -> AssignedWorkDocument { throw _unavailable() }
}
public enum MergeablePartData: Sendable {
  case data(Data)
  case fileURL(URL)
}
extension AssignableDocument { public enum PartIDs: Sendable {
  public static var all: [MergeablePartsContainerPartID] { [] }
  public static var authors: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
  public static var base: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
  public static var instructionMarkup: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
  public static var questionBoxes: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
} }
extension AssignableDocument { public struct Question: Hashable, Identifiable, @unchecked Sendable {
  public var boxes: [AssignableDocument.QuestionBox] = []
  public var id: UUID = UUID()
  public var maxScore: Double? = nil
  public init(pageID: AssignableDocument.Page.ID, boxes: [AssignableDocument.QuestionBox], maxScore: Double? = nil) { self.boxes = boxes; self.maxScore = maxScore }
  public init(boxes: [AssignableDocument.QuestionBox], maxScore: Double? = nil) { self.boxes = boxes; self.maxScore = maxScore }
  init() {}
} }
extension AssignableDocument.Question { public struct Thumbnail: @unchecked Sendable {
  public var data: AssignableDocument.Question.Thumbnail.Data? = nil
  private var _questionID: AssignableDocument.Question.ID?; public var questionID: AssignableDocument.Question.ID { get { _questionID ?? _missing() } set { _questionID = newValue } }
  init() {}
} }
extension AssignableDocument.Question.Thumbnail { public struct Data: @unchecked Sendable {
  private var _box: AssignableDocument.QuestionBox?; public var box: AssignableDocument.QuestionBox { get { _box ?? AssignableDocument.QuestionBox() } set { _box = newValue } }
  public var image: UIImage = UIImage()
  private var _pageID: AssignableDocument.Page.ID?; public var pageID: AssignableDocument.Page.ID { get { _pageID ?? AssignableDocument.Page.ID() } set { _pageID = newValue } }
  init() {}
} }
extension AssignableDocument { public struct QuestionBox: Hashable, Identifiable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { h.combine(String(describing: self)) }
  public var bounds: CGRect = .zero
  public var id: UUID = UUID()
  public var pageID: AssignableDocument.Page.ID? = nil
  public init(id: AssignableDocument.QuestionBox.ID, pageID: AssignableDocument.Page.ID, bounds: CGRect) { self.pageID = pageID; self.bounds = bounds }
  init() {}
} }
extension AssignableDocument { public enum Error: Swift.Error, Sendable {
  case invalidURL
  case otherDocumentIsNotAVariant
} }
extension AssignableDocument { public enum CorrectMarkType: Sendable, CaseIterable, Identifiable {
  case checkmark
  case numeric
  case star
  case unknown
  public var id: AssignableDocument.CorrectMarkType { .unknown }
} }
extension AssignableDocument { public struct Page: Hashable, @unchecked Sendable {
  public var id: UUID = UUID()
  public var size: CGSize = .zero
  private var _rotation: Measurement<UnitAngle>?; public var rotation: Measurement<UnitAngle> { get { _rotation ?? Measurement(value: 0, unit: .baseUnit()) } set { _rotation = newValue } }
  init() {}
} }
extension AssignableDocument.Page { public struct ID: @unchecked Sendable {
  init() {}
} }
public struct AssignedWorkDocument: Hashable, Identifiable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { h.combine(String(describing: self)) }
  public var id: UUID = UUID()
  public var isMultiPageDocument: Bool = false
  public var isPartial: Bool = false
  public var partIDs: [MergeablePartsContainerPartID] = []
  public var scoreAnnotations: [AssignedWorkDocument.ScoreAnnotation] = []
  public var scorers: [AnyUserIdentity] = []
  public var pagesDebugDescription: String = ""
  private var _assignableDocument: AssignableDocument?; public var assignableDocument: AssignableDocument { get { _assignableDocument ?? AssignableDocument() } set { _assignableDocument = newValue } }
  public var assignees: [AnyUserIdentity] = []
  private var _configuration: (any AssignedWorkDocumentConfiguration)?; public var configuration: any AssignedWorkDocumentConfiguration { get { _configuration ?? _missing() } set { _configuration = newValue } }
  public var pages: [AssignedWorkDocument.Page] = []
  init() {}
  public func merge(_ a: AssignedWorkDocument) async throws -> Bool { throw _unavailable() }
  public func merge(other: AssignedWorkDocument) throws -> Bool { throw _unavailable() }
  public func computeScore() -> Double { 0 }
}
extension AssignedWorkDocument { public enum PartIDs: Sendable {
  public static var all: [MergeablePartsContainerPartID] { [] }
  public static var assignableDocumentAuthors: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
  public static var assignableDocumentBase: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
  public static var assignableDocumentInstructionMarkup: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
  public static var assignableDocumentQuestionBoxes: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
  public static var assignees: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
  public static var scoreAnnotations: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
  public static var scorerMarkup: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
  public static var scorers: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
  public static var takerMarkup: MergeablePartsContainerPartID { MergeablePartsContainerPartID() }
} }
extension AssignedWorkDocument { public enum Error: Swift.Error, Sendable {
  case otherDocumentIsNotAVariant
} }
extension AssignedWorkDocument { public struct ScoreAnnotation: Hashable, Identifiable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { h.combine(String(describing: self)) }
  public var id: UUID = UUID()
  public var kind: AssignedWorkDocument.ScoreAnnotation.Kind = .unknown
  public var location: CGPoint = .zero
  public var pageID: AssignedWorkDocument.Page.ID? = nil
  public init(id: AssignedWorkDocument.ScoreAnnotation.ID, pageID: AssignedWorkDocument.Page.ID? = nil, location: CGPoint, kind: AssignedWorkDocument.ScoreAnnotation.Kind) { self.pageID = pageID; self.location = location; self.kind = kind }
  init() {}
} }
extension AssignedWorkDocument.ScoreAnnotation { public enum Kind: String, Sendable, CaseIterable {
  case bonus
  case correct
  case incorrect
  case unknown
} }
extension AssignedWorkDocument { public struct Page: Hashable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { h.combine(String(describing: self)) }
  public var id: UUID = UUID()
  private var _rotation: Measurement<UnitAngle>?; public var rotation: Measurement<UnitAngle> { get { _rotation ?? Measurement(value: 0, unit: .baseUnit()) } set { _rotation = newValue } }
  init() {}
} }
extension AssignedWorkDocument.Page { public struct ID: @unchecked Sendable {
  init() {}
} }
public protocol Assignable {
  func assign(to: AnyUserIdentity) throws -> AssignedWorkDocument
  func assign(to: some UserIdentity) throws -> AssignedWorkDocument
  func makeAssignedWorkDocument() throws -> AssignedWorkDocument
  func makeAssignedWorkDocument(id: String) throws -> AssignedWorkDocument
}
extension Assignable {
  public func assign(to: AnyUserIdentity) throws -> AssignedWorkDocument { throw _unavailable() }
  public func assign(to: some UserIdentity) throws -> AssignedWorkDocument { throw _unavailable() }
  public func makeAssignedWorkDocument() throws -> AssignedWorkDocument { throw _unavailable() }
  public func makeAssignedWorkDocument(id: String) throws -> AssignedWorkDocument { throw _unavailable() }
}
public protocol AssignableDocumentConfiguration {
  var maxScore: Double? { get }
  var correctScoreMarkType: AssignableDocument.CorrectMarkType { get }
  var pointsPerBonusScoreMark: Double { get }
  var pointsPerCorrectScoreMark: Double { get }
  var pointsPerIncorrectScoreMark: Double { get }
}
extension AssignableDocumentConfiguration {
  public var maxScore: Double? { nil }
  public var correctScoreMarkType: AssignableDocument.CorrectMarkType { .unknown }
  public var pointsPerBonusScoreMark: Double { 0 }
  public var pointsPerCorrectScoreMark: Double { 0 }
  public var pointsPerIncorrectScoreMark: Double { 0 }
}
public protocol AssignedWorkDocumentConfiguration {
  var manualScore: Double? { get }
}
extension AssignedWorkDocumentConfiguration {
  public var manualScore: Double? { nil }
}
public struct AssignableDocumentView: @unchecked Sendable {
  init() {}
}
public struct AssignedWorkDocumentView: @unchecked Sendable {
  init() {}
}
public protocol DocumentElement {
  associatedtype Document
}
public struct BasicDocumentElementID: @unchecked Sendable, Codable {
  init() {}
}
public protocol DocumentElementID {
  associatedtype Element
}
public protocol AssignableDocumentElement {
}
public protocol AssignedWorkDocumentElement {
}
public protocol MergeableDocument {
  var pages: [Self.Page] { get }
  associatedtype Page
  associatedtype Error
}
extension MergeableDocument {
  public var pages: [Self.Page] { [] }
}
public struct MergeablePartsContainerPartID: @unchecked Sendable {
  public var rawValue: String = ""
  public init(_ a: String) {  }
  init() {}
}
public protocol MergeableDocumentPage {
  associatedtype Document
}
public protocol MergeablePartsContainer {
  func merge(other: Self) throws -> Bool
  var isPartial: Bool { get }
  func merge(_ a: Self) async throws -> Bool
}
extension MergeablePartsContainer {
  public func merge(other: Self) throws -> Bool { throw _unavailable() }
  public var isPartial: Bool { false }
  public func merge(_ a: Self) async throws -> Bool { throw _unavailable() }
}
public struct DocumentThumbnail: @unchecked Sendable {
  init() {}
}
public protocol UserIdentity {
  var stringRepresentation: String { get }
  var typeID: String { get }
  @discardableResult func scope<R>(_ a: () throws -> R) rethrows -> R
  @discardableResult func scope<R>(_ a: @escaping () async throws -> R) async rethrows -> R
  func eraseToAnyUserIdentity() -> AnyUserIdentity
}
extension UserIdentity {
  public var stringRepresentation: String { "" }
  public var typeID: String { "" }
  public func eraseToAnyUserIdentity() -> AnyUserIdentity { AnyUserIdentity() }
}
public struct AnonymousUserIdentity: @unchecked Sendable, Codable {
  public var stringRepresentation: String = ""
  public var typeID: String = ""
  public static var typeID: String { "" }
  public init() {  }
}
public struct AnyUserIdentity: Hashable, Codable, @unchecked Sendable {
  public var stringRepresentation: String = ""
  public var typeID: String = ""
  public init<T>(_ a: T) {  }
  init() {}
  @discardableResult public func scope<R>(_ a: () throws -> R) rethrows -> R { _missing("scope") }
  @discardableResult public func scope<R>(_ a: @escaping () async throws -> R) async rethrows -> R { _missing("scope") }
}
extension AnyUserIdentity { public enum Error: Swift.Error, Sendable {
  case cannotDecode
} }
public struct StringUserIdentity: @unchecked Sendable, Codable {
  public var stringRepresentation: String = ""
  public var typeID: String = ""
  public static var typeID: String { "" }
  public var value: String = ""
  public init(value: String) { self.value = value }
  init() {}
}
open class UserIdentityTypeRegistry: NSObject, @unchecked Sendable {
  public static func registerUserIdentityType<UI>(typeID: String, type: UI.Type) {  }
}
public enum UserIdentityFactory: Sendable {
  public static var anonymous: AnonymousUserIdentity { AnonymousUserIdentity() }
  public static func string(_ a: String) -> StringUserIdentity { StringUserIdentity() }
}
