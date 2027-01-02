// Swift doesn't see the initializers that an Objective-C subclass inherits from a class in Swift. A protocol's reach any subclass (see WebKit.swift).
@_silgen_name("SIMMakeMetalView") private func make(_ type: AnyClass, _ frame: UnsafePointer<CGRect>, _ device: (any MTLDevice)?) -> Unmanaged<AnyObject>
@MainActor @preconcurrency public protocol _MTKViewMaking {}
extension MTKView: _MTKViewMaking {}
extension _MTKViewMaking {
  public init(frame: CGRect, device: (any MTLDevice)?) {
    self = withUnsafePointer(to: frame) { make(Self.self as! AnyClass, $0, device).takeRetainedValue() as! Self }
  }
}
