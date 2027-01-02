// As in MetalKit.swift: layers of an Objective-C class that derives from this one
@_silgen_name("SIMMakeMetalLayer") private func make(_ type: AnyClass) -> Unmanaged<AnyObject>
public protocol _CAMetalLayerMaking {}
extension CAMetalLayer: _CAMetalLayerMaking {}
extension _CAMetalLayerMaking {
  public init() { self = make(Self.self as! AnyClass).takeRetainedValue() as! Self }
}
