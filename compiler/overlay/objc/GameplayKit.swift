// What Objective-C has in another form than Swift: lists as C arrays, classes as arguments, and the classes that are generic in Swift.
// Those have the plain class of the same name here, which keeps one of Swift's inside.
import simd
import UIKit

private func list<T>(_ p: UnsafeRawPointer, _ n: Int, _ t: T.Type) -> [T] { (0..<n).map { p.load(fromByteOffset: $0 * MemoryLayout<T>.stride, as: t) } }
private func deep(_ p: [SIMD2<Float>]) -> [SIMD3<Float>] { p.map { SIMD3($0.x, $0.y, 0) } }

extension GKState { @objc(state) public class func _objc_make() -> Self { unsafeBitCast((self as NSObject.Type).init(), to: Self.self) } }
extension GKStateMachine {
  @objc(stateForClass:) public func _objc_state(_ c: AnyClass) -> GKState? { _state(c) }
}
extension GKEntity {
  @objc(entity) public class func _objc_make() -> Self { unsafeBitCast((self as NSObject.Type).init(), to: Self.self) }
  @objc(componentForClass:) public func _objc_component(_ c: AnyClass) -> GKComponent? { components.first { type(of: $0) == c } }
  @objc(removeComponentForClass:) public func _objc_remove(_ c: AnyClass) { _remove(c) }
}
extension GKPolygonObstacle {
  @objc(initWithPoints:count:) public convenience init(_objc_points p: UnsafeRawPointer, count: Int) { self.init(points: list(p, count, SIMD2<Float>.self)) }
  @objc(obstacleWithPoints:count:) public class func _objc_make(_ p: UnsafeRawPointer, _ count: Int) -> GKPolygonObstacle { GKPolygonObstacle(_objc_points: p, count: count) }
}
extension GKPath {
  @objc(initWithPoints:count:radius:cyclical:) public convenience init(_objc_points p: UnsafeRawPointer, count: Int, radius: Float, cyclical: Bool) { self.init(points: deep(list(p, count, SIMD2<Float>.self)), radius: radius, cyclical: cyclical) }
  @objc(initWithFloat3Points:count:radius:cyclical:) public convenience init(_objc_deep p: UnsafeRawPointer, count: Int, radius: Float, cyclical: Bool) { self.init(points: list(p, count, SIMD3<Float>.self), radius: radius, cyclical: cyclical) }
  @objc(pathWithPoints:count:radius:cyclical:) public class func _objc_make(_ p: UnsafeRawPointer, _ count: Int, _ radius: Float, _ cyclical: Bool) -> GKPath { GKPath(_objc_points: p, count: count, radius: radius, cyclical: cyclical) }
  @objc(pathWithFloat3Points:count:radius:cyclical:) public class func _objc_make(deep p: UnsafeRawPointer, _ count: Int, _ radius: Float, _ cyclical: Bool) -> GKPath { GKPath(_objc_deep: p, count: count, radius: radius, cyclical: cyclical) }
}
extension GKBehavior {   // and GKCompositeBehavior, whose parts are behaviors instead of goals
  @objc(objectAtIndexedSubscript:) public func _objc_at(_ i: Int) -> NSObject { (self as? GKCompositeBehavior)?[i] ?? self[i] }
  @objc(objectForKeyedSubscript:) public func _objc_weight(_ part: NSObject) -> NSNumber? { if let me = self as? GKCompositeBehavior, let part = part as? GKBehavior { return me[part] }; return (part as? GKGoal).flatMap { self[$0] } }
  @objc(setObject:forKeyedSubscript:) public func _objc_set(_ w: NSNumber, _ part: NSObject) { if let me = self as? GKCompositeBehavior, let part = part as? GKBehavior { me[part] = w } else if let part = part as? GKGoal { self[part] = w } }
}

@objc(GKComponentSystem) public final class _GKComponentSystem: NSObject {
  private let inside: GKComponentSystem<GKComponent>
  @objc(initWithComponentClass:) public init(_ c: AnyClass) { inside = GKComponentSystem(componentClass: c); super.init() }
  @objc public var componentClass: AnyClass { inside.componentClass }
  @objc public var components: [GKComponent] { inside.components }
  @objc(addComponent:) public func add(_ c: GKComponent) { inside.addComponent(c) }
  @objc(addComponentWithEntity:) public func add(from e: GKEntity) { inside.addComponent(foundIn: e) }
  @objc(removeComponent:) public func remove(_ c: GKComponent) { inside.removeComponent(c) }
  @objc(removeComponentWithEntity:) public func remove(from e: GKEntity) { inside.removeComponent(foundIn: e) }
  @objc(updateWithDeltaTime:) public func update(_ t: TimeInterval) { inside.update(deltaTime: t) }
  @objc(objectAtIndexedSubscript:) public func at(_ i: Int) -> GKComponent { inside[i] }
  @objc(classForGenericArgumentAtIndex:) public func argument(_ i: Int) -> AnyClass { GKComponent.self }
}

@objc(GKGridGraph) public final class _GKGridGraph: GKGraph {
  private let inside: GKGridGraph<GKGridGraphNode>
  @objc(initFromGridStartingAt:width:height:diagonalsAllowed:) public init(_ at: vector_int2, width: Int32, height: Int32, diagonals: Bool) {
    inside = GKGridGraph(fromGridStartingAt: at, width: width, height: height, diagonalsAllowed: diagonals); super.init(inside.nodes!)
  }
  public required init?(coder: NSCoder) { nil }
  @objc(graphFromGridStartingAt:width:height:diagonalsAllowed:) public class func make(_ at: vector_int2, _ w: Int32, _ h: Int32, _ d: Bool) -> _GKGridGraph { _GKGridGraph(at, width: w, height: h, diagonals: d) }
  @objc public var gridOrigin: vector_int2 { inside.gridOrigin }
  @objc public var gridWidth: Int { inside.gridWidth }
  @objc public var gridHeight: Int { inside.gridHeight }
  @objc public var diagonalsAllowed: Bool { inside.diagonalsAllowed }
  public override func add(_ n: [GKGraphNode]) { super.add(n); inside.add(n) }
  public override func remove(_ n: [GKGraphNode]) { super.remove(n); inside.remove(n) }
  @objc(nodeAtGridPosition:) public func node(_ p: vector_int2) -> GKGridGraphNode? { inside.node(atGridPosition: p) }
  @objc(connectNodeToAdjacentNodes:) public func connect(_ n: GKGridGraphNode) { inside.connectToAdjacentNodes(node: n) }
  @objc(classForGenericArgumentAtIndex:) public func argument(_ i: Int) -> AnyClass { GKGridGraphNode.self }
}

@objc(GKObstacleGraph) public final class _GKObstacleGraph: GKGraph {
  private let inside: GKObstacleGraph<GKGraphNode2D>
  @objc(initWithObstacles:bufferRadius:) public init(_ o: [GKPolygonObstacle], radius: Float) { inside = GKObstacleGraph(obstacles: o, bufferRadius: radius); super.init([]) }
  public required init?(coder: NSCoder) { nil }
  @objc(graphWithObstacles:bufferRadius:) public class func make(_ o: [GKPolygonObstacle], _ r: Float) -> _GKObstacleGraph { _GKObstacleGraph(o, radius: r) }
  public override var nodes: [GKGraphNode]? { inside.nodes }
  public override func add(_ n: [GKGraphNode]) { inside.add(n) }
  public override func remove(_ n: [GKGraphNode]) { inside.remove(n) }
  @objc public var obstacles: [GKPolygonObstacle] { inside.obstacles }
  @objc public var bufferRadius: Float { inside.bufferRadius }
  @objc public func addObstacles(_ o: [GKPolygonObstacle]) { inside.addObstacles(o) }
  @objc public func removeObstacles(_ o: [GKPolygonObstacle]) { inside.removeObstacles(o) }
  @objc public func removeAllObstacles() { inside.removeAllObstacles() }
  @objc(nodesForObstacle:) public func nodes(_ o: GKPolygonObstacle) -> [GKGraphNode2D] { inside.nodes(for: o) }
  @objc(connectNodeUsingObstacles:) public func connect(_ n: GKGraphNode2D) { inside.connectUsingObstacles(node: n) }
  @objc(connectNodeUsingObstacles:ignoringObstacles:) public func connect(_ n: GKGraphNode2D, ignoring o: [GKPolygonObstacle]) { inside.connectUsingObstacles(node: n, ignoring: o) }
  @objc(connectNodeUsingObstacles:ignoringBufferRadiusOfObstacles:) public func connect(_ n: GKGraphNode2D, near o: [GKPolygonObstacle]) { inside.connectUsingObstacles(node: n, ignoringBufferRadiusOf: o) }
  @objc(lockConnectionFromNode:toNode:) public func lock(_ a: GKGraphNode2D, _ b: GKGraphNode2D) { inside.lockConnection(from: a, to: b) }
  @objc(unlockConnectionFromNode:toNode:) public func unlock(_ a: GKGraphNode2D, _ b: GKGraphNode2D) { inside.unlockConnection(from: a, to: b) }
  @objc(isConnectionLockedFromNode:toNode:) public func isLocked(_ a: GKGraphNode2D, _ b: GKGraphNode2D) -> Bool { inside.isConnectionLocked(from: a, to: b) }
  @objc(classForGenericArgumentAtIndex:) public func argument(_ i: Int) -> AnyClass { GKGraphNode2D.self }
}

@objc(GKMeshGraph) public final class _GKMeshGraph: GKGraph {
  private let inside: GKMeshGraph<GKGraphNode2D>
  @objc(initWithBufferRadius:minCoordinate:maxCoordinate:) public init(_ r: Float, low: vector_float2, high: vector_float2) { inside = GKMeshGraph(bufferRadius: r, minCoordinate: low, maxCoordinate: high); super.init([]) }
  public required init?(coder: NSCoder) { nil }
  @objc(graphWithBufferRadius:minCoordinate:maxCoordinate:) public class func make(_ r: Float, _ low: vector_float2, _ high: vector_float2) -> _GKMeshGraph { _GKMeshGraph(r, low: low, high: high) }
  public override var nodes: [GKGraphNode]? { inside.nodes }
  public override func add(_ n: [GKGraphNode]) { inside.add(n) }
  public override func remove(_ n: [GKGraphNode]) { inside.remove(n) }
  @objc public var obstacles: [GKPolygonObstacle] { inside.obstacles }
  @objc public var bufferRadius: Float { inside.bufferRadius }
  @objc public var triangulationMode: GKMeshGraphTriangulationMode { get { inside.triangulationMode } set { inside.triangulationMode = newValue } }
  @objc public var triangleCount: Int { inside.triangleCount }
  @objc public func addObstacles(_ o: [GKPolygonObstacle]) { inside.addObstacles(o) }
  @objc public func removeObstacles(_ o: [GKPolygonObstacle]) { inside.removeObstacles(o) }
  @objc(connectNodeUsingObstacles:) public func connect(_ n: GKGraphNode2D) { inside.connectUsingObstacles(node: n) }
  @objc public func triangulate() { inside.triangulate() }
  @objc(triangleAtIndex:) public func triangle(_ i: Int) -> _GKTriangle { _GKTriangle(points: inside.triangle(at: i).points) }
  @objc(classForGenericArgumentAtIndex:) public func argument(_ i: Int) -> AnyClass { GKGraphNode2D.self }
}

@objc(GKQuadtree) public final class _GKQuadtree: NSObject {
  private let inside: GKQuadtree<NSObject>
  @objc(initWithBoundingQuad:minimumCellSize:) public init(_ q: _GKQuad, least: Float) { inside = GKQuadtree(boundingQuad: GKQuad(quadMin: q.quadMin, quadMax: q.quadMax), minimumCellSize: least); super.init() }
  @objc(quadtreeWithBoundingQuad:minimumCellSize:) public class func make(_ q: _GKQuad, _ least: Float) -> _GKQuadtree { _GKQuadtree(q, least: least) }
  @objc(addElement:withPoint:) @discardableResult public func add(_ e: NSObject, _ p: vector_float2) -> GKQuadtreeNode { inside.add(e, at: p) }
  @objc(addElement:withQuad:) @discardableResult public func add(_ e: NSObject, in q: _GKQuad) -> GKQuadtreeNode { inside.add(e, in: GKQuad(quadMin: q.quadMin, quadMax: q.quadMax)) }
  @objc(removeElement:) @discardableResult public func remove(_ e: NSObject) -> Bool { inside.remove(e) }
  @objc(removeElement:withNode:) @discardableResult public func remove(_ e: NSObject, _ n: GKQuadtreeNode) -> Bool { inside.remove(e, using: n) }
  @objc(elementsAtPoint:) public func elements(_ p: vector_float2) -> [NSObject] { inside.elements(at: p) }
  @objc(elementsInQuad:) public func elements(in q: _GKQuad) -> [NSObject] { inside.elements(in: GKQuad(quadMin: q.quadMin, quadMax: q.quadMax)) }
}
extension GKQuadtreeNode { @objc(quad) public var _objc_quad: _GKQuad { _GKQuad(quadMin: quad.quadMin, quadMax: quad.quadMax) } }

@objc(GKOctree) public final class _GKOctree: NSObject {
  private let inside: GKOctree<NSObject>
  @objc(initWithBoundingBox:minimumCellSize:) public init(_ b: _GKBox, least: Float) { inside = GKOctree(boundingBox: GKBox(boxMin: b.boxMin, boxMax: b.boxMax), minimumCellSize: least); super.init() }
  @objc(octreeWithBoundingBox:minimumCellSize:) public class func make(_ b: _GKBox, _ least: Float) -> _GKOctree { _GKOctree(b, least: least) }
  @objc(addElement:withPoint:) @discardableResult public func add(_ e: NSObject, _ p: vector_float3) -> GKOctreeNode { inside.add(e, at: p) }
  @objc(addElement:withBox:) @discardableResult public func add(_ e: NSObject, in b: _GKBox) -> GKOctreeNode { inside.add(e, in: GKBox(boxMin: b.boxMin, boxMax: b.boxMax)) }
  @objc(removeElement:) @discardableResult public func remove(_ e: NSObject) -> Bool { inside.remove(e) }
  @objc(removeElement:withNode:) @discardableResult public func remove(_ e: NSObject, _ n: GKOctreeNode) -> Bool { inside.remove(e, using: n) }
  @objc(elementsAtPoint:) public func elements(_ p: vector_float3) -> [NSObject] { inside.elements(at: p) }
  @objc(elementsInBox:) public func elements(in b: _GKBox) -> [NSObject] { inside.elements(in: GKBox(boxMin: b.boxMin, boxMax: b.boxMax)) }
}
extension GKOctreeNode { @objc(box) public var _objc_box: _GKBox { _GKBox(boxMin: box.boxMin, boxMax: box.boxMax) } }

@objc(GKRTree) public final class _GKRTree: NSObject {
  private let inside: GKRTree<NSObject>
  @objc(initWithMaxNumberOfChildren:) public init(_ n: Int) { inside = GKRTree(maxNumberOfChildren: n); super.init() }
  @objc(treeWithMaxNumberOfChildren:) public class func make(_ n: Int) -> _GKRTree { _GKRTree(n) }
  @objc public var queryReserve: Int { get { inside.queryReserve } set { inside.queryReserve = newValue } }
  @objc(addElement:boundingRectMin:boundingRectMax:splitStrategy:) public func add(_ e: NSObject, _ low: vector_float2, _ high: vector_float2, _ s: GKRTreeSplitStrategy) { inside.addElement(e, boundingRectMin: low, boundingRectMax: high, splitStrategy: s) }
  @objc(removeElement:boundingRectMin:boundingRectMax:) public func remove(_ e: NSObject, _ low: vector_float2, _ high: vector_float2) { inside.removeElement(e, boundingRectMin: low, boundingRectMax: high) }
  @objc(elementsInBoundingRectMin:rectMax:) public func elements(_ low: vector_float2, _ high: vector_float2) -> [NSObject] { inside.elements(inBoundingRectMin: low, rectMax: high) }
}
