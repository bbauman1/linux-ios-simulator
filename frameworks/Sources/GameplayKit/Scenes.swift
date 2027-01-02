@_exported import SceneKit
import simd
@_exported import SpriteKit
import UIKit

// What joins GameplayKit to SpriteKit, SceneKit and UIKit

extension SKNode {
    public var entity: GKEntity? { get { _entity as? GKEntity } set { _entity = newValue } }
    public class func obstacles(fromNodeBounds nodes: [SKNode]) -> [GKPolygonObstacle] { obstacles(nodes, .bounds) }
    public class func obstacles(fromNodePhysicsBodies nodes: [SKNode]) -> [GKPolygonObstacle] { obstacles(nodes, .body) }
    /// Accuracy goes from 0, a few corners, to 1.
    public class func obstacles(fromSpriteTextures sprites: [SKNode], accuracy: Float) -> [GKPolygonObstacle] { obstacles(sprites, .texture(accuracy)) }
    private class func obstacles(_ nodes: [SKNode], _ kind: _Outline) -> [GKPolygonObstacle] {
        nodes.compactMap { let p = $0._outline(kind).map { SIMD2(Float($0.x), Float($0.y)) }; return p.isEmpty ? nil : GKPolygonObstacle(points: p) }
    }
}
extension SKTexture {
    /// A picture of the noise in the colors of its gradient, with y upwards
    public convenience init(noiseMap: GKNoiseMap) { self.init(cgImage: noiseMap.picture()) }
}
extension GKNoiseMap {
    fileprivate func picture() -> CGImage {
        let w = Int(sampleCount.x), h = Int(sampleCount.y); var bytes = [UInt8](repeating: 0, count: w * h * 4)
        for y in 0..<h { for x in 0..<w {
            let c = _noise._color(Double(value(at: .init(Int32(x), Int32(h - 1 - y))))), a = min(max(c.w, 0), 1), at = (y * w + x) * 4
            for i in 0..<3 { bytes[at + i] = UInt8(min(max(c[i], 0), 1) * a * 255 + 0.5) }; bytes[at + 3] = UInt8(a * 255 + 0.5)
        } }
        return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    }
}
extension GKNoise {
    /// The colors for values from -1 to 1. Values between two of them get a mix.
    public var gradientColors: [NSNumber: UIColor] {
        get { Dictionary(_gradient.map { (NSNumber(value: $0.at), UIColor(red: $0.color.x, green: $0.color.y, blue: $0.color.z, alpha: $0.color.w)) }, uniquingKeysWith: { $1 }) }
        set { _gradient = newValue.map { at, color in var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0; color.getRed(&r, green: &g, blue: &b, alpha: &a); return (at.doubleValue, SIMD4(Double(r), Double(g), Double(b), Double(a))) }.sorted { $0.at < $1.at } }
    }
    public convenience init(_ noiseSource: GKNoiseSource, gradientColors: [NSNumber: UIColor]) { self.init(noiseSource); self.gradientColors = gradientColors }
    /*@nonobjc*/ public convenience init(noiseSource: GKNoiseSource, gradientColors: [NSNumber: UIColor]) { self.init(noiseSource); self.gradientColors = gradientColors }
}

/// Ties a SpriteKit node to an entity. As the delegate of an agent it moves the node with it.
open class GKSKNodeComponent: GKComponent, GKAgentDelegate {
    open var node: SKNode
    public init(node: SKNode) { self.node = node; super.init() }
    public override init() { node = SKNode(); super.init() }
    public required init?(coder: NSCoder) { nil }
    open override func didAddToEntity() { super.didAddToEntity(); MainActor.assumeIsolated { node.entity = entity } }
    open override func willRemoveFromEntity() { super.willRemoveFromEntity(); MainActor.assumeIsolated { node.entity = nil } }
    open func agentWillUpdate(_ agent: GKAgent) {
        guard let agent = agent as? GKAgent2D else { return }
        MainActor.assumeIsolated { agent.position = .init(Float(node.position.x), Float(node.position.y)); agent.rotation = Float(node.zRotation) }
    }
    open func agentDidUpdate(_ agent: GKAgent) {
        guard let agent = agent as? GKAgent2D else { return }
        MainActor.assumeIsolated { node.position = CGPoint(x: CGFloat(agent.position.x), y: CGFloat(agent.position.y)); node.zRotation = CGFloat(agent.rotation) }
    }
}
/// Ties a SceneKit node to an entity.
open class GKSCNNodeComponent: GKComponent, GKAgentDelegate {
    open var node: SCNNode
    public init(node: SCNNode) { self.node = node; super.init() }
    public required init?(coder: NSCoder) { nil }
    open override func didAddToEntity() { super.didAddToEntity(); node.entity = entity }
    open override func willRemoveFromEntity() { super.willRemoveFromEntity(); node.entity = nil }
    open func agentWillUpdate(_ agent: GKAgent) { (agent as? GKAgent3D)?.position = node.simdPosition }
    open func agentDidUpdate(_ agent: GKAgent) { if let agent = agent as? GKAgent3D { node.simdPosition = agent.position } }
}
extension SCNNode { public var entity: GKEntity? { get { _entity as? GKEntity } set { _entity = newValue } } }

@MainActor public protocol GKSceneRootNodeType: AnyObject {}
extension SKScene: GKSceneRootNodeType {}
extension SCNScene: GKSceneRootNodeType {}

/// A scene from Xcode's editor, with entities and graphs. Those that the editor made aren't read from the file yet: an app starts without them.
@MainActor open class GKScene: NSObject {
    open private(set) var entities: [GKEntity] = [], graphs: [String: GKGraph] = [:]
    open var rootNode: (any GKSceneRootNodeType)?
    public nonisolated override init() { super.init() }
    public convenience init?(fileNamed filename: String) { guard let scene = SKScene(fileNamed: filename) else { return nil }; self.init(); rootNode = scene }
    public convenience init?(fileNamed filename: String, rootNode: any GKSceneRootNodeType) { self.init(); self.rootNode = rootNode }
    open func addEntity(_ entity: GKEntity) { if !entities.contains(where: { $0 === entity }) { entities.append(entity) } }
    open func removeEntity(_ entity: GKEntity) { entities.removeAll { $0 === entity } }
    open func addGraph(_ graph: GKGraph, name: String) { graphs[name] = graph }
    open func removeGraph(_ name: String) { graphs[name] = nil }
}

extension SKTileMapNode {
    /// One map for each group of the set. A tile lies in the map whose stretch between two thresholds holds the noise there.
    public class func tileMapNodes(tileSet: SKTileSet, columns: Int, rows: Int, tileSize: CGSize, from noiseMap: GKNoiseMap, tileTypeNoiseMapThresholds thresholds: [NSNumber]) -> [SKTileMapNode] {
        let limits = thresholds.map(\.floatValue)
        return tileSet.tileGroups.enumerated().map { n, group in
            let map = SKTileMapNode(tileSet: tileSet, columns: columns, rows: rows, tileSize: tileSize), one = group.rules.count < 2
            map.enableAutomapping = false
            for row in 0..<rows { for column in 0..<columns where limits.prefix(tileSet.tileGroups.count - 1).filter({ noiseMap.value(at: vector_int2(Int32(column), Int32(row))) >= $0 }).count >= n {
                map.setTileGroup(group, forColumn: column, row: row)
            } }
            map.enableAutomapping = true
            if !one { map._simFit() }
            return map
        }
    }
}
