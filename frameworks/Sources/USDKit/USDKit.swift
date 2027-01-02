// The names of Apple's USDKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import System
import Metal
import UniformTypeIdentifiers
import Spatial

func _missing<T>(_ what: String = #function) -> T { fatalError("USDKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct USDStage: @unchecked Sendable {
  private var _pseudoRoot: [USDPrim] = []; public var pseudoRoot: USDPrim { get { _pseudoRoot.first ?? USDPrim() } set { _pseudoRoot = [newValue] } }
  public var defaultPrim: USDPrim? { get { nil } set {} }
  public var hasDefaultPrim: Bool = false
  public var descendants: [USDPrim] = []
  public var allDescendants: [USDPrim] = []
  private var _rootLayer: [USDLayer] = []; public var rootLayer: USDLayer { get { _rootLayer.first ?? USDLayer() } set { _rootLayer = [newValue] } }
  private var _editTarget: [USDStage.EditTarget] = []; public var editTarget: USDStage.EditTarget { get { _editTarget.first ?? USDStage.EditTarget() } set { _editTarget = [newValue] } }
  public var timeCodesPerSecond: Double = 0
  public var metersPerUnit: Double = 0
  public var hasAuthoredMetersPerUnit: Bool = false
  private var _upAxis: [USDToken] = []; public var upAxis: USDToken { get { _upAxis.first ?? USDToken() } set { _upAxis = [newValue] } }
  public static var fallbackUpAxis: USDToken { USDToken() }
  public init(displayName: String? = nil, loadingPayloads: USDStage.InitialLoadRule) {  }
  public init(string: String, loadingPayloads: USDStage.InitialLoadRule) throws {  }
  public init(_ a: Data, type: UTType, loadingPayloads: USDStage.InitialLoadRule) throws {  }
  init() {}
  public static func open(rootLayer: USDLayer, sessionLayer: USDLayer? = nil, options: USDStage.OpenOptions) throws -> USDStage { throw _unavailable() }
  public static func open(_ a: FilePath, sessionLayer: USDLayer? = nil, options: USDStage.OpenOptions) throws -> USDStage { throw _unavailable() }
  public static func open(_ a: URL, loadingPayloads: USDStage.InitialLoadRule) throws -> USDStage { throw _unavailable() }
  public func save() throws { throw _unavailable() }
  public func saveSessionLayers() throws { throw _unavailable() }
  public func reload() throws { throw _unavailable() }
  public func prim(at: USDLayer.Path) -> USDPrim { USDPrim() }
  public func object(at: USDLayer.Path) -> USDStage.Object { USDStage.Object() }
  public func property(at: USDLayer.Path) -> USDPrim.Property { USDPrim.Property() }
  public func attribute(at: USDLayer.Path) -> USDPrim.Attribute { USDPrim.Attribute() }
  public func relationship(at: USDLayer.Path) -> USDPrim.Relationship { USDPrim.Relationship() }
  public func definePrim(at: USDLayer.Path, type: USDToken) -> USDPrim { USDPrim() }
  public func overridePrim(at: USDLayer.Path) -> USDPrim { USDPrim() }
  public func removePrim(at: USDLayer.Path) -> Bool { false }
  public func descendants(where a: USDPrim.Predicate) -> [USDPrim] { [] }
  public func muteLayer(_ a: String) {  }
  public func unmuteLayer(_ a: String) {  }
  public func isLayerMuted(_ a: String) -> Bool { false }
  @discardableResult public func addObserver<Notice>(for a: Notice.Type, using: @escaping (Notice) -> Void) -> USDStage.ObservationToken { USDStage.ObservationToken() }
  public func exportPackage(to: URL, options: USDStage.ExportOptions) throws { throw _unavailable() }
  public func exportPackage(to: FilePath, options: USDStage.ExportOptions) throws { throw _unavailable() }
  public func exportFlattened(to: URL) throws { throw _unavailable() }
  public func exportFlattened(to: FilePath) throws { throw _unavailable() }
  public func exportPackage(options: USDStage.ExportOptions) throws -> Data { throw _unavailable() }
}
extension USDStage { public struct OpenOptions: @unchecked Sendable {
  private var _which = ""
  public static var createNew: USDStage.OpenOptions { var it = OpenOptions(); it._which = "createNew"; return it }
  init() {}
  public static func loadRule(_ a: USDStage.InitialLoadRule) -> USDStage.OpenOptions { USDStage.OpenOptions() }
} }
extension USDStage { public enum InitialLoadRule: Sendable {
  case all
  case none
} }
extension USDStage { public struct Object: @unchecked Sendable {
  public var isValid: Bool = false
  private var _name: [USDToken] = []; public var name: USDToken { get { _name.first ?? USDToken() } set { _name = [newValue] } }
  private var _path: [USDLayer.Path] = []; public var path: USDLayer.Path { get { _path.first ?? USDLayer.Path() } set { _path = [newValue] } }
  private var _prim: [USDPrim] = []; public var prim: USDPrim { get { _prim.first ?? USDPrim() } set { _prim = [newValue] } }
  private var _primPath: [USDLayer.Path] = []; public var primPath: USDLayer.Path { get { _primPath.first ?? USDLayer.Path() } set { _primPath = [newValue] } }
  private var _stage: [USDStage] = []; public var stage: USDStage { get { _stage.first ?? USDStage() } set { _stage = [newValue] } }
  public init() {  }
  public init(_ a: USDPrim) {  }
  public init(_ a: USDPrim.Attribute) {  }
  public init(_ a: USDPrim.Relationship) {  }
  public init(_ a: USDPrim.Property) {  }
} }
extension USDStage.Object { public protocol MetadataCollection {
  var allAuthoredMetadata: Dictionary<USDToken, USDValue> { get }
  var allMetadata: Dictionary<USDToken, USDValue> { get }
  var assetInfo: Dictionary<String, USDValue> { get }
  var customData: Dictionary<String, USDValue> { get }
  var displayName: String { get }
  var documentation: String { get }
  var hasAssetInfo: Bool { get }
  var hasAuthoredAssetInfo: Bool { get }
  var hasAuthoredCustomData: Bool { get }
  var hasAuthoredDisplayName: Bool { get }
  var hasAuthoredDocumentation: Bool { get }
  var hasAuthoredHidden: Bool { get }
  var hasCustomData: Bool { get }
  var isHidden: Bool { get }
  func assetInfoByKey(_ a: USDToken) -> USDValue?
  func clearAssetInfo()
  func clearAssetInfoByKey(_ a: USDToken)
  func clearCustomData()
  func clearCustomDataByKey(_ a: USDToken)
  func clearDisplayName()
  func clearDocumentation()
  func clearHidden()
  func clearMetadata(_ a: USDToken) throws
  func clearMetadata(_ a: USDToken, keyPath: USDToken) throws
  func customDataByKey(_ a: USDToken) -> USDValue?
  func hasAssetInfoByKey(_ a: USDToken) -> Bool
  func hasAuthoredAssetInfoByKey(_ a: USDToken) -> Bool
  func hasAuthoredCustomDataByKey(_ a: USDToken) -> Bool
  func hasAuthoredMetadata(_ a: USDToken) -> Bool
  func hasAuthoredMetadata(_ a: USDToken, keyPath: USDToken) -> Bool
  func hasCustomDataByKey(_ a: USDToken) -> Bool
  func hasMetadata(_ a: USDToken) -> Bool
  func hasMetadata(_ a: USDToken, keyPath: USDToken) -> Bool
  func metadata(_ a: USDToken) -> UInt?
  func metadata<T>(_ a: USDToken) -> T?
  func metadata(_ a: USDToken) -> Int?
  func metadata(_ a: USDToken, keyPath: USDToken) -> UInt?
  func metadata<T>(_ a: USDToken, keyPath: USDToken) -> T?
  func metadata(_ a: USDToken, keyPath: USDToken) -> Int?
  func setAssetInfoByKey(_ a: USDToken, value: USDValue)
  func setCustomDataByKey(_ a: USDToken, value: USDValue)
  func setMetadata(_ a: USDToken, keyPath: USDToken, value: UInt) throws
  func setMetadata<T>(_ a: USDToken, keyPath: USDToken, value: T) throws
  func setMetadata(_ a: USDToken, keyPath: USDToken, value: Int) throws
  func setMetadata(_ a: USDToken, value: Int) throws
  func setMetadata(_ a: USDToken, value: UInt) throws
  func setMetadata<T>(_ a: USDToken, value: T) throws
} }
extension USDStage.Object.MetadataCollection {
  public var displayName: String { "" }
  public var documentation: String { "" }
  public var hasAssetInfo: Bool { false }
  public var hasAuthoredAssetInfo: Bool { false }
  public var hasAuthoredCustomData: Bool { false }
  public var hasAuthoredDisplayName: Bool { false }
  public var hasAuthoredDocumentation: Bool { false }
  public var hasAuthoredHidden: Bool { false }
  public var hasCustomData: Bool { false }
  public var isHidden: Bool { false }
  public func assetInfoByKey(_ a: USDToken) -> USDValue? { nil }
  public func clearAssetInfo() {  }
  public func clearAssetInfoByKey(_ a: USDToken) {  }
  public func clearCustomData() {  }
  public func clearCustomDataByKey(_ a: USDToken) {  }
  public func clearDisplayName() {  }
  public func clearDocumentation() {  }
  public func clearHidden() {  }
  public func clearMetadata(_ a: USDToken) throws { throw _unavailable() }
  public func clearMetadata(_ a: USDToken, keyPath: USDToken) throws { throw _unavailable() }
  public func customDataByKey(_ a: USDToken) -> USDValue? { nil }
  public func hasAssetInfoByKey(_ a: USDToken) -> Bool { false }
  public func hasAuthoredAssetInfoByKey(_ a: USDToken) -> Bool { false }
  public func hasAuthoredCustomDataByKey(_ a: USDToken) -> Bool { false }
  public func hasAuthoredMetadata(_ a: USDToken) -> Bool { false }
  public func hasAuthoredMetadata(_ a: USDToken, keyPath: USDToken) -> Bool { false }
  public func hasCustomDataByKey(_ a: USDToken) -> Bool { false }
  public func hasMetadata(_ a: USDToken) -> Bool { false }
  public func hasMetadata(_ a: USDToken, keyPath: USDToken) -> Bool { false }
  public func metadata(_ a: USDToken) -> UInt? { nil }
  public func metadata<T>(_ a: USDToken) -> T? { nil }
  public func metadata(_ a: USDToken) -> Int? { nil }
  public func metadata(_ a: USDToken, keyPath: USDToken) -> UInt? { nil }
  public func metadata<T>(_ a: USDToken, keyPath: USDToken) -> T? { nil }
  public func metadata(_ a: USDToken, keyPath: USDToken) -> Int? { nil }
  public func setAssetInfoByKey(_ a: USDToken, value: USDValue) {  }
  public func setCustomDataByKey(_ a: USDToken, value: USDValue) {  }
  public func setMetadata(_ a: USDToken, keyPath: USDToken, value: UInt) throws { throw _unavailable() }
  public func setMetadata<T>(_ a: USDToken, keyPath: USDToken, value: T) throws { throw _unavailable() }
  public func setMetadata(_ a: USDToken, keyPath: USDToken, value: Int) throws { throw _unavailable() }
  public func setMetadata(_ a: USDToken, value: Int) throws { throw _unavailable() }
  public func setMetadata(_ a: USDToken, value: UInt) throws { throw _unavailable() }
  public func setMetadata<T>(_ a: USDToken, value: T) throws { throw _unavailable() }
}
extension USDStage.Object { public protocol MetadataValue {
} }
extension USDStage { public struct EditTarget: @unchecked Sendable {
  public var layer: USDLayer? { get { nil } set {} }
  init() {}
} }
extension USDStage { public struct TimeCode: @unchecked Sendable {
  private var _which = ""
  public var isPreTime: Bool = false
  public var value: Double? = nil
  public static var `default`: USDStage.TimeCode { var it = TimeCode(); it._which = "default"; return it }
  public static var earliest: USDStage.TimeCode { var it = TimeCode(); it._which = "earliest"; return it }
  public init(_ a: Double) {  }
  public init(_ a: USDLayer.TimeCode) {  }
  public init(preTime: USDLayer.TimeCode) {  }
  public init(preTime: Double) {  }
  init() {}
  public static func safeStep(maxValue: Double, maxCompression: Double) -> Double { 0 }
} }
extension USDStage { public protocol Notice {
  var stage: USDStage { get }
} }
extension USDStage { public struct ObjectsDidChange: @unchecked Sendable {
  private var _stage: [USDStage] = []; public var stage: USDStage { get { _stage.first ?? USDStage() } set { _stage = [newValue] } }
  init() {}
} }
extension USDStage { public struct ObservationToken: @unchecked Sendable {
  init() {}
} }
extension USDStage { public struct ExportOptions: @unchecked Sendable {
  private var _which = ""
  public static var preferSmallMeshFiles: USDStage.ExportOptions { var it = ExportOptions(); it._which = "preferSmallMeshFiles"; return it }
  public static var preferSmallTextureFiles: USDStage.ExportOptions { var it = ExportOptions(); it._which = "preferSmallTextureFiles"; return it }
  init() {}
  public static func preferSmallTextureFiles(quality: USDStage.ExportOptions.TextureQuality) -> USDStage.ExportOptions { USDStage.ExportOptions() }
} }
extension USDStage.ExportOptions { public struct TextureQuality: @unchecked Sendable {
  private var _which = ""
  public static var low: USDStage.ExportOptions.TextureQuality { var it = TextureQuality(); it._which = "low"; return it }
  public static var medium: USDStage.ExportOptions.TextureQuality { var it = TextureQuality(); it._which = "medium"; return it }
  public static var standard: USDStage.ExportOptions.TextureQuality { var it = TextureQuality(); it._which = "standard"; return it }
  init() {}
} }
public struct USDPrim: @unchecked Sendable {
  private var _path: [USDLayer.Path] = []; public var path: USDLayer.Path { get { _path.first ?? USDLayer.Path() } set { _path = [newValue] } }
  private var _primPath: [USDLayer.Path] = []; public var primPath: USDLayer.Path { get { _primPath.first ?? USDLayer.Path() } set { _primPath = [newValue] } }
  public var isValid: Bool = false
  public var specifier: USDPrim.Specifier = .`class`
  private var _stage: [USDStage] = []; public var stage: USDStage { get { _stage.first ?? USDStage() } set { _stage = [newValue] } }
  public var parent: USDPrim? { get { nil } set {} }
  public var children: [USDPrim] = []
  public var allChildren: [USDPrim] = []
  public var descendants: [USDPrim] = []
  public var allDescendants: [USDPrim] = []
  public var nextSibling: USDPrim? { get { nil } set {} }
  public var properties: [USDPrim.Property] = []
  public var authoredProperties: [USDPrim.Property] = []
  public var propertyNames: [USDToken] = []
  public var authoredPropertyNames: [USDToken] = []
  public var attributes: [USDPrim.Attribute] = []
  public var authoredAttributes: [USDPrim.Attribute] = []
  private var _references: [USDPrim.ReferenceCollection] = []; public var references: USDPrim.ReferenceCollection { get { _references.first ?? USDPrim.ReferenceCollection() } set { _references = [newValue] } }
  public var hasAuthoredInherits: Bool = false
  public var hasAuthoredPayloads: Bool = false
  public var hasAuthoredReferences: Bool = false
  public var hasAuthoredSpecializes: Bool = false
  private var _inherits: [USDPrim.InheritCollection] = []; public var inherits: USDPrim.InheritCollection { get { _inherits.first ?? USDPrim.InheritCollection() } set { _inherits = [newValue] } }
  public var isPrototype: Bool = false
  private var _payloads: [USDPrim.PayloadCollection] = []; public var payloads: USDPrim.PayloadCollection { get { _payloads.first ?? USDPrim.PayloadCollection() } set { _payloads = [newValue] } }
  private var _prototype: [USDPrim] = []; public var prototype: USDPrim { get { _prototype.first ?? _missing() } set { _prototype = [newValue] } }
  private var _specializes: [USDPrim.SpecializeCollection] = []; public var specializes: USDPrim.SpecializeCollection { get { _specializes.first ?? USDPrim.SpecializeCollection() } set { _specializes = [newValue] } }
  public var transformOperations: [USDTransformOperation] = []
  private var _variantSets: [USDPrim.VariantSetCollection] = []; public var variantSets: USDPrim.VariantSetCollection { get { _variantSets.first ?? USDPrim.VariantSetCollection() } set { _variantSets = [newValue] } }
  public init() {  }
  public init?(_ a: USDStage.Object) {  }
  public func children(where a: USDPrim.Predicate) -> [USDPrim] { [] }
  public func descendants(where a: USDPrim.Predicate) -> [USDPrim] { [] }
  public func nextSibling(where a: USDPrim.Predicate) -> USDPrim { USDPrim() }
  public func prim(at: USDLayer.Path) -> USDPrim { USDPrim() }
  public func property(named: USDToken) -> USDPrim.Property { USDPrim.Property() }
  public func hasProperty(named: USDToken) -> Bool { false }
  public func object(at: USDLayer.Path) -> USDStage.Object { USDStage.Object() }
  public func attribute(named: USDToken) -> USDPrim.Attribute { USDPrim.Attribute() }
  public func attribute(at: USDLayer.Path) -> USDPrim.Attribute { USDPrim.Attribute() }
  public func hasAttribute(named: USDToken) -> Bool { false }
  public func makeAttribute(named: USDToken, as b: USDPrim.Attribute.ValueType, custom: Bool, variability: USDPrim.Property.Variability) -> USDPrim.Attribute { USDPrim.Attribute() }
  public func relationship(named: USDToken) -> USDPrim.Relationship { USDPrim.Relationship() }
  public func relationship(at: USDLayer.Path) -> USDPrim.Relationship { USDPrim.Relationship() }
  public func hasRelationship(named: USDToken) -> Bool { false }
  public func applyAPISchema(_ a: USDToken) throws { throw _unavailable() }
  public func applyAPISchema(_ a: USDToken, instanceName: USDToken) throws { throw _unavailable() }
  public func addTransformOperation(type: USDTransformOperation.Kind) {  }
  public func clearTransformOperations() {  }
  public func hasAPISchema(_ a: USDToken) -> Bool { false }
  public func isSchema(_ a: USDToken) -> Bool { false }
  public func makeRelationship(named: USDToken, custom: Bool) -> USDPrim.Relationship { USDPrim.Relationship() }
  public func property(at: USDLayer.Path) -> USDPrim.Property { USDPrim.Property() }
  public func removeAPISchema(_ a: USDToken) throws { throw _unavailable() }
  public func removeAPISchema(_ a: USDToken, instanceName: USDToken) throws { throw _unavailable() }
  public func transform(at: USDStage.TimeCode) -> USDValue.Matrix4d? { nil }
}
extension USDPrim { public enum Specifier: Sendable {
  case `class`
  case def
  case over
} }
extension USDPrim { public struct Predicate: @unchecked Sendable {
  private var _which = ""
  public static var all: USDPrim.Predicate { var it = Predicate(); it._which = "all"; return it }
  public static var hasDefSpecifier: USDPrim.Predicate { var it = Predicate(); it._which = "hasDefSpecifier"; return it }
  public static var isAbstract: USDPrim.Predicate { var it = Predicate(); it._which = "isAbstract"; return it }
  public static var isActive: USDPrim.Predicate { var it = Predicate(); it._which = "isActive"; return it }
  public static var isComponent: USDPrim.Predicate { var it = Predicate(); it._which = "isComponent"; return it }
  public static var isDefined: USDPrim.Predicate { var it = Predicate(); it._which = "isDefined"; return it }
  public static var isGroup: USDPrim.Predicate { var it = Predicate(); it._which = "isGroup"; return it }
  public static var isInstance: USDPrim.Predicate { var it = Predicate(); it._which = "isInstance"; return it }
  public static var isLoaded: USDPrim.Predicate { var it = Predicate(); it._which = "isLoaded"; return it }
  public static var isModel: USDPrim.Predicate { var it = Predicate(); it._which = "isModel"; return it }
  public static var none: USDPrim.Predicate { var it = Predicate(); it._which = "none"; return it }
  public init(arrayLiteral: USDPrim.Predicate...) {  }
  init() {}
} }
extension USDPrim { public struct Property: @unchecked Sendable {
  private var _baseName: [USDToken] = []; public var baseName: USDToken { get { _baseName.first ?? USDToken() } set { _baseName = [newValue] } }
  public var isAuthored: Bool = false
  public var isCustom: Bool = false
  public var isDefined: Bool = false
  public var isValid: Bool = false
  private var _name: [USDToken] = []; public var name: USDToken { get { _name.first ?? USDToken() } set { _name = [newValue] } }
  private var _namespace: [USDToken] = []; public var namespace: USDToken { get { _namespace.first ?? USDToken() } set { _namespace = [newValue] } }
  private var _path: [USDLayer.Path] = []; public var path: USDLayer.Path { get { _path.first ?? USDLayer.Path() } set { _path = [newValue] } }
  private var _prim: [USDPrim] = []; public var prim: USDPrim { get { _prim.first ?? USDPrim() } set { _prim = [newValue] } }
  private var _primPath: [USDLayer.Path] = []; public var primPath: USDLayer.Path { get { _primPath.first ?? USDLayer.Path() } set { _primPath = [newValue] } }
  private var _stage: [USDStage] = []; public var stage: USDStage { get { _stage.first ?? USDStage() } set { _stage = [newValue] } }
  public init() {  }
  public init?(_ a: USDStage.Object) {  }
  public init(_ a: USDPrim.Attribute) {  }
  public init(_ a: USDPrim.Relationship) {  }
} }
extension USDPrim.Property { public struct Spec: @unchecked Sendable {
  public var comment: String? = nil
  private var _customData: [Dictionary<String, USDValue>] = []; public var customData: Dictionary<String, USDValue> { get { _customData.first ?? _missing() } set { _customData = [newValue] } }
  public var documentation: String? = nil
  public var isCustom: Bool = false
  private var _name: [USDToken] = []; public var name: USDToken { get { _name.first ?? USDToken() } set { _name = [newValue] } }
  public var owner: USDLayer.Spec? { get { nil } set {} }
  public var permission: USDLayer.Permission = .`private`
  public init() {  }
  public init?(_ a: USDLayer.Spec) {  }
  public func clearAssetInfo(_ a: String) {  }
  public func clearCustomData(_ a: String) {  }
  public func rename(to: USDToken) throws { throw _unavailable() }
  public func setAssetInfo(_ a: String, to: USDValue) {  }
  public func setCustomData(_ a: String, to: USDValue) {  }
  public static func isValidName(_ a: USDToken) -> Bool { false }
} }
extension USDPrim.Property.Spec { public protocol SymmetryCollection {
  var prefix: String? { get }
  var suffix: String? { get }
  var symmetricPeer: String? { get }
  var symmetryArguments: Dictionary<String, USDValue> { get }
  var symmetryFunction: USDToken? { get }
  func clearSymmetryArgument(_ a: String)
  func setSymmetryArgument(_ a: String, to: USDValue)
} }
extension USDPrim.Property.Spec.SymmetryCollection {
  public var prefix: String? { nil }
  public var suffix: String? { nil }
  public var symmetricPeer: String? { nil }
  public var symmetryFunction: USDToken? { nil }
  public func clearSymmetryArgument(_ a: String) {  }
  public func setSymmetryArgument(_ a: String, to: USDValue) {  }
}
extension USDPrim.Property.Spec { public protocol ValueCollection {
  var defaultValue: USDValue? { get }
  var typeName: USDPrim.Attribute.ValueType { get }
  var variability: USDPrim.Property.Variability { get }
} }
extension USDPrim.Property.Spec.ValueCollection {
  public var defaultValue: USDValue? { nil }
  public var variability: USDPrim.Property.Variability { .uniform }
}
extension USDPrim.Property { public enum Variability: Sendable {
  case uniform
  case varying
} }
extension USDPrim { public struct Attribute: @unchecked Sendable {
  public var connections: [USDLayer.Path] = []
  public var isValid: Bool = false
  private var _name: [USDToken] = []; public var name: USDToken { get { _name.first ?? USDToken() } set { _name = [newValue] } }
  private var _path: [USDLayer.Path] = []; public var path: USDLayer.Path { get { _path.first ?? USDLayer.Path() } set { _path = [newValue] } }
  private var _prim: [USDPrim] = []; public var prim: USDPrim { get { _prim.first ?? USDPrim() } set { _prim = [newValue] } }
  private var _primPath: [USDLayer.Path] = []; public var primPath: USDLayer.Path { get { _primPath.first ?? USDLayer.Path() } set { _primPath = [newValue] } }
  private var _roleName: [USDToken] = []; public var roleName: USDToken { get { _roleName.first ?? USDToken() } set { _roleName = [newValue] } }
  private var _stage: [USDStage] = []; public var stage: USDStage { get { _stage.first ?? USDStage() } set { _stage = [newValue] } }
  public var timeSamples: [USDStage.TimeCode] = []
  private var _typeName: [USDPrim.Attribute.ValueType] = []; public var typeName: USDPrim.Attribute.ValueType { get { _typeName.first ?? USDPrim.Attribute.ValueType() } set { _typeName = [newValue] } }
  public var variability: USDPrim.Property.Variability = .uniform
  public init() {  }
  public init?(_ a: USDStage.Object) {  }
  public init?(_ a: USDPrim.Property) {  }
  public func clear() -> Bool { false }
  public func setValue<T>(_ a: T, at: USDStage.TimeCode) -> Bool { false }
  public func value<T>(at: USDStage.TimeCode) -> T? { nil }
} }
extension USDPrim.Attribute { public protocol Value {
  static var valueType: USDPrim.Attribute.ValueType { get }
} }
extension USDPrim.Attribute { public struct Spec: @unchecked Sendable {
  public var colorSpace: USDToken? { get { nil } set {} }
  public var comment: String? = nil
  public var connectionPaths: [USDLayer.Path]? = nil
  private var _customData: [Dictionary<String, USDValue>] = []; public var customData: Dictionary<String, USDValue> { get { _customData.first ?? _missing() } set { _customData = [newValue] } }
  public var documentation: String? = nil
  public var isCustom: Bool = false
  private var _name: [USDToken] = []; public var name: USDToken { get { _name.first ?? USDToken() } set { _name = [newValue] } }
  public var owner: USDLayer.Spec? { get { nil } set {} }
  public var permission: USDLayer.Permission = .`private`
  public init() {  }
  public init?(_ a: USDLayer.Spec) {  }
  public init?(layer: USDLayer, attributePath: USDLayer.Path, typeName: USDPrim.Attribute.ValueType, variability: USDPrim.Property.Variability, isCustom: Bool) { self.isCustom = isCustom }
  public init?(owner: USDPrim.Spec, name: USDToken, typeName: USDPrim.Attribute.ValueType, variability: USDPrim.Property.Variability, isCustom: Bool) { self.name = name; self.isCustom = isCustom }
  public func clearAssetInfo(_ a: String) {  }
  public func clearConnectionPaths() {  }
  public func clearCustomData(_ a: String) {  }
  public func rename(to: USDToken) throws { throw _unavailable() }
  public func setAssetInfo(_ a: String, to: USDValue) {  }
  public func setCustomData(_ a: String, to: USDValue) {  }
} }
extension USDPrim.Attribute { public struct ValueType: @unchecked Sendable {
  private var _which = ""
  private var _array: [USDPrim.Attribute.ValueType] = []; public var array: USDPrim.Attribute.ValueType { get { _array.first ?? _missing() } set { _array = [newValue] } }
  private var _role: [USDToken] = []; public var role: USDToken { get { _role.first ?? USDToken() } set { _role = [newValue] } }
  private var _scalar: [USDPrim.Attribute.ValueType] = []; public var scalar: USDPrim.Attribute.ValueType { get { _scalar.first ?? _missing() } set { _scalar = [newValue] } }
  public static var asset: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "asset"; return it }
  public static var bool: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "bool"; return it }
  public static var color3d: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "color3d"; return it }
  public static var color3f: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "color3f"; return it }
  public static var color3h: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "color3h"; return it }
  public static var color4d: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "color4d"; return it }
  public static var color4f: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "color4f"; return it }
  public static var color4h: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "color4h"; return it }
  public static var double: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "double"; return it }
  public static var double2: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "double2"; return it }
  public static var double3: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "double3"; return it }
  public static var double4: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "double4"; return it }
  public static var float: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "float"; return it }
  public static var float2: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "float2"; return it }
  public static var float3: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "float3"; return it }
  public static var float4: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "float4"; return it }
  public static var frame4d: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "frame4d"; return it }
  public static var group: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "group"; return it }
  public static var half: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "half"; return it }
  public static var half2: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "half2"; return it }
  public static var half3: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "half3"; return it }
  public static var half4: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "half4"; return it }
  public static var int2: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "int2"; return it }
  public static var int3: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "int3"; return it }
  public static var int32: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "int32"; return it }
  public static var int4: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "int4"; return it }
  public static var int64: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "int64"; return it }
  public static var invalid: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "invalid"; return it }
  public static var matrix2d: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "matrix2d"; return it }
  public static var matrix3d: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "matrix3d"; return it }
  public static var matrix4d: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "matrix4d"; return it }
  public static var normal3d: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "normal3d"; return it }
  public static var normal3f: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "normal3f"; return it }
  public static var normal3h: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "normal3h"; return it }
  public static var opaque: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "opaque"; return it }
  public static var pathExpression: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "pathExpression"; return it }
  public static var point3d: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "point3d"; return it }
  public static var point3f: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "point3f"; return it }
  public static var point3h: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "point3h"; return it }
  public static var quatd: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "quatd"; return it }
  public static var quatf: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "quatf"; return it }
  public static var quath: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "quath"; return it }
  public static var string: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "string"; return it }
  public static var textureCoordinate2d: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "textureCoordinate2d"; return it }
  public static var textureCoordinate2f: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "textureCoordinate2f"; return it }
  public static var textureCoordinate2h: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "textureCoordinate2h"; return it }
  public static var textureCoordinate3d: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "textureCoordinate3d"; return it }
  public static var textureCoordinate3f: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "textureCoordinate3f"; return it }
  public static var textureCoordinate3h: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "textureCoordinate3h"; return it }
  public static var timeCode: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "timeCode"; return it }
  public static var token: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "token"; return it }
  public static var uchar: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "uchar"; return it }
  public static var uint32: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "uint32"; return it }
  public static var uint64: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "uint64"; return it }
  public static var vector3d: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "vector3d"; return it }
  public static var vector3f: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "vector3f"; return it }
  public static var vector3h: USDPrim.Attribute.ValueType { var it = ValueType(); it._which = "vector3h"; return it }
  init() {}
  public static func type(named: USDToken) -> USDPrim.Attribute.ValueType { USDPrim.Attribute.ValueType() }
} }
extension USDPrim.Attribute.ValueType { public enum TupleDimensions: Sendable {
  case matrix(rows: Int, columns: Int)
  case scalar
  case vector(Int)
  public var componentCount: Int { 0 }
} }
extension USDPrim { public struct Relationship: @unchecked Sendable {
  public var isValid: Bool = false
  private var _name: [USDToken] = []; public var name: USDToken { get { _name.first ?? USDToken() } set { _name = [newValue] } }
  private var _path: [USDLayer.Path] = []; public var path: USDLayer.Path { get { _path.first ?? USDLayer.Path() } set { _path = [newValue] } }
  private var _prim: [USDPrim] = []; public var prim: USDPrim { get { _prim.first ?? USDPrim() } set { _prim = [newValue] } }
  private var _primPath: [USDLayer.Path] = []; public var primPath: USDLayer.Path { get { _primPath.first ?? USDLayer.Path() } set { _primPath = [newValue] } }
  private var _stage: [USDStage] = []; public var stage: USDStage { get { _stage.first ?? USDStage() } set { _stage = [newValue] } }
  public var targets: [USDLayer.Path] = []
  public init() {  }
  public init?(_ a: USDPrim.Property) {  }
  public init?(_ a: USDStage.Object) {  }
} }
extension USDPrim.Relationship { public struct Spec: @unchecked Sendable {
  public var comment: String? = nil
  private var _customData: [Dictionary<String, USDValue>] = []; public var customData: Dictionary<String, USDValue> { get { _customData.first ?? _missing() } set { _customData = [newValue] } }
  public var documentation: String? = nil
  public var isCustom: Bool = false
  private var _name: [USDToken] = []; public var name: USDToken { get { _name.first ?? USDToken() } set { _name = [newValue] } }
  public var noLoadHint: Bool = false
  public var owner: USDLayer.Spec? { get { nil } set {} }
  public var permission: USDLayer.Permission = .`private`
  public var targetPaths: [USDLayer.Path]? = nil
  public init() {  }
  public init?(_ a: USDLayer.Spec) {  }
  public init?(layer: USDLayer, relationshipPath: USDLayer.Path, variability: USDPrim.Property.Variability, isCustom: Bool) { self.isCustom = isCustom }
  public init?(owner: USDPrim.Spec, name: USDToken, variability: USDPrim.Property.Variability, isCustom: Bool) { self.name = name; self.isCustom = isCustom }
  public func clearAssetInfo(_ a: String) {  }
  public func clearCustomData(_ a: String) {  }
  public func clearTargetPaths() {  }
  public func removeTarget(_ a: USDLayer.Path, preservingOrder: Bool) {  }
  public func rename(to: USDToken) throws { throw _unavailable() }
  public func replaceTarget(_ a: USDLayer.Path, with: USDLayer.Path) {  }
  public func setAssetInfo(_ a: String, to: USDValue) {  }
  public func setCustomData(_ a: String, to: USDValue) {  }
} }
extension USDPrim { public struct Reference: @unchecked Sendable {
  public var assetPath: String? = nil
  private var _customData: [Dictionary<String, USDValue>] = []; public var customData: Dictionary<String, USDValue> { get { _customData.first ?? _missing() } set { _customData = [newValue] } }
  public var isInternal: Bool = false
  private var _layerOffset: [USDLayer.TimeOffset] = []; public var layerOffset: USDLayer.TimeOffset { get { _layerOffset.first ?? USDLayer.TimeOffset() } set { _layerOffset = [newValue] } }
  public var primPath: USDLayer.Path? { get { nil } set {} }
  public init(assetPath: String? = nil, primPath: USDLayer.Path? = nil, layerOffset: USDLayer.TimeOffset, customData: Dictionary<String, USDValue>) { self.assetPath = assetPath; self.primPath = primPath; self.layerOffset = layerOffset; self.customData = customData }
  init() {}
  public func setCustomData(_ a: String, to: USDValue) {  }
} }
extension USDPrim { public struct ReferenceCollection: @unchecked Sendable {
  private var _prim: [USDPrim] = []; public var prim: USDPrim { get { _prim.first ?? USDPrim() } set { _prim = [newValue] } }
  init() {}
  public func add(_ a: USDPrim.Reference, position: USDPrim.ListPosition) throws { throw _unavailable() }
  public func add(to: USDLayer.Path? = nil, from: String, layerOffset: USDLayer.TimeOffset, position: USDPrim.ListPosition) throws { throw _unavailable() }
  public func add(to: USDLayer.Path, layerOffset: USDLayer.TimeOffset, position: USDPrim.ListPosition) throws { throw _unavailable() }
  public func clear() throws { throw _unavailable() }
  public func remove(_ a: USDPrim.Reference) throws { throw _unavailable() }
  public func set(_ a: [USDPrim.Reference]) throws { throw _unavailable() }
} }
extension USDPrim { public struct Payload: @unchecked Sendable {
  public var assetPath: String? = nil
  private var _layerOffset: [USDLayer.TimeOffset] = []; public var layerOffset: USDLayer.TimeOffset { get { _layerOffset.first ?? USDLayer.TimeOffset() } set { _layerOffset = [newValue] } }
  public var primPath: USDLayer.Path? { get { nil } set {} }
  public init(assetPath: String? = nil, primPath: USDLayer.Path? = nil, layerOffset: USDLayer.TimeOffset) { self.assetPath = assetPath; self.primPath = primPath; self.layerOffset = layerOffset }
  init() {}
} }
extension USDPrim { public enum ListPosition: Sendable {
  case backOfAppendList
  case backOfPrependList
  case frontOfAppendList
  case frontOfPrependList
} }
extension USDPrim { public struct VariantSpec: @unchecked Sendable {
  private var _name: [USDToken] = []; public var name: USDToken { get { _name.first ?? USDToken() } set { _name = [newValue] } }
  public var owner: USDPrim.VariantSetSpec? { get { nil } set {} }
  public var primSpec: USDPrim.Spec? { get { nil } set {} }
  public var variantSets: [USDToken : USDPrim.VariantSetSpec] = [:]
  public init() {  }
  public init?(_ a: USDLayer.Spec) {  }
  public init?(owner: USDPrim.VariantSetSpec, name: USDToken) { self.owner = owner; self.name = name }
  public func variantNames(_ a: USDToken) -> [USDToken] { [] }
} }
extension USDPrim { public struct VariantSetSpec: @unchecked Sendable {
  private var _name: [USDToken] = []; public var name: USDToken { get { _name.first ?? USDToken() } set { _name = [newValue] } }
  public var owner: USDLayer.Spec? { get { nil } set {} }
  public var variants: [USDPrim.VariantSpec] = []
  public init() {  }
  public init?(_ a: USDLayer.Spec) {  }
  public init?(owner: USDPrim.VariantSpec, name: USDToken) { self.name = name }
  public init?(owner: USDPrim.Spec, name: USDToken) { self.name = name }
  public func removeVariant(_ a: USDPrim.VariantSpec) {  }
} }
extension USDPrim { public struct Spec: @unchecked Sendable {
  private var _assetInfo: [Dictionary<String, USDValue>] = []; public var assetInfo: Dictionary<String, USDValue> { get { _assetInfo.first ?? _missing() } set { _assetInfo = [newValue] } }
  public var attributes: [USDPrim.Attribute.Spec] = []
  public var children: [USDPrim.Spec] = []
  public var childrenOrder: [USDToken]? = nil
  public var comment: String? = nil
  private var _customData: [Dictionary<String, USDValue>] = []; public var customData: Dictionary<String, USDValue> { get { _customData.first ?? _missing() } set { _customData = [newValue] } }
  public var documentation: String? = nil
  public var inherits: [USDLayer.Path]? = nil
  public var isActive: Bool? = nil
  public var isInstanceable: Bool? = nil
  public var kind: USDToken? { get { nil } set {} }
  private var _name: [USDToken] = []; public var name: USDToken { get { _name.first ?? USDToken() } set { _name = [newValue] } }
  public var parent: USDPrim.Spec? { get { nil } set {} }
  public var payloads: [USDPrim.Payload]? = nil
  public var permission: USDLayer.Permission = .`private`
  public var prefix: String? = nil
  private var _prefixSubstitutions: [Dictionary<String, USDValue>] = []; public var prefixSubstitutions: Dictionary<String, USDValue> { get { _prefixSubstitutions.first ?? _missing() } set { _prefixSubstitutions = [newValue] } }
  public var properties: [USDPrim.Property.Spec] = []
  public var propertyOrder: [USDToken]? = nil
  public var pseudoRoot: USDPrim.Spec? { get { nil } set {} }
  public var references: [USDPrim.Reference]? = nil
  public var relationships: [USDPrim.Relationship.Spec] = []
  public var specializes: [USDLayer.Path]? = nil
  public var specifier: USDPrim.Specifier = .`class`
  public var suffix: String? = nil
  private var _suffixSubstitutions: [Dictionary<String, USDValue>] = []; public var suffixSubstitutions: Dictionary<String, USDValue> { get { _suffixSubstitutions.first ?? _missing() } set { _suffixSubstitutions = [newValue] } }
  public var symmetricPeer: String? = nil
  private var _symmetryArguments: [Dictionary<String, USDValue>] = []; public var symmetryArguments: Dictionary<String, USDValue> { get { _symmetryArguments.first ?? _missing() } set { _symmetryArguments = [newValue] } }
  public var symmetryFunction: USDToken? { get { nil } set {} }
  private var _typeName: [USDToken] = []; public var typeName: USDToken { get { _typeName.first ?? USDToken() } set { _typeName = [newValue] } }
  public var variantSelections: [USDToken : USDToken] = [:]
  public var variantSetNames: [USDToken] = []
  public var variantSets: [USDToken : USDPrim.VariantSetSpec] = [:]
  public init() {  }
  public init(_ a: USDPrim.PseudoRootSpec) {  }
  public init?(_ a: USDLayer.Spec) {  }
  public init?(layer: USDLayer, primPath: USDLayer.Path) {  }
  public init?(parentLayer: USDLayer, name: USDToken, specifier: USDPrim.Specifier, typeName: String) { self.name = name; self.specifier = specifier }
  public init?(parentPrimSpec: USDPrim.Spec, name: USDToken, specifier: USDPrim.Specifier, typeName: String) { self.name = name; self.specifier = specifier }
  public func appendChild(_ a: USDPrim.Spec) {  }
  public func attribute(at: USDLayer.Path) -> USDPrim.Attribute.Spec? { nil }
  public func blockVariantSelection(for a: USDToken) {  }
  public func clearAssetInfo(_ a: String) {  }
  public func clearCustomData(_ a: String) {  }
  public func clearInherits() {  }
  public func clearPayloads() {  }
  public func clearReferences() {  }
  public func clearRelocates() {  }
  public func clearSpecializes() {  }
  public func clearSymmetryArgument(_ a: String) {  }
  public func clearVariantSelection(for a: USDToken) {  }
  public func insertChild(_ a: USDPrim.Spec, at: Int) {  }
  public func prim(at: USDLayer.Path) -> USDPrim.Spec? { nil }
  public func property(at: USDLayer.Path) -> USDPrim.Property.Spec? { nil }
  public func relationship(at: USDLayer.Path) -> USDPrim.Relationship.Spec? { nil }
  public func removeChild(_ a: USDPrim.Spec) {  }
  public func removeProperty(_ a: USDPrim.Property.Spec) {  }
  public func removeVariantSet(_ a: USDToken) {  }
  public func rename(to: USDToken) throws { throw _unavailable() }
  public func setAssetInfo(_ a: String, to: USDValue) {  }
  public func setCustomData(_ a: String, to: USDValue) {  }
  public func setSymmetryArgument(_ a: String, to: USDValue) {  }
  public func setVariantSelection(for a: USDToken, to: USDToken) {  }
  public func spec(at: USDLayer.Path) -> USDLayer.Spec? { nil }
  public func variantNames(in a: USDToken) -> [USDToken] { [] }
  public func variantSelection(for a: USDToken) -> USDToken? { nil }
  public static func isValidName(_ a: USDToken) -> Bool { false }
} }
extension USDPrim { public struct PseudoRootSpec: @unchecked Sendable {
  public init() {  }
  public init?(_ a: USDLayer.Spec) {  }
} }
extension USDPrim { public struct InheritCollection: @unchecked Sendable {
  public var inheritedPaths: [USDLayer.Path] = []
  private var _prim: [USDPrim] = []; public var prim: USDPrim { get { _prim.first ?? USDPrim() } set { _prim = [newValue] } }
  init() {}
  public func add(_ a: USDLayer.Path, position: USDPrim.ListPosition) throws { throw _unavailable() }
  public func clear() throws { throw _unavailable() }
  public func remove(_ a: USDLayer.Path) throws { throw _unavailable() }
  public func set(_ a: [USDLayer.Path]) throws { throw _unavailable() }
} }
extension USDPrim { public struct PayloadCollection: @unchecked Sendable {
  private var _prim: [USDPrim] = []; public var prim: USDPrim { get { _prim.first ?? USDPrim() } set { _prim = [newValue] } }
  init() {}
  public func add(_ a: USDPrim.Payload, position: USDPrim.ListPosition) throws { throw _unavailable() }
  public func add(to: USDLayer.Path? = nil, from: String, layerOffset: USDLayer.TimeOffset, position: USDPrim.ListPosition) throws { throw _unavailable() }
  public func add(to: USDLayer.Path, layerOffset: USDLayer.TimeOffset, position: USDPrim.ListPosition) throws { throw _unavailable() }
  public func clear() throws { throw _unavailable() }
  public func remove(_ a: USDPrim.Payload) throws { throw _unavailable() }
  public func set(_ a: [USDPrim.Payload]) throws { throw _unavailable() }
} }
extension USDPrim { public struct SpecializeCollection: @unchecked Sendable {
  private var _prim: [USDPrim] = []; public var prim: USDPrim { get { _prim.first ?? USDPrim() } set { _prim = [newValue] } }
  init() {}
  public func add(_ a: USDLayer.Path, position: USDPrim.ListPosition) throws { throw _unavailable() }
  public func clear() throws { throw _unavailable() }
  public func remove(_ a: USDLayer.Path) throws { throw _unavailable() }
  public func set(_ a: [USDLayer.Path]) throws { throw _unavailable() }
} }
extension USDPrim { public struct VariantSet: @unchecked Sendable {
  public var authoredSelection: String? = nil
  public var isValid: Bool = false
  public var name: String = ""
  private var _prim: [USDPrim] = []; public var prim: USDPrim { get { _prim.first ?? USDPrim() } set { _prim = [newValue] } }
  public var selection: String? = nil
  public var variantNames: [String] = []
  init() {}
  public func add(_ a: String) throws { throw _unavailable() }
  public func blockSelection() throws { throw _unavailable() }
  public func clearSelection() throws { throw _unavailable() }
  public func setSelection(_ a: String) throws { throw _unavailable() }
  @discardableResult public func withEditTarget<R>(layer: USDLayer? = nil, _ b: (USDStage.EditTarget) throws -> R) rethrows -> R { _missing("withEditTarget") }
} }
extension USDPrim { public struct VariantSetCollection: @unchecked Sendable {
  public var names: [String] = []
  public var selections: [String : String] = [:]
  init() {}
  public func add(_ a: String) throws -> USDPrim.VariantSet { throw _unavailable() }
} }
public struct USDLayer: @unchecked Sendable {
  public var identifier: String = ""
  public var resolvedPath: FilePath? = nil
  public var displayName: String = ""
  public var isAnonymous: Bool = false
  public var isValid: Bool = false
  public var isDirty: Bool = false
  public var isMuted: Bool = false
  public var defaultPrim: USDToken? { get { nil } set {} }
  public var subLayerPaths: [USDLayer.AssetPath] = []
  public var allTimeSamples: Set<USDLayer.TimeCode> = []
  public var startTimeCode: USDLayer.TimeCode? { get { nil } set {} }
  public var endTimeCode: USDLayer.TimeCode? { get { nil } set {} }
  public var timeCodesPerSecond: Double? = nil
  public init(displayName: String? = nil) throws {  }
  init() {}
  public static func find(identifier: String) -> USDLayer? { nil }
  public static func open(_ a: String, options: USDLayer.OpenOptions) throws -> USDLayer { throw _unavailable() }
  public func save() throws { throw _unavailable() }
  public func reload() throws { throw _unavailable() }
  public func clear() {  }
  public func export(to: URL) throws { throw _unavailable() }
  public func export(to: FilePath) throws { throw _unavailable() }
  public func importContents(from: FilePath) throws { throw _unavailable() }
  public func importContents(from: String) throws { throw _unavailable() }
  public func prim(at: USDLayer.Path) -> USDPrim.Spec? { nil }
  public func property(at: USDLayer.Path) -> USDPrim.Property.Spec? { nil }
  public func attribute(at: USDLayer.Path) -> USDPrim.Attribute.Spec? { nil }
  public func relationship(at: USDLayer.Path) -> USDPrim.Relationship.Spec? { nil }
  public func spec(at: USDLayer.Path) -> USDLayer.Spec? { nil }
  public func specType(at: USDLayer.Path) -> USDLayer.SpecType? { nil }
  public func traverse(at: USDLayer.Path, _ b: @escaping (USDLayer.Path) -> Void) {  }
  public func field(at: USDLayer.Path, name: USDToken) -> USDValue? { nil }
  public func fields(at: USDLayer.Path) -> [USDToken] { [] }
  public func setField(at: USDLayer.Path, name: USDToken, value: USDValue) {  }
  public func setField<T>(at: USDLayer.Path, name: USDToken, value: T) {  }
  public func timeSample(at: USDLayer.Path, time: USDLayer.TimeCode) -> USDValue? { nil }
  public func timeSamples(at: USDLayer.Path) -> Set<USDLayer.TimeCode> { [] }
  public func setTimeSample(at: USDLayer.Path, time: USDLayer.TimeCode, value: USDValue) {  }
  public func setTimeSample<T>(at: USDLayer.Path, time: USDLayer.TimeCode, value: T) {  }
  public func eraseTimeSample(at: USDLayer.Path, time: USDLayer.TimeCode) {  }
  public func copy(from: USDLayer.Path, to: USDLayer.Path, in c: USDLayer? = nil) -> Bool { false }
}
extension USDLayer { public struct OpenOptions: @unchecked Sendable {
  private var _which = ""
  public static var createNew: USDLayer.OpenOptions { var it = OpenOptions(); it._which = "createNew"; return it }
  public init() {  }
  public init(arrayLiteral: USDLayer.OpenOptions...) {  }
} }
extension USDLayer { public enum Permission: Sendable {
  case `private`
  case `public`
} }
extension USDLayer { public struct AssetPath: @unchecked Sendable {
  public var authoredPath: String = ""
  public var resolvedPath: String? = nil
  public init() {  }
  public init(_ a: String) {  }
  public init(_ a: String, resolvedPath: String) { self.resolvedPath = resolvedPath }
} }
extension USDLayer { public struct Path: @unchecked Sendable {
  private var _which = ""
  public var ancestors: [USDLayer.Path] = []
  public var depth: Int = 0
  public var isAbsolute: Bool = false
  public var isNamespacedProperty: Bool = false
  public var isPrimProperty: Bool = false
  public var isRelationalAttribute: Bool = false
  public var isRootPrim: Bool = false
  public var kind: USDLayer.Path.Kind = .absoluteRoot
  private var _name: [USDToken] = []; public var name: USDToken { get { _name.first ?? USDToken() } set { _name = [newValue] } }
  public var parent: USDLayer.Path? { get { nil } set {} }
  private var _primPath: [USDLayer.Path] = []; public var primPath: USDLayer.Path { get { _primPath.first ?? _missing() } set { _primPath = [newValue] } }
  public var target: USDLayer.Path? { get { nil } set {} }
  public var variantSelection: (set: String, variant: String)? = nil
  public static var absoluteRoot: USDLayer.Path { var it = Path(); it._which = "absoluteRoot"; return it }
  public static var empty: USDLayer.Path { var it = Path(); it._which = "empty"; return it }
  public init() {  }
  public init(_ a: String) {  }
  public init?(validating: String) {  }
  public func absolute(at: USDLayer.Path) -> USDLayer.Path { USDLayer.Path() }
  public func appending(child: USDToken) -> USDLayer.Path { USDLayer.Path() }
  public func appending(path: USDLayer.Path) -> USDLayer.Path { USDLayer.Path() }
  public func appending(property: USDToken) -> USDLayer.Path { USDLayer.Path() }
  public func appending(relationalAttribute: USDToken) -> USDLayer.Path { USDLayer.Path() }
  public func appending(target: USDLayer.Path) -> USDLayer.Path { USDLayer.Path() }
  public func appending(variantSet: USDToken, variant: USDToken) -> USDLayer.Path { USDLayer.Path() }
  public func commonPrefix(with: USDLayer.Path) -> USDLayer.Path { USDLayer.Path() }
  public func hasPrefix(_ a: USDLayer.Path) -> Bool { false }
  public func relative(to: USDLayer.Path) -> USDLayer.Path { USDLayer.Path() }
  public func replacing(name: USDToken) -> USDLayer.Path { USDLayer.Path() }
  public func replacing(target: USDLayer.Path) -> USDLayer.Path { USDLayer.Path() }
  public func strippingAllVariantSelections() -> USDLayer.Path { USDLayer.Path() }
} }
extension USDLayer.Path { public enum Kind: Sendable {
  case absoluteRoot
  case empty
  case expression
  case mapper
  case mapperArgument
  case prim
  case primVariantSelection
  case property
  case target
} }
extension USDLayer { public struct PathExpression: @unchecked Sendable {
  private var _which = ""
  public var isEmpty: Bool = false
  public var text: String = ""
  public static var everyDescendant: USDLayer.PathExpression { var it = PathExpression(); it._which = "everyDescendant"; return it }
  public static var everything: USDLayer.PathExpression { var it = PathExpression(); it._which = "everything"; return it }
  public static var nothing: USDLayer.PathExpression { var it = PathExpression(); it._which = "nothing"; return it }
  public static var weakerReference: USDLayer.PathExpression { var it = PathExpression(); it._which = "weakerReference"; return it }
  public init() {  }
  public init(_ a: String) {  }
} }
extension USDLayer { public struct Spec: @unchecked Sendable {
  public init() {  }
  public init(_ a: USDPrim.Property.Spec) {  }
  public init(_ a: USDPrim.Relationship.Spec) {  }
  public init(_ a: USDPrim.VariantSetSpec) {  }
  public init(_ a: USDPrim.Attribute.Spec) {  }
  public init(_ a: USDPrim.PseudoRootSpec) {  }
  public init(_ a: USDPrim.Spec) {  }
  public init(_ a: USDPrim.VariantSpec) {  }
} }
extension USDLayer.Spec { public protocol FieldCollection {
  var fields: [USDToken] { get }
  func clearField(_ a: USDToken) -> Bool
  func field(_ a: USDToken) -> USDValue?
  func field<T>(_ a: USDToken, as b: T.Type) -> T?
  func isInert(ignoringChildren: Bool) -> Bool
  func setField(_ a: USDToken, to: USDValue) -> Bool
  func setField<T>(_ a: USDToken, to: T) -> Bool
} }
extension USDLayer.Spec.FieldCollection {
  public var fields: [USDToken] { [] }
  public func clearField(_ a: USDToken) -> Bool { false }
  public func field(_ a: USDToken) -> USDValue? { nil }
  public func field<T>(_ a: USDToken, as b: T.Type) -> T? { nil }
  public func isInert(ignoringChildren: Bool) -> Bool { false }
  public func setField(_ a: USDToken, to: USDValue) -> Bool { false }
  public func setField<T>(_ a: USDToken, to: T) -> Bool { false }
}
extension USDLayer.Spec { public protocol MetadataCollection {
  var infoKeys: [USDToken] { get }
  var isDormant: Bool { get }
  var layer: USDLayer? { get }
  var metadataInfoKeys: [USDToken] { get }
  var path: USDLayer.Path { get }
  var specType: USDLayer.SpecType? { get }
  func clearInfo(_ a: USDToken)
  func info(_ a: USDToken) -> USDValue?
  func setInfo(_ a: USDToken, to: USDValue)
} }
extension USDLayer.Spec.MetadataCollection {
  public var infoKeys: [USDToken] { [] }
  public var isDormant: Bool { false }
  public var layer: USDLayer? { nil }
  public var metadataInfoKeys: [USDToken] { [] }
  public var specType: USDLayer.SpecType? { nil }
  public func clearInfo(_ a: USDToken) {  }
  public func info(_ a: USDToken) -> USDValue? { nil }
  public func setInfo(_ a: USDToken, to: USDValue) {  }
}
extension USDLayer { public enum SpecType: Sendable {
  case attribute
  case connection
  case prim
  case pseudoRoot
  case relationship
  case relationshipTarget
  case variant
  case variantSet
} }
extension USDLayer { public struct TimeCode: Hashable, @unchecked Sendable {
  private var _which = ""
  public var value: Double = 0
  public static var `default`: USDLayer.TimeCode { var it = TimeCode(); it._which = "default"; return it }
  public init(_ a: Double) {  }
  init() {}
} }
extension USDLayer { public struct TimeOffset: @unchecked Sendable {
  public var isIdentity: Bool = false
  public var isValid: Bool = false
  public var offset: Double = 0
  public var scale: Double = 0
  public init(offset: Double, scale: Double) { self.offset = offset; self.scale = scale }
  init() {}
} }
extension USDLayer { public struct ListOperation<T>: @unchecked Sendable {
  public var appliedItems: [T] = []
  public var hasKeys: Bool = false
  public var isExplicit: Bool = false
  public init(explicitItems: [T]) {  }
  public init(explicitItems: [Int]) {  }
  public init(explicitItems: [UInt]) {  }
  public init(prependedItems: [T], appendedItems: [T], deletedItems: [T]) {  }
  public init(prependedItems: [Int], appendedItems: [Int], deletedItems: [Int]) {  }
  public init(prependedItems: [UInt], appendedItems: [UInt], deletedItems: [UInt]) {  }
  init() {}
  public func clear() {  }
  public func clearAndMakeExplicit() {  }
  public func compose(stronger: USDLayer.ListOperation<T>, for b: USDLayer.ListOperationType) {  }
  public func has(item: T) -> Bool { false }
  public func items(for a: USDLayer.ListOperationType) -> [T] { [] }
  public func replaceItems(in a: USDLayer.ListOperationType, at: Int, count: Int, with: [T]) throws { throw _unavailable() }
  public func setItems(_ a: [T], for b: USDLayer.ListOperationType) throws { throw _unavailable() }
} }
extension USDLayer { public enum ListOperationType: Sendable {
  case appended
  case deleted
  case explicit
  case prepended
} }
extension USDLayer { public struct ChangeList: @unchecked Sendable {
  public var entries: [(USDLayer.Path, USDLayer.ChangeList.Entry)] = []
  init() {}
} }
extension USDLayer.ChangeList { public struct Entry: @unchecked Sendable {
  private var _flags: [USDLayer.ChangeList.Entry.Flags] = []; public var flags: USDLayer.ChangeList.Entry.Flags { get { _flags.first ?? USDLayer.ChangeList.Entry.Flags() } set { _flags = [newValue] } }
  public var infoChanged: [(USDToken, USDLayer.ChangeList.Entry.InfoChange)] = []
  init() {}
} }
extension USDLayer.ChangeList.Entry { public struct Flags: @unchecked Sendable {
  public var didAddInertPrim: Bool = false
  public var didAddNonInertPrim: Bool = false
  public var didAddProperty: Bool = false
  public var didAddPropertyWithOnlyRequiredFields: Bool = false
  public var didAddTarget: Bool = false
  public var didChangeAttributeConnection: Bool = false
  public var didChangeAttributeTimeSamples: Bool = false
  public var didChangeIdentifier: Bool = false
  public var didChangePrimInheritPaths: Bool = false
  public var didChangePrimReferences: Bool = false
  public var didChangePrimSpecializes: Bool = false
  public var didChangePrimVariantSets: Bool = false
  public var didChangeRelationshipTargets: Bool = false
  public var didChangeResolvedPath: Bool = false
  public var didReloadContent: Bool = false
  public var didRemoveInertPrim: Bool = false
  public var didRemoveNonInertPrim: Bool = false
  public var didRemoveProperty: Bool = false
  public var didRemovePropertyWithOnlyRequiredFields: Bool = false
  public var didRemoveTarget: Bool = false
  public var didRename: Bool = false
  public var didReorderChildren: Bool = false
  public var didReorderProperties: Bool = false
  public var didReplaceContent: Bool = false
  init() {}
} }
extension USDLayer.ChangeList.Entry { public struct InfoChange: @unchecked Sendable {
  public var newValue: USDValue? { get { nil } set {} }
  public var oldValue: USDValue? { get { nil } set {} }
  init() {}
} }
public struct USDValue: @unchecked Sendable {
  public var typeName: String = ""
  public var isEmpty: Bool = false
  public var arrayCount: Int? = nil
  public var isArray: Bool = false
  public init() {  }
  public init<T>(_ a: T) {  }
  public func isHolding<T>(_ a: T.Type) -> Bool { false }
  public func unsafeValue<T>(assumingType: T.Type) -> T { _missing("unsafeValue") }
  public func value<T>(as a: T.Type) -> T? { nil }
}
extension USDValue { public struct Vec3d: @unchecked Sendable {
  private var _simd: [SIMD3<Double>] = []; public var simd: SIMD3<Double> { get { _simd.first ?? _missing() } set { _simd = [newValue] } }
  public var x: Double = 0
  public var y: Double = 0
  public var z: Double = 0
  public init() {  }
  public init(_ a: SIMD3<Double>) {  }
  public init(_ a: Double, _ b: Double, _ c: Double) {  }
} }
extension USDValue { public struct Matrix2d: @unchecked Sendable {
  public init(_ a: Double, _ b: Double, _ c: Double, _ d: Double) {  }
  public init(diagonal: Double) {  }
  init() {}
} }
extension USDValue { public struct Matrix2f: @unchecked Sendable {
  public init(_ a: Float, _ b: Float, _ c: Float, _ d: Float) {  }
  public init(diagonal: Float) {  }
  init() {}
} }
extension USDValue { public struct Matrix3d: @unchecked Sendable {
  private var _matrix: [double3x3] = []; public var matrix: double3x3 { get { _matrix.first ?? _missing() } set { _matrix = [newValue] } }
  public init(_ a: double3x3) {  }
  public init(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ e: Double, _ f: Double, _ g: Double, _ h: Double, _ i: Double) {  }
  public init(diagonal: Double) {  }
  init() {}
} }
extension USDValue { public struct Matrix3f: @unchecked Sendable {
  private var _matrix: [float3x3] = []; public var matrix: float3x3 { get { _matrix.first ?? _missing() } set { _matrix = [newValue] } }
  public init(_ a: float3x3) {  }
  public init(_ a: Float, _ b: Float, _ c: Float, _ d: Float, _ e: Float, _ f: Float, _ g: Float, _ h: Float, _ i: Float) {  }
  public init(diagonal: Float) {  }
  init() {}
} }
extension USDValue { public struct Matrix4d: @unchecked Sendable {
  private var _projectiveTransform: [ProjectiveTransform3D] = []; public var projectiveTransform: ProjectiveTransform3D { get { _projectiveTransform.first ?? _missing() } set { _projectiveTransform = [newValue] } }
  public init(_ a: ProjectiveTransform3D) {  }
  public init(_ a: ProjectiveTransform3DFloat) {  }
  public init(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ e: Double, _ f: Double, _ g: Double, _ h: Double, _ i: Double, _ j: Double, _ k: Double, _ l: Double, _ m: Double, _ n: Double, _ o: Double, _ p: Double) {  }
  public init(diagonal: Double) {  }
  init() {}
} }
extension USDValue { public struct Matrix4f: @unchecked Sendable {
  private var _projectiveTransform: [ProjectiveTransform3DFloat] = []; public var projectiveTransform: ProjectiveTransform3DFloat { get { _projectiveTransform.first ?? _missing() } set { _projectiveTransform = [newValue] } }
  public init(_ a: ProjectiveTransform3DFloat) {  }
  public init(_ a: Float, _ b: Float, _ c: Float, _ d: Float, _ e: Float, _ f: Float, _ g: Float, _ h: Float, _ i: Float, _ j: Float, _ k: Float, _ l: Float, _ m: Float, _ n: Float, _ o: Float, _ p: Float) {  }
  public init(diagonal: Float) {  }
  init() {}
} }
extension USDValue { public struct Quatd: @unchecked Sendable {
  private var _which = ""
  private var _imaginary: [USDValue.Vec3d] = []; public var imaginary: USDValue.Vec3d { get { _imaginary.first ?? USDValue.Vec3d() } set { _imaginary = [newValue] } }
  public var real: Double = 0
  public static var identity: USDValue.Quatd { var it = Quatd(); it._which = "identity"; return it }
  public static var zero: USDValue.Quatd { var it = Quatd(); it._which = "zero"; return it }
  public init() {  }
  public init(real: Double, imaginary: USDValue.Vec3d) { self.real = real; self.imaginary = imaginary }
} }
extension USDValue { public struct Quatf: @unchecked Sendable {
  private var _which = ""
  private var _imaginary: [USDValue.Vec3f] = []; public var imaginary: USDValue.Vec3f { get { _imaginary.first ?? USDValue.Vec3f() } set { _imaginary = [newValue] } }
  public var real: Float = 0
  public static var identity: USDValue.Quatf { var it = Quatf(); it._which = "identity"; return it }
  public static var zero: USDValue.Quatf { var it = Quatf(); it._which = "zero"; return it }
  public init() {  }
  public init(real: Float, imaginary: USDValue.Vec3f) { self.real = real; self.imaginary = imaginary }
} }
extension USDValue { public struct Quath: @unchecked Sendable {
  private var _which = ""
  private var _imaginary: [USDValue.Vec3h] = []; public var imaginary: USDValue.Vec3h { get { _imaginary.first ?? USDValue.Vec3h() } set { _imaginary = [newValue] } }
  public var real: Float16 = 0
  public static var identity: USDValue.Quath { var it = Quath(); it._which = "identity"; return it }
  public static var zero: USDValue.Quath { var it = Quath(); it._which = "zero"; return it }
  public init() {  }
  public init(real: Float16, imaginary: USDValue.Vec3h) { self.real = real; self.imaginary = imaginary }
} }
extension USDValue { public struct Vec2d: @unchecked Sendable {
  private var _simd: [SIMD2<Double>] = []; public var simd: SIMD2<Double> { get { _simd.first ?? _missing() } set { _simd = [newValue] } }
  public var x: Double = 0
  public var y: Double = 0
  public init() {  }
  public init(_ a: SIMD2<Double>) {  }
  public init(_ a: Double, _ b: Double) {  }
} }
extension USDValue { public struct Vec2f: @unchecked Sendable {
  public var simd: SIMD2<Float> = .zero
  public var x: Float = 0
  public var y: Float = 0
  public init() {  }
  public init(_ a: SIMD2<Float>) {  }
  public init(_ a: Float, _ b: Float) {  }
} }
extension USDValue { public struct Vec2h: @unchecked Sendable {
  private var _simd: [SIMD2<Float16>] = []; public var simd: SIMD2<Float16> { get { _simd.first ?? _missing() } set { _simd = [newValue] } }
  public var x: Float16 = 0
  public var y: Float16 = 0
  public init() {  }
  public init(_ a: Float16, _ b: Float16) {  }
} }
extension USDValue { public struct Vec2i: @unchecked Sendable {
  private var _simd: [SIMD2<Int32>] = []; public var simd: SIMD2<Int32> { get { _simd.first ?? _missing() } set { _simd = [newValue] } }
  public var x: Int32 = 0
  public var y: Int32 = 0
  public init() {  }
  public init(_ a: SIMD2<Int32>) {  }
  public init(_ a: Int32, _ b: Int32) {  }
  public init(_ a: Int, _ b: Int) {  }
} }
extension USDValue { public struct Vec3f: @unchecked Sendable {
  public var simd: SIMD3<Float> = .zero
  public var x: Float = 0
  public var y: Float = 0
  public var z: Float = 0
  public init() {  }
  public init(_ a: SIMD3<Float>) {  }
  public init(_ a: Float, _ b: Float, _ c: Float) {  }
} }
extension USDValue { public struct Vec3h: @unchecked Sendable {
  private var _simd: [SIMD3<Float16>] = []; public var simd: SIMD3<Float16> { get { _simd.first ?? _missing() } set { _simd = [newValue] } }
  public var x: Float16 = 0
  public var y: Float16 = 0
  public var z: Float16 = 0
  public init() {  }
  public init(_ a: Float16, _ b: Float16, _ c: Float16) {  }
} }
extension USDValue { public struct Vec3i: @unchecked Sendable {
  private var _simd: [SIMD3<Int32>] = []; public var simd: SIMD3<Int32> { get { _simd.first ?? _missing() } set { _simd = [newValue] } }
  public var x: Int32 = 0
  public var y: Int32 = 0
  public var z: Int32 = 0
  public init() {  }
  public init(_ a: SIMD3<Int32>) {  }
  public init(_ a: Int, _ b: Int, _ c: Int) {  }
  public init(_ a: Int32, _ b: Int32, _ c: Int32) {  }
} }
extension USDValue { public struct Vec4d: @unchecked Sendable {
  private var _simd: [SIMD4<Double>] = []; public var simd: SIMD4<Double> { get { _simd.first ?? _missing() } set { _simd = [newValue] } }
  public var w: Double = 0
  public var x: Double = 0
  public var y: Double = 0
  public var z: Double = 0
  public init() {  }
  public init(_ a: SIMD4<Double>) {  }
  public init(_ a: Double, _ b: Double, _ c: Double, _ d: Double) {  }
} }
extension USDValue { public struct Vec4f: @unchecked Sendable {
  public var simd: SIMD4<Float> = .zero
  public var w: Float = 0
  public var x: Float = 0
  public var y: Float = 0
  public var z: Float = 0
  public init() {  }
  public init(_ a: SIMD4<Float>) {  }
  public init(_ a: Float, _ b: Float, _ c: Float, _ d: Float) {  }
} }
extension USDValue { public struct Vec4h: @unchecked Sendable {
  private var _simd: [SIMD4<Float16>] = []; public var simd: SIMD4<Float16> { get { _simd.first ?? _missing() } set { _simd = [newValue] } }
  public var w: Float16 = 0
  public var x: Float16 = 0
  public var y: Float16 = 0
  public var z: Float16 = 0
  public init() {  }
  public init(_ a: Float16, _ b: Float16, _ c: Float16, _ d: Float16) {  }
} }
extension USDValue { public struct Vec4i: @unchecked Sendable {
  private var _simd: [SIMD4<Int32>] = []; public var simd: SIMD4<Int32> { get { _simd.first ?? _missing() } set { _simd = [newValue] } }
  public var w: Int32 = 0
  public var x: Int32 = 0
  public var y: Int32 = 0
  public var z: Int32 = 0
  public init() {  }
  public init(_ a: SIMD4<Int32>) {  }
  public init(_ a: Int, _ b: Int, _ c: Int, _ d: Int) {  }
  public init(_ a: Int32, _ b: Int32, _ c: Int32, _ d: Int32) {  }
} }
public protocol USDValueProtocol {
}
public struct USDToken: Hashable, @unchecked Sendable, Codable {
  public var string: String = ""
  public var isEmpty: Bool = false
  public var namespaceComponents: [USDToken] = []
  public init() {  }
  public init(_ a: String) {  }
  public init(namespaceComponents: [USDToken]) { self.namespaceComponents = namespaceComponents }
  public func strippingLeadingNamespace() -> USDToken { USDToken() }
  public func strippingNamespacePrefix(_ a: USDToken) -> USDToken? { nil }
  public static func isValidIdentifier(_ a: String, namespaced: Bool) -> Bool { false }
}
public struct USDTransformOperation: @unchecked Sendable {
  private var _attribute: [USDPrim.Attribute] = []; public var attribute: USDPrim.Attribute { get { _attribute.first ?? USDPrim.Attribute() } set { _attribute = [newValue] } }
  private var _baseName: [USDToken] = []; public var baseName: USDToken { get { _baseName.first ?? USDToken() } set { _baseName = [newValue] } }
  public var hasTimeSamples: Bool = false
  public var isDefined: Bool = false
  public var isInverse: Bool = false
  public var kind: USDTransformOperation.Kind? { get { nil } set {} }
  private var _name: [USDToken] = []; public var name: USDToken { get { _name.first ?? USDToken() } set { _name = [newValue] } }
  public var precision: USDTransformOperation.Precision = .double
  public var timeSamples: [USDStage.TimeCode] = []
  public init(attribute: USDPrim.Attribute, inverted: Bool) { self.attribute = attribute }
  init() {}
  public func transform(at: USDStage.TimeCode) -> USDValue.Matrix4d { USDValue.Matrix4d() }
}
extension USDTransformOperation { public enum Kind: Sendable {
  case orient
  case rotateX
  case rotateXYZ
  case rotateXZY
  case rotateY
  case rotateYXZ
  case rotateYZX
  case rotateZ
  case rotateZXY
  case rotateZYX
  case scale
  case scaleX
  case scaleY
  case scaleZ
  case transform
  case translate
  case translateX
  case translateY
  case translateZ
} }
extension USDTransformOperation { public enum Precision: Sendable {
  case double
  case float
  case half
} }
public struct USDStageComponent: @unchecked Sendable {
  public var stage: USDStage? { get { nil } set {} }
  private var _timeCode: [USDStage.TimeCode] = []; public var timeCode: USDStage.TimeCode { get { _timeCode.first ?? USDStage.TimeCode() } set { _timeCode = [newValue] } }
  public var allowsHitTesting: Bool = false
  public var rendersAutomatically: Bool = false
  public init(_ a: USDStage, timeCode: USDStage.TimeCode, allowsHitTesting: Bool) async { self.timeCode = timeCode; self.allowsHitTesting = allowsHitTesting }
  public init(allowsHitTesting: Bool) { self.allowsHitTesting = allowsHitTesting }
  init() {}
}
extension USDStageComponent { public struct RenderResult: @unchecked Sendable {
  public var errors: [USDRenderError] = []
  public var status: USDStageComponent.RenderResult.Status = .completed
  init() {}
} }
extension USDStageComponent.RenderResult { public enum Status: Sendable {
  case completed
  case failed
} }
open class USDPlayer: NSObject, @unchecked Sendable {
  public convenience init(stage: USDStage) { self.init() }
  public convenience init(stage: USDStage, gpuFamily: MTLGPUFamily) { self.init() }
  open func update(timeCode: USDStage.TimeCode) -> USDPlayer.FrameUpdate? { nil }
  open func importCustomIBLTexture(data: Data) throws -> USDPlayer.TextureData { throw _unavailable() }
}
extension USDPlayer { public struct FrameUpdate: @unchecked Sendable {
  public var deformationAdditions: [USDPlayer.DeformationID] = []
  public var deformationRemovals: [USDPlayer.DeformationID] = []
  public var deformationUpdates: [USDPlayer.DeformationID] = []
  public var errors: [USDRenderError] = []
  public var materialAdditions: [USDPlayer.MaterialID] = []
  public var materialRemovals: [USDPlayer.MaterialID] = []
  public var materialUpdates: [USDPlayer.MaterialID] = []
  public var meshAdditions: [USDPlayer.MeshID] = []
  public var meshRemovals: [USDPlayer.MeshID] = []
  public var meshUpdates: [USDPlayer.MeshID] = []
  public var textureAdditions: [USDPlayer.TextureID] = []
  public var textureRemovals: [USDPlayer.TextureID] = []
  private var _timeCode: [USDStage.TimeCode] = []; public var timeCode: USDStage.TimeCode { get { _timeCode.first ?? USDStage.TimeCode() } set { _timeCode = [newValue] } }
  init() {}
  public func takeDeformationAddition(id: USDPlayer.DeformationID) -> USDPlayer.DeformationData? { nil }
  public func takeDeformationUpdate(id: USDPlayer.DeformationID) -> USDPlayer.DeformationData.Update? { nil }
  public func takeMaterialAddition(id: USDPlayer.MaterialID) -> USDPlayer.MaterialData? { nil }
  public func takeMaterialUpdate(id: USDPlayer.MaterialID) -> USDPlayer.MaterialData.Update? { nil }
  public func takeMeshAddition(id: USDPlayer.MeshID) -> USDPlayer.MeshData? { nil }
  public func takeMeshUpdate(id: USDPlayer.MeshID) -> USDPlayer.MeshData.Update? { nil }
  public func takeTextureAddition(id: USDPlayer.TextureID) -> USDPlayer.TextureData? { nil }
} }
extension USDPlayer { public struct DeformationData: @unchecked Sendable {
  public var blendShapes: USDPlayer.DeformationData.BlendShapeData? { get { nil } set {} }
  private var _id: [USDPlayer.DeformationID] = []; public var id: USDPlayer.DeformationID { get { _id.first ?? USDPlayer.DeformationID() } set { _id = [newValue] } }
  public var renormalization: USDPlayer.DeformationData.RenormalizationData? { get { nil } set {} }
  public var skinning: USDPlayer.DeformationData.SkinningData? { get { nil } set {} }
  init() {}
} }
extension USDPlayer.DeformationData { public struct BlendShapeData: @unchecked Sendable {
  public var positionOffsets: [[SIMD3<Float>]] = []
  public var weights: [Float] = []
  init() {}
} }
extension USDPlayer.DeformationData.BlendShapeData { public struct Update: @unchecked Sendable {
  public var positionOffsets: [[SIMD3<Float>]]? = nil
  public var weights: [Float]? = nil
  init() {}
} }
extension USDPlayer.DeformationData { public struct RenormalizationData: @unchecked Sendable {
  public var vertexAdjacencies: [UInt32] = []
  public var vertexAdjacencyEndIndices: [UInt32] = []
  public var vertexIndicesPerTriangle: [UInt32] = []
  init() {}
} }
extension USDPlayer.DeformationData.RenormalizationData { public struct Update: @unchecked Sendable {
  public var vertexAdjacencies: [UInt32]? = nil
  public var vertexAdjacencyEndIndices: [UInt32]? = nil
  public var vertexIndicesPerTriangle: [UInt32]? = nil
  init() {}
} }
extension USDPlayer.DeformationData { public struct SkinningData: @unchecked Sendable {
  private var _geometryBindTransform: [float4x4] = []; public var geometryBindTransform: float4x4 { get { _geometryBindTransform.first ?? _missing() } set { _geometryBindTransform = [newValue] } }
  public var influenceJointIndices: [UInt32] = []
  public var influencePerVertexCount: UInt8 = 0
  public var influenceWeights: [Float] = []
  public var inverseBindPoses: [float4x4] = []
  public var jointTransforms: [float4x4] = []
  init() {}
} }
extension USDPlayer.DeformationData.SkinningData { public struct Update: @unchecked Sendable {
  public var geometryBindTransform: float4x4? = nil
  public var influenceJointIndices: [UInt32]? = nil
  public var influenceWeights: [Float]? = nil
  public var inverseBindPoses: [float4x4]? = nil
  public var jointTransforms: [float4x4]? = nil
  init() {}
} }
extension USDPlayer.DeformationData { public struct Update: @unchecked Sendable {
  public var blendShapes: USDPlayer.DeformationData.BlendShapeData.Update? { get { nil } set {} }
  private var _id: [USDPlayer.DeformationID] = []; public var id: USDPlayer.DeformationID { get { _id.first ?? USDPlayer.DeformationID() } set { _id = [newValue] } }
  public var renormalization: USDPlayer.DeformationData.RenormalizationData.Update? { get { nil } set {} }
  public var skinning: USDPlayer.DeformationData.SkinningData.Update? { get { nil } set {} }
  init() {}
} }
extension USDPlayer { public struct DeformationID: @unchecked Sendable {
  init() {}
} }
extension USDPlayer { public struct MaterialData: @unchecked Sendable {
  public var assignedTextures: [String : USDPlayer.TextureID] = [:]
  private var _id: [USDPlayer.MaterialID] = []; public var id: USDPlayer.MaterialID { get { _id.first ?? USDPlayer.MaterialID() } set { _id = [newValue] } }
  public var primPath: String = ""
  init() {}
} }
extension USDPlayer.MaterialData { public struct Update: @unchecked Sendable {
  public var assignedTextures: [String : USDPlayer.TextureID]? = nil
  private var _id: [USDPlayer.MaterialID] = []; public var id: USDPlayer.MaterialID { get { _id.first ?? USDPlayer.MaterialID() } set { _id = [newValue] } }
  init() {}
} }
extension USDPlayer { public struct MaterialID: @unchecked Sendable {
  init() {}
} }
extension USDPlayer { public struct MeshData: @unchecked Sendable {
  public var assignedMaterials: [USDPlayer.MaterialID] = []
  private var _id: [USDPlayer.MeshID] = []; public var id: USDPlayer.MeshID { get { _id.first ?? USDPlayer.MeshID() } set { _id = [newValue] } }
  public var indexData: Data = Data()
  public var instanceTransforms: [float4x4] = []
  public var meshType: USDPlayer.MeshData.MeshType = .rigid
  public var primPath: String = ""
  public var vertexData: [Data] = []
  init() {}
} }
extension USDPlayer.MeshData { public struct Update: @unchecked Sendable {
  public var assignedMaterials: [USDPlayer.MaterialID]? = nil
  private var _id: [USDPlayer.MeshID] = []; public var id: USDPlayer.MeshID { get { _id.first ?? USDPlayer.MeshID() } set { _id = [newValue] } }
  public var indexData: Data? = nil
  public var instanceTransforms: [float4x4]? = nil
  public var meshType: USDPlayer.MeshData.MeshType? { get { nil } set {} }
  public var vertexData: [Data]? = nil
  init() {}
} }
extension USDPlayer.MeshData { public enum MeshType: Sendable {
  case deformable(USDPlayer.DeformationID)
  case rigid
} }
extension USDPlayer { public struct MeshID: @unchecked Sendable {
  init() {}
} }
extension USDPlayer { public struct TextureData: @unchecked Sendable {
  public var assetPath: String = ""
  public var data: Data = Data()
  private var _id: [USDPlayer.TextureID] = []; public var id: USDPlayer.TextureID { get { _id.first ?? USDPlayer.TextureID() } set { _id = [newValue] } }
  public var layout: [USDPlayer.TextureLevelInfo] = []
  init() {}
} }
extension USDPlayer { public struct TextureID: @unchecked Sendable {
  init() {}
} }
extension USDPlayer { public struct TextureLevelInfo: @unchecked Sendable {
  public var byteCountPerImage: Int = 0
  public var byteCountPerRow: Int = 0
  public var dataOffset: Int = 0
  init() {}
} }
public struct USDRenderError: Swift.Error, @unchecked Sendable, LocalizedError {
  public var errorDescription: String? = nil
  init() {}
}
public struct USDArray<Element>: @unchecked Sendable {
  public init() {  }
  public init(_ a: some Sequence<Element>) {  }
  public init(_ a: some Sequence<Int>) {  }
  public init(_ a: some Sequence<UInt>) {  }
  public init(arrayLiteral: UInt...) {  }
  public init(arrayLiteral: Int...) {  }
  public func append(_ a: Element) {  }
}
