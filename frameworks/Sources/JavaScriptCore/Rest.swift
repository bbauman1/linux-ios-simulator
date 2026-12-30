// Names of JavaScriptCore that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("JavaScriptCore: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("JavaScriptCore: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension JSVirtualMachine {
}
extension JSContext {
}
extension JSValue {
  public func compare(_ a: Double) -> JSRelationCondition { _idle(); return .equal }
  public func compare(_ a: JSValue) -> JSRelationCondition { _idle(); return .equal }
  public func compare(_ a: UInt64) -> JSRelationCondition { _idle(); return .equal }
  public func compare(_ a: Int64) -> JSRelationCondition { _idle(); return .equal }
  public func toInt64() -> Int64 { _idle(); return 0 }
  public func toUInt64() -> UInt64 { _idle(); return 0 }
}
extension JSManagedValue {
}
public struct JSType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct JSClassDefinition: @unchecked Sendable {
  public var className: UnsafePointer<CChar>! = nil
  public var version: Int32 = 0
  public var staticValues: UnsafePointer<JSStaticValue>! = nil
  public var staticFunctions: UnsafePointer<JSStaticFunction>! = nil
  public init() {  }
}
public struct JSStaticValue: @unchecked Sendable {
  public var name: UnsafePointer<CChar>! = nil
  public init() {  }
}
public struct JSStaticFunction: @unchecked Sendable {
  public var name: UnsafePointer<CChar>! = nil
  public init() {  }
}
public struct JSTypedArrayType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public enum JSRelationCondition: UInt32, Sendable {
  case equal
  case greaterThan
  case lessThan
  case undefined
}
// let kJSTypeUndefined: JSType
// let kJSTypeNull: JSType
// let kJSTypeBoolean: JSType
// let kJSTypeNumber: JSType
// let kJSTypeString: JSType
// let kJSTypeObject: JSType
// let kJSTypeSymbol: JSType
// let kJSClassDefinitionEmpty: JSClassDefinition
public let kJSClassAttributeNone: Int = 0
public let kJSClassAttributeNoAutomaticPrototype: Int = 0
public let kJSPropertyAttributeNone: Int = 0
public let kJSPropertyAttributeReadOnly: Int = 0
public let kJSPropertyAttributeDontEnum: Int = 0
public let kJSPropertyAttributeDontDelete: Int = 0
// let kJSTypedArrayTypeNone: JSTypedArrayType
// let kJSTypedArrayTypeArrayBuffer: JSTypedArrayType
// let kJSTypedArrayTypeInt8Array: JSTypedArrayType
// let kJSTypedArrayTypeInt16Array: JSTypedArrayType
// let kJSTypedArrayTypeInt32Array: JSTypedArrayType
// let kJSTypedArrayTypeBigInt64Array: JSTypedArrayType
// let kJSTypedArrayTypeUint8Array: JSTypedArrayType
// let kJSTypedArrayTypeUint8ClampedArray: JSTypedArrayType
// let kJSTypedArrayTypeUint16Array: JSTypedArrayType
// let kJSTypedArrayTypeUint32Array: JSTypedArrayType
// let kJSTypedArrayTypeBigUint64Array: JSTypedArrayType
// let kJSTypedArrayTypeFloat32Array: JSTypedArrayType
// let kJSTypedArrayTypeFloat64Array: JSTypedArrayType
public let JSC_OBJC_API_ENABLED: Int32 = 0
// let kJSTypeBigInt: JSType
