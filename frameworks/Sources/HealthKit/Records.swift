import Foundation
import FoundationAdditions
#if canImport(FoundationXML)
import FoundationXML
#endif

// Samples that hold more than a number: moods, questionnaires, hearing tests, prescriptions, documents. Each kind keeps what it holds as
// JSON in the store's file.

protocol Kept: HKSample {
  associatedtype Content: Codable
  var content: Content { get }
  static func made(_ content: Content, _ s: Frame) -> HKSample?
}
/// What every sample has.
struct Frame { var type: HKSampleType, start: Date, end: Date, device: HKDevice?, metadata: [String: Any]? }
extension Kept {
  var kept: Data? { try? JSONEncoder().encode(content) }
  static func read(_ data: Data, _ frame: Frame) -> HKSample? { (try? JSONDecoder().decode(Content.self, from: data)).flatMap { made($0, frame) } }
}
/// The class of the samples of each type that isn't a quantity, a category, a correlation, a series or a workout.
let keptClasses: [String: any Kept.Type] = [
  HKObjectType.stateOfMindType().identifier: HKStateOfMind.self, HKScoredAssessmentTypeIdentifier.GAD7.rawValue: HKGAD7Assessment.self, HKScoredAssessmentTypeIdentifier.PHQ9.rawValue: HKPHQ9Assessment.self,
  HKObjectType.audiogramSampleType().identifier: HKAudiogramSample.self, HKObjectType.visionPrescriptionType().identifier: HKVisionPrescription.self, HKDocumentTypeIdentifier.CDA.rawValue: HKCDADocumentSample.self]

struct Amount: Codable {
  var value: Double, unit: String
  init(_ q: HKQuantity) { value = q.value; unit = q.unit.unitString.replacingOccurrences(of: "·", with: "*") }
  var quantity: HKQuantity { HKQuantity(unit: HKUnit(from: unit), doubleValue: value) }
}

// MARK: Types
open class HKStateOfMindType: HKSampleType, @unchecked Sendable {}
open class HKElectrocardiogramType: HKSampleType, @unchecked Sendable {}
open class HKAudiogramSampleType: HKSampleType, @unchecked Sendable {}
open class HKPrescriptionType: HKSampleType, @unchecked Sendable { open override func requiresPerObjectAuthorization() -> Bool { true } }
open class HKMedicationDoseEventType: HKSampleType, @unchecked Sendable {}
open class HKUserAnnotatedMedicationType: HKObjectType, @unchecked Sendable { open override func requiresPerObjectAuthorization() -> Bool { true } }
open class HKClinicalType: HKSampleType, @unchecked Sendable { public init(_ identifier: HKClinicalTypeIdentifier) { super.init(identifier.rawValue) } }
open class HKDocumentType: HKSampleType, @unchecked Sendable { public init(_ identifier: HKDocumentTypeIdentifier) { super.init(identifier.rawValue) } }
open class HKScoredAssessmentType: HKSampleType, @unchecked Sendable { public init(_ identifier: HKScoredAssessmentTypeIdentifier) { super.init(identifier.rawValue) } }
extension HKObjectType {
  public static func electrocardiogramType() -> HKElectrocardiogramType { HKElectrocardiogramType("HKDataTypeIdentifierElectrocardiogram") }
  public static func audiogramSampleType() -> HKAudiogramSampleType { HKAudiogramSampleType("HKDataTypeIdentifierAudiogram") }
  public static func visionPrescriptionType() -> HKPrescriptionType { HKPrescriptionType("HKVisionPrescriptionTypeIdentifier") }
  public static func clinicalType(forIdentifier identifier: HKClinicalTypeIdentifier) -> HKClinicalType? { HKClinicalType(identifier) }
  public static func documentType(forIdentifier identifier: HKDocumentTypeIdentifier) -> HKDocumentType? { HKDocumentType(identifier) }
  public static func scoredAssessmentType(forIdentifier identifier: HKScoredAssessmentTypeIdentifier) -> HKScoredAssessmentType? { HKScoredAssessmentType(identifier) }
  public static func medicationDoseEventType() -> HKMedicationDoseEventType { HKMedicationDoseEventType("HKMedicationDoseEventTypeIdentifierMedicationDoseEvent") }
  public static func stateOfMindType() -> HKStateOfMindType { HKStateOfMindType("HKDataTypeStateOfMind") }
  public static func userAnnotatedMedicationType() -> HKUserAnnotatedMedicationType { HKUserAnnotatedMedicationType("HKUserAnnotatedMedicationTypeIdentifier") }
}

// MARK: State of mind
open class HKStateOfMind: HKSample, Kept, @unchecked Sendable {
  public let kind: Kind, valence: Double, labels: [Label], associations: [Association]
  /// Seven words over the range from -1 to 1. Apple doesn't say where one ends; here all are equally wide.
  open var valenceClassification: ValenceClassification { ValenceClassification(rawValue: min(Int((valence + 1) / 2 * 7), 6) + 1)! }
  public convenience init(date: Date, kind: Kind, valence: Double, labels: [Label], associations: [Association], metadata: [String: Any]? = nil) {
    precondition((-1...1).contains(valence), "valence must be from -1 to 1")
    self.init(Content(kind: kind.rawValue, valence: valence, labels: labels.map(\.rawValue), associations: associations.map(\.rawValue)), date, nil, metadata)
  }
  struct Content: Codable { var kind: Int, valence: Double, labels: [Int], associations: [Int] }
  var content: Content { Content(kind: kind.rawValue, valence: valence, labels: labels.map(\.rawValue), associations: associations.map(\.rawValue)) }
  init(_ c: Content, _ date: Date, _ device: HKDevice?, _ metadata: [String: Any]?) {
    kind = Kind(rawValue: c.kind) ?? .momentaryEmotion; valence = c.valence; labels = c.labels.compactMap(Label.init); associations = c.associations.compactMap(Association.init)
    super.init(HKObjectType.stateOfMindType(), date, date, device, metadata)
  }
  static func made(_ c: Content, _ s: Frame) -> HKSample? { HKStateOfMind(c, s.start, s.device, s.metadata) }
}

// MARK: Questionnaires
open class HKScoredAssessment: HKSample, @unchecked Sendable {
  public let score: Int
  init(_ type: HKScoredAssessmentTypeIdentifier, _ date: Date, _ score: Int, _ device: HKDevice?, _ metadata: [String: Any]?) { self.score = score; super.init(HKScoredAssessmentType(type), date, date, device, metadata) }
}
open class HKGAD7Assessment: HKScoredAssessment, Kept, @unchecked Sendable {
  public let answers: [Answer]
  open var risk: Risk { score >= 15 ? .severe : score >= 10 ? .moderate : score >= 5 ? .mild : .noneToMinimal }
  public convenience init(date: Date, answers: [Answer], metadata: [String: Any]? = nil) { self.init(answers, date, nil, metadata) }
  init(_ answers: [Answer], _ date: Date, _ device: HKDevice?, _ metadata: [String: Any]?) {
    precondition(answers.count == 7, "GAD-7 has 7 answers"); self.answers = answers; super.init(.GAD7, date, answers.reduce(0) { $0 + $1.rawValue }, device, metadata)
  }
  var content: [Int] { answers.map(\.rawValue) }
  static func made(_ c: [Int], _ s: Frame) -> HKSample? { c.count == 7 ? HKGAD7Assessment(c.map { Answer(rawValue: $0) ?? .notAtAll }, s.start, s.device, s.metadata) : nil }
}
open class HKPHQ9Assessment: HKScoredAssessment, Kept, @unchecked Sendable {
  public let answers: [Answer]
  open var risk: Risk { score >= 20 ? .severe : score >= 15 ? .moderatelySevere : score >= 10 ? .moderate : score >= 5 ? .mild : .noneToMinimal }
  public convenience init(date: Date, answers: [Answer], metadata: [String: Any]? = nil) { self.init(answers, date, nil, metadata) }
  init(_ answers: [Answer], _ date: Date, _ device: HKDevice?, _ metadata: [String: Any]?) {
    precondition(answers.count == 9, "PHQ-9 has 9 answers"); self.answers = answers
    super.init(.PHQ9, date, answers.reduce(0) { $0 + ($1 == .preferNotToAnswer ? 0 : $1.rawValue) }, device, metadata)
  }
  var content: [Int] { answers.map(\.rawValue) }
  static func made(_ c: [Int], _ s: Frame) -> HKSample? { c.count == 9 ? HKPHQ9Assessment(c.map { Answer(rawValue: $0) ?? .notAtAll }, s.start, s.device, s.metadata) : nil }
}

// MARK: Hearing
private func wrong(_ what: String) -> NSError { NSError(domain: HKError.errorDomain, code: HKError.Code.errorInvalidArgument.rawValue, userInfo: [NSLocalizedDescriptionKey: what]) }
open class HKAudiogramSensitivityPointClampingRange: NSObject, @unchecked Sendable {
  public let lowerBound: HKQuantity?, upperBound: HKQuantity?
  public init(lowerBound: NSNumber? = nil, upperBound: NSNumber? = nil) throws {
    guard lowerBound != nil || upperBound != nil else { throw wrong("a clamping range needs a bound") }
    if let a = lowerBound?.doubleValue, let b = upperBound?.doubleValue, a >= b { throw wrong("the lower bound must be below the upper one") }
    self.lowerBound = lowerBound.map { HKQuantity(unit: .decibelHearingLevel(), doubleValue: $0.doubleValue) }; self.upperBound = upperBound.map { HKQuantity(unit: .decibelHearingLevel(), doubleValue: $0.doubleValue) }
  }
}
open class HKAudiogramSensitivityTest: NSObject, @unchecked Sendable {
  public let sensitivity: HKQuantity, type: HKAudiogramConductionType, masked: Bool, side: HKAudiogramSensitivityTestSide, clampingRange: HKAudiogramSensitivityPointClampingRange?
  public init(sensitivity: HKQuantity, type: HKAudiogramConductionType, masked: Bool, side: HKAudiogramSensitivityTestSide, clampingRange: HKAudiogramSensitivityPointClampingRange? = nil) throws {
    guard sensitivity.is(compatibleWith: .decibelHearingLevel()) else { throw wrong("a sensitivity is in dBHL") }
    self.sensitivity = sensitivity; self.type = type; self.masked = masked; self.side = side; self.clampingRange = clampingRange
  }
}
open class HKAudiogramSensitivityPoint: NSObject, @unchecked Sendable {
  public let frequency: HKQuantity, tests: [HKAudiogramSensitivityTest]
  open var leftEarSensitivity: HKQuantity? { tests.first { $0.side == .left }?.sensitivity }
  open var rightEarSensitivity: HKQuantity? { tests.first { $0.side == .right }?.sensitivity }
  public convenience init(frequency: HKQuantity, leftEarSensitivity: HKQuantity? = nil, rightEarSensitivity: HKQuantity? = nil) throws {
    try self.init(frequency: frequency, tests: [(leftEarSensitivity, HKAudiogramSensitivityTestSide.left), (rightEarSensitivity, .right)].compactMap { value, side in try value.map { try HKAudiogramSensitivityTest(sensitivity: $0, type: .air, masked: false, side: side) } })
  }
  public init(frequency: HKQuantity, tests: [HKAudiogramSensitivityTest]) throws {
    guard frequency.is(compatibleWith: .hertz()) else { throw wrong("a frequency is in Hz") }
    guard !tests.isEmpty else { throw wrong("a point needs the sensitivity of an ear") }
    self.frequency = frequency; self.tests = tests
  }
}
open class HKAudiogramSample: HKSample, Kept, @unchecked Sendable {
  public let sensitivityPoints: [HKAudiogramSensitivityPoint]
  public init(sensitivityPoints: [HKAudiogramSensitivityPoint], start: Date, end: Date, device: HKDevice?, metadata: [String: Any]? = nil) {
    self.sensitivityPoints = sensitivityPoints; super.init(HKObjectType.audiogramSampleType(), start, end, device, metadata)
  }
  public convenience init(sensitivityPoints: [HKAudiogramSensitivityPoint], start: Date, end: Date, metadata: [String: Any]? = nil) { self.init(sensitivityPoints: sensitivityPoints, start: start, end: end, device: nil, metadata: metadata) }
  struct Content: Codable {
    struct Test: Codable { var value: Double, right: Bool, masked: Bool, low, high: Double? }
    struct Point: Codable { var frequency: Double, tests: [Test] }
    var points: [Point]
  }
  var content: Content {
    let level = HKUnit.decibelHearingLevel()
    return Content(points: sensitivityPoints.map { p in .init(frequency: p.frequency.doubleValue(for: .hertz()), tests: p.tests.map {
      .init(value: $0.sensitivity.doubleValue(for: level), right: $0.side == .right, masked: $0.masked, low: $0.clampingRange?.lowerBound?.doubleValue(for: level), high: $0.clampingRange?.upperBound?.doubleValue(for: level)) }) })
  }
  static func made(_ c: Content, _ s: Frame) -> HKSample? {
    let points = try? c.points.map { p in try HKAudiogramSensitivityPoint(frequency: HKQuantity(unit: .hertz(), doubleValue: p.frequency), tests: p.tests.map { t in
      try HKAudiogramSensitivityTest(sensitivity: HKQuantity(unit: .decibelHearingLevel(), doubleValue: t.value), type: .air, masked: t.masked, side: t.right ? .right : .left,
        clampingRange: t.low == nil && t.high == nil ? nil : HKAudiogramSensitivityPointClampingRange(lowerBound: t.low.map { NSNumber(value: $0) }, upperBound: t.high.map { NSNumber(value: $0) })) }) }
    return points.map { HKAudiogramSample(sensitivityPoints: $0, start: s.start, end: s.end, device: s.device, metadata: s.metadata) }
  }
}

// MARK: Glasses and contact lenses
open class HKVisionPrism: NSObject, @unchecked Sendable {
  public let amount: HKQuantity, angle: HKQuantity, eye: HKVisionEye
  public init(amount: HKQuantity, angle: HKQuantity, eye: HKVisionEye) { self.amount = amount; self.angle = angle; self.eye = eye }
  /// In and out are towards and away from the nose, so they depend on the eye.
  public convenience init(verticalAmount: HKQuantity, verticalBase: HKPrismBase, horizontalAmount: HKQuantity, horizontalBase: HKPrismBase, eye: HKVisionEye) {
    let up = verticalAmount.doubleValue(for: .prismDiopter()) * (verticalBase == .down ? -1 : 1), right = horizontalAmount.doubleValue(for: .prismDiopter()) * ((horizontalBase == .in) == (eye == .right) ? 1 : -1)
    let angle = atan2(up, right); self.init(amount: HKQuantity(unit: .prismDiopter(), doubleValue: hypot(up, right)), angle: HKQuantity(unit: .radianAngle(), doubleValue: angle < 0 ? angle + 2 * .pi : angle), eye: eye)
  }
  private var parts: (up: Double, right: Double) { let a = angle.doubleValue(for: .radianAngle()), n = amount.doubleValue(for: .prismDiopter()); return (n * sin(a), n * cos(a)) }
  open var verticalAmount: HKQuantity { HKQuantity(unit: .prismDiopter(), doubleValue: abs(parts.up)) }
  open var horizontalAmount: HKQuantity { HKQuantity(unit: .prismDiopter(), doubleValue: abs(parts.right)) }
  open var verticalBase: HKPrismBase { abs(parts.up) < 1e-9 ? .none : parts.up > 0 ? .up : .down }
  open var horizontalBase: HKPrismBase { abs(parts.right) < 1e-9 ? .none : (parts.right > 0) == (eye == .right) ? .in : .out }
}
open class HKLensSpecification: NSObject, @unchecked Sendable {
  public let sphere: HKQuantity, cylinder: HKQuantity?, axis: HKQuantity?, addPower: HKQuantity?
  init(_ sphere: HKQuantity, _ cylinder: HKQuantity?, _ axis: HKQuantity?, _ addPower: HKQuantity?) { self.sphere = sphere; self.cylinder = cylinder; self.axis = axis; self.addPower = addPower }
}
open class HKGlassesLensSpecification: HKLensSpecification, @unchecked Sendable {
  public let vertexDistance: HKQuantity?, prism: HKVisionPrism?, farPupillaryDistance: HKQuantity?, nearPupillaryDistance: HKQuantity?
  public init(sphere: HKQuantity, cylinder: HKQuantity? = nil, axis: HKQuantity? = nil, addPower: HKQuantity? = nil, vertexDistance: HKQuantity? = nil, prism: HKVisionPrism? = nil, farPupillaryDistance: HKQuantity? = nil, nearPupillaryDistance: HKQuantity? = nil) {
    self.vertexDistance = vertexDistance; self.prism = prism; self.farPupillaryDistance = farPupillaryDistance; self.nearPupillaryDistance = nearPupillaryDistance; super.init(sphere, cylinder, axis, addPower)
  }
}
open class HKContactsLensSpecification: HKLensSpecification, @unchecked Sendable {
  public let baseCurve: HKQuantity?, diameter: HKQuantity?
  public init(sphere: HKQuantity, cylinder: HKQuantity? = nil, axis: HKQuantity? = nil, addPower: HKQuantity? = nil, baseCurve: HKQuantity? = nil, diameter: HKQuantity? = nil) {
    self.baseCurve = baseCurve; self.diameter = diameter; super.init(sphere, cylinder, axis, addPower)
  }
}
open class HKVisionPrescription: HKSample, Kept, @unchecked Sendable {
  public let prescriptionType: HKVisionPrescriptionType, dateIssued: Date, expirationDate: Date?
  public init(type: HKVisionPrescriptionType, dateIssued: Date, expirationDate: Date? = nil, device: HKDevice? = nil, metadata: [String: Any]? = nil) {
    prescriptionType = type; self.dateIssued = dateIssued; self.expirationDate = expirationDate; super.init(HKObjectType.visionPrescriptionType(), dateIssued, expirationDate ?? .distantFuture, device, metadata)
  }
  /// The amounts of a lens in a fixed order, and its prism.
  struct Lens: Codable { var amounts: [Amount?], prism: [Amount]? = nil, right: Bool? = nil }
  struct Content: Codable { var type: UInt, expires: Date? = nil, brand: String? = nil, left: Lens? = nil, right: Lens? = nil }
  var content: Content { Content(type: prescriptionType.rawValue, expires: expirationDate) }
  static func made(_ c: Content, _ s: Frame) -> HKSample? {
    func glasses(_ l: Lens?) -> HKGlassesLensSpecification? {
      guard let l, l.amounts.count == 7, let sphere = l.amounts[0] else { return nil }
      let a = l.amounts.map { $0?.quantity }, prism = l.prism.flatMap { $0.count == 2 ? HKVisionPrism(amount: $0[0].quantity, angle: $0[1].quantity, eye: l.right == true ? .right : .left) : nil }
      return HKGlassesLensSpecification(sphere: sphere.quantity, cylinder: a[1], axis: a[2], addPower: a[3], vertexDistance: a[4], prism: prism, farPupillaryDistance: a[5], nearPupillaryDistance: a[6])
    }
    func contact(_ l: Lens?) -> HKContactsLensSpecification? {
      guard let l, l.amounts.count == 6, let sphere = l.amounts[0] else { return nil }; let a = l.amounts.map { $0?.quantity }
      return HKContactsLensSpecification(sphere: sphere.quantity, cylinder: a[1], axis: a[2], addPower: a[3], baseCurve: a[4], diameter: a[5])
    }
    if let brand = c.brand { return HKContactsPrescription(rightEyeSpecification: contact(c.right), leftEyeSpecification: contact(c.left), brand: brand, dateIssued: s.start, expirationDate: c.expires, device: s.device, metadata: s.metadata) }
    if c.type == HKVisionPrescriptionType.glasses.rawValue { return HKGlassesPrescription(rightEyeSpecification: glasses(c.right), leftEyeSpecification: glasses(c.left), dateIssued: s.start, expirationDate: c.expires, device: s.device, metadata: s.metadata) }
    return HKVisionPrescription(type: .init(rawValue: c.type) ?? .glasses, dateIssued: s.start, expirationDate: c.expires, device: s.device, metadata: s.metadata)
  }
}
open class HKGlassesPrescription: HKVisionPrescription, @unchecked Sendable {
  public let rightEye: HKGlassesLensSpecification?, leftEye: HKGlassesLensSpecification?
  public init(rightEyeSpecification: HKGlassesLensSpecification?, leftEyeSpecification: HKGlassesLensSpecification?, dateIssued: Date, expirationDate: Date? = nil, device: HKDevice? = nil, metadata: [String: Any]? = nil) {
    rightEye = rightEyeSpecification; leftEye = leftEyeSpecification; super.init(type: .glasses, dateIssued: dateIssued, expirationDate: expirationDate, device: device, metadata: metadata)
  }
  override var content: Content {
    func lens(_ e: HKGlassesLensSpecification?) -> Lens? {
      e.map { Lens(amounts: [$0.sphere, $0.cylinder, $0.axis, $0.addPower, $0.vertexDistance, $0.farPupillaryDistance, $0.nearPupillaryDistance].map { $0.map(Amount.init) }, prism: $0.prism.map { [Amount($0.amount), Amount($0.angle)] }, right: $0.prism.map { $0.eye == .right }) }
    }
    return Content(type: prescriptionType.rawValue, expires: expirationDate, left: lens(leftEye), right: lens(rightEye))
  }
}
open class HKContactsPrescription: HKVisionPrescription, @unchecked Sendable {
  public let rightEye: HKContactsLensSpecification?, leftEye: HKContactsLensSpecification?, brand: String
  public init(rightEyeSpecification: HKContactsLensSpecification?, leftEyeSpecification: HKContactsLensSpecification?, brand: String, dateIssued: Date, expirationDate: Date? = nil, device: HKDevice? = nil, metadata: [String: Any]? = nil) {
    rightEye = rightEyeSpecification; leftEye = leftEyeSpecification; self.brand = brand; super.init(type: .contacts, dateIssued: dateIssued, expirationDate: expirationDate, device: device, metadata: metadata)
  }
  override var content: Content {
    func lens(_ e: HKContactsLensSpecification?) -> Lens? { e.map { Lens(amounts: [$0.sphere, $0.cylinder, $0.axis, $0.addPower, $0.baseCurve, $0.diameter].map { $0.map(Amount.init) }) } }
    return Content(type: prescriptionType.rawValue, expires: expirationDate, brand: brand, left: lens(leftEye), right: lens(rightEye))
  }
}

// MARK: Documents
open class HKDocumentSample: HKSample, @unchecked Sendable { open var documentType: HKDocumentType { sampleType as! HKDocumentType } }
/// The words of the first element at each path. Words of inner elements count for the outer ones too.
private final class Reader: NSObject, XMLParserDelegate {
  var words: [String: String] = [:], isDocument = false; private var path: [String] = [], seen: Set<String> = [], closed: Set<String> = []
  private func paths() -> [String] { path.indices.dropFirst().map { path[1...$0].joined(separator: "/") } }
  func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) { if path.isEmpty { isDocument = name == "ClinicalDocument" }; path.append(name) }
  func parser(_ parser: XMLParser, foundCharacters text: String) { for one in paths() where !closed.contains(one) { words[one, default: ""] += text + " " } }
  func parser(_ parser: XMLParser, didEndElement: String, namespaceURI: String?, qualifiedName: String?) { if let last = paths().last { closed.insert(last) }; path.removeLast() }
}
/// The names come from the document's own XML.
open class HKCDADocument: NSObject, @unchecked Sendable {
  public let documentData: Data?, title: String, patientName: String, authorName: String, custodianName: String
  init?(_ data: Data) {
    let reader = Reader(), parser = XMLParser(data: data); parser.delegate = reader
    guard parser.parse(), reader.isDocument else { return nil }
    func name(_ path: String...) -> String { (reader.words[path.joined(separator: "/")] ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ") }
    documentData = data; title = name("title"); patientName = name("recordTarget", "patientRole", "patient", "name")
    authorName = name("author", "assignedAuthor", "assignedPerson", "name"); custodianName = name("custodian", "assignedCustodian", "representedCustodianOrganization", "name")
  }
}
open class HKCDADocumentSample: HKDocumentSample, Kept, @unchecked Sendable {
  public let document: HKCDADocument?
  init(_ document: HKCDADocument, _ start: Date, _ end: Date, _ device: HKDevice?, _ metadata: [String: Any]?) { self.document = document; super.init(HKDocumentType(.CDA), start, end, device, metadata) }
  public convenience init(data: Data, start: Date, end: Date, metadata: [String: Any]? = nil) throws {
    guard let document = HKCDADocument(data) else { throw wrong("not a clinical document (CDA)") }
    self.init(document, start, end, nil, metadata)
  }
  var content: Data { document?.documentData ?? Data() }
  static func made(_ c: Data, _ s: Frame) -> HKSample? { HKCDADocument(c).map { HKCDADocumentSample($0, s.start, s.end, s.device, s.metadata) } }
}
open class HKDocumentQuery: HKQuery, @unchecked Sendable {
  public let limit: Int, sortDescriptors: [NSSortDescriptor]?, includeDocumentData: Bool
  let handler: (HKDocumentQuery, [HKDocumentSample]?, Bool, (any Error)?) -> Void
  public init(documentType: HKDocumentType, predicate: NSPredicate? = nil, limit: Int, sortDescriptors: [NSSortDescriptor]? = nil, includeDocumentData: Bool, resultsHandler: @escaping (HKDocumentQuery, [HKDocumentSample]?, Bool, (any Error)?) -> Void) {
    self.limit = limit; self.sortDescriptors = sortDescriptors; self.includeDocumentData = includeDocumentData; handler = resultsHandler; super.init([documentType], predicate)
  }
  override func first() { do { handler(self, ordered(try found(), sortDescriptors, limit).compactMap { $0 as? HKDocumentSample }, true, nil) } catch { handler(self, nil, true, error) } }
}

// MARK: What only a watch, a hospital or the Health app writes. An app can't make these, so asking for them finds nothing.
open class HKElectrocardiogram: HKSample, @unchecked Sendable {
  open var classification: Classification { .notSet }
  open var symptomsStatus: SymptomsStatus { .notSet }
  open var averageHeartRate: HKQuantity? { nil }
  open var numberOfVoltageMeasurements: Int { 0 }
  open var samplingFrequency: HKQuantity? { nil }
}
open class HKClinicalRecord: HKSample, @unchecked Sendable {
  open var clinicalType: HKClinicalType { sampleType as! HKClinicalType }
  open var displayName: String { "" }
  open var fhirResource: HKFHIRResource? { nil }
}
open class HKMedicationDoseEvent: HKSample, @unchecked Sendable {
  open var medicationDoseEventType: HKMedicationDoseEventType { sampleType as! HKMedicationDoseEventType }
  open var medicationConceptIdentifier: HKHealthConceptIdentifier { HKHealthConceptIdentifier() }
  open var logStatus: LogStatus { .notInteracted }
  open var scheduleType: ScheduleType { .asNeeded }
  open var doseQuantity: Double? { nil }
  open var scheduledDate: Date? { nil }
  open var scheduledDoseQuantity: Double? { nil }
  open var unit: HKUnit { .count() }
}
/// A query whose answer is always empty.
open class _HKEmptyQuery: HKQuery, @unchecked Sendable {
  let answer: () -> Void
  init(_ types: [HKSampleType], _ predicate: NSPredicate?, _ answer: @escaping () -> Void) { self.answer = answer; super.init(types, predicate) }
  override func first() { answer() }
}
