import Foundation
import simd

public struct GKQuad: Sendable { public var quadMin: vector_float2, quadMax: vector_float2; public init() { quadMin = .zero; quadMax = .zero }; public init(quadMin: vector_float2, quadMax: vector_float2) { self.quadMin = quadMin; self.quadMax = quadMax } }
public struct GKBox: Sendable { public var boxMin: vector_float3, boxMax: vector_float3; public init() { boxMin = .zero; boxMax = .zero }; public init(boxMin: vector_float3, boxMax: vector_float3) { self.boxMin = boxMin; self.boxMax = boxMax } }
public struct GKTriangle: Sendable { public var points: (vector_float3, vector_float3, vector_float3); public init() { points = (.zero, .zero, .zero) }; public init(points: (vector_float3, vector_float3, vector_float3)) { self.points = points } }

/// A part of space that splits into halves in every direction. A flat one has no depth.
final class Cell {
    let low: SIMD3<Float>, high: SIMD3<Float>, flat: Bool
    var held: [(what: AnyObject, low: SIMD3<Float>, high: SIMD3<Float>)] = [], parts: [Cell] = []
    weak var above: Cell?
    lazy var face: AnyObject = flat ? GKQuadtreeNode(self) : GKOctreeNode(self)
    init(_ low: SIMD3<Float>, _ high: SIMD3<Float>, flat: Bool, above: Cell? = nil) { self.low = low; self.high = high; self.flat = flat; self.above = above }

    private func touches(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Bool { all(a .<= high) && all(b .>= low) }
    private func holds(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Bool { all(a .>= low) && all(b .<= high) }
    private func part(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ least: Float) -> Cell? {
        let half = (high - low) / 2; guard half.x >= least, half.y >= least, flat || half.z >= least, half.x > 0, half.y > 0 else { return nil }
        if parts.isEmpty { for i in 0..<(flat ? 4 : 8) { let from = low + half * SIMD3(Float(i & 1), Float(i >> 1 & 1), Float(i >> 2)); var to = from + half; if flat { to.z = high.z }; parts.append(Cell(from, to, flat: flat, above: self)) } }
        return parts.first { $0.holds(a, b) }
    }
    /// The smallest part that holds the whole thing keeps it.
    func add(_ what: AnyObject, _ a: SIMD3<Float>, _ b: SIMD3<Float>, _ least: Float) -> Cell {
        if let next = part(a, b, least) { return next.add(what, a, b, least) }
        held.append((what, a, b)); return self
    }
    func remove(_ what: AnyObject) -> Bool {
        if let i = held.firstIndex(where: { $0.what === what }) { held.remove(at: i); return true }
        return parts.contains { $0.remove(what) }
    }
    func find(_ a: SIMD3<Float>, _ b: SIMD3<Float>, into out: inout [AnyObject]) {
        for one in held where all(one.low .<= b) && all(one.high .>= a) { out.append(one.what) }
        for part in parts where part.touches(a, b) { part.find(a, b, into: &out) }
    }
    /// What lies in the smallest part around a place, and in the parts around that
    func around(_ p: SIMD3<Float>) -> [AnyObject] { held.map(\.what) + (parts.first { $0.holds(p, p) }?.around(p) ?? []) }
}
private func deep(_ v: vector_float2) -> SIMD3<Float> { .init(v.x, v.y, 0) }

open class GKQuadtreeNode: NSObject {
    let cell: Cell
    init(_ cell: Cell) { self.cell = cell }
    public var quad: GKQuad { GKQuad(quadMin: .init(cell.low.x, cell.low.y), quadMax: .init(cell.high.x, cell.high.y)) }
}
open class GKQuadtree<ElementType: NSObject>: NSObject {
    private let root: Cell, least: Float
    public init(boundingQuad quad: GKQuad, minimumCellSize: Float) { root = Cell(deep(quad.quadMin), deep(quad.quadMax), flat: true); least = max(minimumCellSize, 1e-6); super.init() }
    @discardableResult open func add(_ element: ElementType, at point: vector_float2) -> GKQuadtreeNode { root.add(element, deep(point), deep(point), least).face as! GKQuadtreeNode }
    @discardableResult open func add(_ element: ElementType, in quad: GKQuad) -> GKQuadtreeNode { root.add(element, deep(quad.quadMin), deep(quad.quadMax), least).face as! GKQuadtreeNode }
    @discardableResult open func remove(_ element: ElementType) -> Bool { root.remove(element) }
    @discardableResult open func remove(_ element: ElementType, using node: GKQuadtreeNode) -> Bool { node.cell.remove(element) }
    open func elements(at point: vector_float2) -> [ElementType] { root.around(deep(point)) as! [ElementType] }
    open func elements(in quad: GKQuad) -> [ElementType] { var out: [AnyObject] = []; root.find(deep(quad.quadMin), deep(quad.quadMax), into: &out); return out as! [ElementType] }
}
open class GKOctreeNode: NSObject {
    let cell: Cell
    init(_ cell: Cell) { self.cell = cell }
    public var box: GKBox { GKBox(boxMin: cell.low, boxMax: cell.high) }
}
open class GKOctree<ElementType: NSObject>: NSObject {
    private let root: Cell, least: Float
    public init(boundingBox box: GKBox, minimumCellSize: Float) { root = Cell(box.boxMin, box.boxMax, flat: false); least = max(minimumCellSize, 1e-6); super.init() }
    @discardableResult open func add(_ element: ElementType, at point: vector_float3) -> GKOctreeNode { root.add(element, point, point, least).face as! GKOctreeNode }
    @discardableResult open func add(_ element: ElementType, in box: GKBox) -> GKOctreeNode { root.add(element, box.boxMin, box.boxMax, least).face as! GKOctreeNode }
    @discardableResult open func remove(_ element: ElementType) -> Bool { root.remove(element) }
    @discardableResult open func remove(_ element: ElementType, using node: GKOctreeNode) -> Bool { node.cell.remove(element) }
    open func elements(at point: vector_float3) -> [ElementType] { root.around(point) as! [ElementType] }
    open func elements(in box: GKBox) -> [ElementType] { var out: [AnyObject] = []; root.find(box.boxMin, box.boxMax, into: &out); return out as! [ElementType] }
}

public enum GKRTreeSplitStrategy: Int, Sendable { case halve = 0, linear, quadratic, reduceOverlap }
/// Rectangles in groups of rectangles. All strategies split a full group in the middle of its longer side, which changes speed only.
open class GKRTree<ElementType: NSObject>: NSObject {
    private final class Group {
        var low = SIMD2<Float>(repeating: .infinity), high = SIMD2<Float>(repeating: -.infinity), groups: [Group] = [], what: AnyObject?
        func wrap() { low = .init(repeating: .infinity); high = -low; for g in groups { low = simd_min(low, g.low); high = simd_max(high, g.high) } }
        func size(with g: Group) -> Float { let s = simd_max(high, g.high) - simd_min(low, g.low); return s.x * s.y }
        var isLeaf: Bool { groups.first?.what != nil || groups.isEmpty }
    }
    private var root = Group(); private let most: Int
    open var queryReserve = 0
    public init(maxNumberOfChildren: Int) { most = max(maxNumberOfChildren, 2); super.init() }
    open func addElement(_ element: ElementType, boundingRectMin low: vector_float2, boundingRectMax high: vector_float2, splitStrategy: GKRTreeSplitStrategy) {
        let one = Group(); one.low = low; one.high = high; one.what = element
        if let more = add(one, root) { let top = Group(); top.groups = [root, more]; top.wrap(); root = top }
    }
    private func add(_ one: Group, _ to: Group) -> Group? {
        if to.isLeaf { to.groups.append(one) } else {
            let best = to.groups.min { func cost(_ g: Group) -> Float { let s = g.high - g.low; return g.size(with: one) - s.x * s.y }; return cost($0) < cost($1) }!
            if let more = add(one, best) { to.groups.append(more) }
        }
        defer { to.wrap() }
        guard to.groups.count > most else { return nil }
        to.wrap(); let side = (to.high - to.low).x > (to.high - to.low).y ? 0 : 1, sorted = to.groups.sorted { $0.low[side] + $0.high[side] < $1.low[side] + $1.high[side] }, other = Group()
        to.groups = Array(sorted[..<(sorted.count / 2)]); other.groups = Array(sorted[(sorted.count / 2)...]); other.wrap(); return other
    }
    open func removeElement(_ element: ElementType, boundingRectMin low: vector_float2, boundingRectMax high: vector_float2) {
        func remove(_ from: Group) -> Bool {
            if let i = from.groups.firstIndex(where: { $0.what === element }) { from.groups.remove(at: i); from.wrap(); return true }
            for (i, g) in from.groups.enumerated() where g.what == nil && all(g.low .<= high) && all(g.high .>= low) && remove(g) { if g.groups.isEmpty { from.groups.remove(at: i) }; from.wrap(); return true }
            return false
        }
        _ = remove(root)
    }
    open func elements(inBoundingRectMin low: vector_float2, rectMax high: vector_float2) -> [ElementType] {
        var out: [ElementType] = []; out.reserveCapacity(queryReserve)
        func find(_ g: Group) { for g in g.groups where all(g.low .<= high) && all(g.high .>= low) { if let what = g.what { out.append(what as! ElementType) } else { find(g) } } }
        find(root); return out
    }
}
