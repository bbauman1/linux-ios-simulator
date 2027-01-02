// Objective-C code makes these with class methods, which Swift has as init().
import Metal
import UIKit

extension SKRenderer { @objc(rendererWithDevice:) public class func _objc_make(_ d: any MTLDevice) -> SKRenderer { SKRenderer(device: d) } }
extension SKNode { @objc(node) public class func _objc_make() -> Self { unsafeBitCast((self as NSObject.Type).init(), to: Self.self) } }
// A child of the class, also one written in Objective-C, gets one of its own kind. Swift can't cast to those.
@objc private protocol _MakeScene { @objc(initWithSize:) init(size: CGSize) }
@objc private protocol _MakeImage { @objc(initWithImageNamed:) init(imageNamed: String) }
@objc private protocol _MakeTexture { @objc(initWithTexture:) init(texture: SKTexture?) }
@objc private protocol _MakeColor { @objc(initWithColor:size:) init(color: UIColor, size: CGSize) }
@objc private protocol _MakeLabel { @objc(initWithFontNamed:) init(fontNamed: String?) }
private func maker<T>(_ c: AnyClass, _ t: T.Type) -> T { unsafeBitCast(c, to: t) }
extension SKScene { @objc(sceneWithSize:) public class func _objc_make(_ s: CGSize) -> Self { unsafeBitCast(maker(self, (any _MakeScene.Type).self).init(size: s), to: Self.self) } }
extension SKSpriteNode {
  @objc(spriteNodeWithImageNamed:) public class func _objc_make(_ n: String) -> Self { unsafeBitCast(maker(self, (any _MakeImage.Type).self).init(imageNamed: n), to: Self.self) }
  @objc(spriteNodeWithTexture:) public class func _objc_make(texture t: SKTexture?) -> Self { unsafeBitCast(maker(self, (any _MakeTexture.Type).self).init(texture: t), to: Self.self) }
  @objc(spriteNodeWithColor:size:) public class func _objc_make(_ c: UIColor, _ s: CGSize) -> Self { unsafeBitCast(maker(self, (any _MakeColor.Type).self).init(color: c, size: s), to: Self.self) }
}
extension SKLabelNode {
  @objc(labelNodeWithFontNamed:) public class func _objc_make(font n: String?) -> Self { unsafeBitCast(maker(self, (any _MakeLabel.Type).self).init(fontNamed: n), to: Self.self) }
}
extension SKNode {
  @objc(nodeWithFileNamed:) public class func _objc_make(file n: String) -> SKNode? { SceneArchive.load(n, as: self) }
  @objc(nodeWithFileNamed:securelyWithClasses:andError:) public class func _objc_make(file n: String, classes: Set<NSObject>, error: NSErrorPointer) -> SKNode? {
    let node = SceneArchive.load(n, as: self); if node == nil { error?.pointee = CocoaError(.fileReadCorruptFile) as NSError }; return node
  }
}
extension SKWarpGeometryGrid {
  // Arrays of vector_float2, or NULL for an even grid
  private class func read(_ p: UnsafeRawPointer?, _ count: Int) -> [SIMD2<Float>] { p.map { p in (0..<count).map { p.load(fromByteOffset: $0 * 8, as: SIMD2<Float>.self) } } ?? [] }
  @objc(initWithColumns:rows:sourcePositions:destPositions:) public convenience init(_objc_columns c: Int, rows r: Int, from: UnsafeRawPointer?, to: UnsafeRawPointer?) {
    let count = (max(c, 1) + 1) * (max(r, 1) + 1); self.init(columns: c, rows: r, sourcePositions: Self.read(from, count), destinationPositions: Self.read(to, count))
  }
  @objc(gridWithColumns:rows:sourcePositions:destPositions:) public class func _objc_make(_ c: Int, _ r: Int, _ from: UnsafeRawPointer?, _ to: UnsafeRawPointer?) -> SKWarpGeometryGrid { SKWarpGeometryGrid(_objc_columns: c, rows: r, from: from, to: to) }
  @objc(grid) public class func _objc_make() -> SKWarpGeometryGrid { SKWarpGeometryGrid(columns: 1, rows: 1) }
  @objc(gridByReplacingSourcePositions:) public func _objc_from(_ p: UnsafeRawPointer) -> SKWarpGeometryGrid { replacingBySourcePositions(positions: Self.read(p, vertexCount)) }
  @objc(gridByReplacingDestPositions:) public func _objc_to(_ p: UnsafeRawPointer) -> SKWarpGeometryGrid { replacingByDestinationPositions(positions: Self.read(p, vertexCount)) }
}
extension UITouch {
  @objc(locationInNode:) public func _objc_location(_ n: SKNode) -> CGPoint { location(in: n) }
  @objc(previousLocationInNode:) public func _objc_previous(_ n: SKNode) -> CGPoint { previousLocation(in: n) }
}
// Swift doesn't see the initializers that an Objective-C subclass inherits from a class in Swift. A protocol's reach any subclass (see WebKit.swift).
@MainActor @preconcurrency public protocol _SKSceneMaking {}
extension SKScene: _SKSceneMaking {}
extension _SKSceneMaking { public init(size: CGSize) { self = unsafeBitCast(maker(Self.self as! AnyClass, (any _MakeScene.Type).self).init(size: size) as AnyObject, to: Self.self) } }
@MainActor @preconcurrency public protocol _SKSpriteMaking {}
extension SKSpriteNode: _SKSpriteMaking {}
extension _SKSpriteMaking {
  public init(imageNamed name: String) { self = unsafeBitCast(maker(Self.self as! AnyClass, (any _MakeImage.Type).self).init(imageNamed: name) as AnyObject, to: Self.self) }
  public init(texture: SKTexture?) { self = unsafeBitCast(maker(Self.self as! AnyClass, (any _MakeTexture.Type).self).init(texture: texture) as AnyObject, to: Self.self) }
  public init(color: UIColor, size: CGSize) { self = unsafeBitCast(maker(Self.self as! AnyClass, (any _MakeColor.Type).self).init(color: color, size: size) as AnyObject, to: Self.self) }
}
