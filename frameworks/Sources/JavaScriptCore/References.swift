import Foundation
@_implementationOnly import CJavaScript

// The parts of JavaScriptCore's C interface that apps use beside its classes
public typealias JSValueRef = OpaquePointer
public typealias JSObjectRef = OpaquePointer
public typealias JSContextRef = OpaquePointer
public typealias JSGlobalContextRef = OpaquePointer

extension JSContext {
  /// Good for as long as the context is there
  public var jsGlobalContextRef: JSGlobalContextRef! { OpaquePointer(Unmanaged.passUnretained(self).toOpaque()) }
  static func from(_ ref: JSContextRef) -> JSContext { Unmanaged<JSContext>.fromOpaque(UnsafeRawPointer(ref)).takeUnretainedValue() }
}
extension JSValue {
  public convenience init!(jsValueRef value: JSValueRef!, in context: JSContext!) { self.init(owned: context.use { js_retain(context.raw, value)! }, context) }
  public var jsValueRef: JSValueRef! { context.give(raw) }
  /// A value that belongs to no script
  public override convenience init() { self.init(undefinedIn: JSContext()) }
}

public func JSContextGetGlobalContext(_ context: JSContextRef!) -> JSGlobalContextRef! { context }
public func JSContextGetGlobalObject(_ context: JSContextRef!) -> JSObjectRef! { JSContext.from(context).globalObject.jsValueRef }
/// Values live as long as their context here, so there is nothing to protect.
public func JSValueProtect(_ context: JSContextRef!, _ value: JSValueRef!) {}
public func JSValueUnprotect(_ context: JSContextRef!, _ value: JSValueRef!) {}
public func JSObjectMakeDeferredPromise(_ context: JSContextRef!, _ resolve: UnsafeMutablePointer<JSObjectRef?>!, _ reject: UnsafeMutablePointer<JSObjectRef?>!,
                                        _ exception: UnsafeMutablePointer<JSValueRef?>!) -> JSObjectRef! {
  let context = JSContext.from(context)
  return JSValue(newPromiseIn: context) { resolve?.pointee = $0?.jsValueRef; reject?.pointee = $1?.jsValueRef }.jsValueRef
}
