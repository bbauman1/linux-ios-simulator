import Foundation
import simd

open class GKGraphNode3D: GKGraphNode {
    open var position: vector_float3
    public init(point: vector_float3) { position = point; super.init() }
    public required init?(coder: NSCoder) { position = .init(coder.decodeFloat(forKey: "x"), coder.decodeFloat(forKey: "y"), coder.decodeFloat(forKey: "z")); super.init(coder: coder) }
    open class func node(withPoint point: vector_float3) -> GKGraphNode3D { GKGraphNode3D(point: point) }
    open override func estimatedCost(to node: GKGraphNode) -> Float { cost(to: node) }
    open override func cost(to node: GKGraphNode) -> Float { (node as? GKGraphNode3D).map { simd_distance(position, $0.position) } ?? 1 }
}
public let GK_VERSION: Int32 = 80_000_000
extension GKGraph { public convenience init(nodes: [GKGraphNode]) { self.init(nodes) } }

/// A polygon with room around it
private struct Wall {
    let of: GKPolygonObstacle, edge: [SIMD2<Float>], corners: [SIMD2<Float>], low: SIMD2<Float>, high: SIMD2<Float>
    init(_ obstacle: GKPolygonObstacle, _ room: Float) {
        of = obstacle
        var p = obstacle.points; let n = p.count
        if n > 2, (0..<n).reduce(Float(0), { $0 + simd_cross(p[$1], p[($1 + 1) % n]).z }) < 0 { p.reverse() }  // counterclockwise
        var edge: [SIMD2<Float>] = [], corners: [SIMD2<Float>] = []
        for i in 0..<n {
            func way(_ a: SIMD2<Float>, _ b: SIMD2<Float>) -> SIMD2<Float> { let d = b - a, l = simd_length(d); return l > 0 ? d / l : SIMD2(1, 0) }
            let a = way(p[(i + n - 1) % n], p[i]), b = way(p[i], p[(i + 1) % n]), out = SIMD2(a.y, -a.x) + SIMD2(b.y, -b.x), l = simd_length_squared(out)
            // Where the moved sides meet, but not farther than twice the room at sharp corners
            var move = l > 1e-6 ? out * (2 * room / l) : a * room; let far = simd_length(move); if far > 2 * room, far > 0 { move *= 2 * room / far }
            edge.append(p[i] + move); if n < 3 || simd_cross(a, b).z > 1e-6 { corners.append(p[i] + move) }
        }
        self.edge = edge; self.corners = corners
        low = edge.reduce(.init(repeating: .infinity), simd_min); high = edge.reduce(.init(repeating: -.infinity), simd_max)
    }
    /// How deep a point lies inside; 0 outside and on the edge
    func depth(_ p: SIMD2<Float>) -> Float {
        guard all(p .> low), all(p .< high), within(p, edge) else { return 0 }
        return edge.indices.reduce(.infinity) { min($0, simd_distance(p, nearestOn(p, edge[$1], edge[($1 + 1) % edge.count]))) }
    }
    func blocks(_ a: SIMD2<Float>, _ b: SIMD2<Float>) -> Bool {
        guard all(simd_min(a, b) .< high), all(simd_max(a, b) .> low) else { return false }
        var cuts: [Float] = [0, 1]; let d = b - a, small = max(simd_length(high - low), simd_length(d)) * 1e-5
        for i in edge.indices {
            let p = edge[i], e = edge[(i + 1) % edge.count] - p, under = simd_cross(d, e).z
            if abs(under) > 1e-9 { let t = simd_cross(p - a, e).z / under, s = simd_cross(p - a, d).z / under; if t > 0, t < 1, s >= -1e-4, s <= 1.0001 { cuts.append(t) } }
        }
        cuts.sort()
        return zip(cuts, cuts.dropFirst()).contains { $1 - $0 > 1e-6 && depth(a + d * (($0 + $1) / 2)) > small }
    }
}

/// The shortest ways around obstacles: nodes at the corners, joined where nothing stands between them.
/// The corners are plain GKGraphNode2D objects, also in a graph of another class, because Swift can't make an object of a class that it only knows by name here.
open class GKObstacleGraph<NodeType: GKGraphNode2D>: GKGraph {
    public let bufferRadius: Float
    private var walls: [(wall: Wall, nodes: [GKGraphNode2D])] = [], locked: [(NodeType, NodeType)] = []
    open var obstacles: [GKPolygonObstacle] { walls.map(\.wall.of) }
    public init(obstacles: [GKPolygonObstacle], bufferRadius: Float) { self.bufferRadius = bufferRadius; super.init([]); addObstacles(obstacles) }
    public required init?(coder: NSCoder) { nil }
    public convenience init(obstacles: [GKPolygonObstacle], bufferRadius: Float, nodeClass: AnyClass) { self.init(obstacles: obstacles, bufferRadius: bufferRadius) }

    open func addObstacles(_ obstacles: [GKPolygonObstacle]) {
        let new = obstacles.filter { one in !walls.contains { $0.wall.of === one } }.map { Wall($0, bufferRadius) }
        // Ways that lead through the new ones are gone
        for case let node as GKGraphNode2D in nodes ?? [] { for case let other as GKGraphNode2D in node.connectedNodes where new.contains(where: { $0.blocks(node.position, other.position) }) && !isLocked(node, other) { node.removeConnections(to: [other], bidirectional: false) } }
        let added = new.map { wall in (wall: wall, nodes: wall.corners.map { GKGraphNode2D(point: $0) }) }
        walls += added
        for (_, own) in added { add(own); for node in own { connect(node, walls.map(\.wall)) } }
    }
    open func removeObstacles(_ obstacles: [GKPolygonObstacle]) {
        let gone = walls.filter { wall in obstacles.contains { $0 === wall.wall.of } }
        walls.removeAll { wall in obstacles.contains { $0 === wall.wall.of } }
        for (_, own) in gone { remove(own) }
        for case let node as GKGraphNode2D in nodes ?? [] { connect(node, walls.map(\.wall)) }  // what was hidden behind them
    }
    open func removeAllObstacles() { removeObstacles(obstacles) }
    open func nodes(for obstacle: GKPolygonObstacle) -> [NodeType] { walls.first { $0.wall.of === obstacle }?.nodes.compactMap { $0 as? NodeType } ?? [] }

    open func connectUsingObstacles(node: NodeType) { connect(node, walls.map(\.wall)) }
    open func connectUsingObstacles(node: NodeType, ignoring obstaclesToIgnore: [GKPolygonObstacle]) { connect(node, walls.map(\.wall).filter { wall in !obstaclesToIgnore.contains { $0 === wall.of } }) }
    open func connectUsingObstacles(node: NodeType, ignoringBufferRadiusOf obstacles: [GKPolygonObstacle]) { connect(node, walls.map(\.wall).map { wall in obstacles.contains { $0 === wall.of } ? Wall(wall.of, 0) : wall }) }
    private func connect(_ node: GKGraphNode2D, _ walls: [Wall]) {
        add([node])
        for case let other as GKGraphNode2D in nodes ?? [] where other !== node && !walls.contains(where: { $0.blocks(node.position, other.position) }) { node.addConnections(to: [other], bidirectional: true) }
    }
    open func lockConnection(from startNode: NodeType, to endNode: NodeType) { if !isConnectionLocked(from: startNode, to: endNode) { locked.append((startNode, endNode)) } }
    open func unlockConnection(from startNode: NodeType, to endNode: NodeType) { locked.removeAll { $0.0 === startNode && $0.1 === endNode } }
    open func isConnectionLocked(from startNode: NodeType, to endNode: NodeType) -> Bool { isLocked(startNode, endNode) }
    private func isLocked(_ startNode: GKGraphNode2D, _ endNode: GKGraphNode2D) -> Bool { locked.contains { $0.0 === startNode && $0.1 === endNode } }
    open func classForGenericArgument(at index: Int) -> AnyClass { NodeType.self }
}

public struct GKMeshGraphTriangulationMode: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let vertices = Self(rawValue: 1), centers = Self(rawValue: 2), edgeMidpoints = Self(rawValue: 4)
}
/// Triangles that fill an area around the obstacles. They come from upright strips, cut where any side of an obstacle begins, ends or crosses another.
open class GKMeshGraph<NodeType: GKGraphNode2D>: GKGraph {
    public let bufferRadius: Float
    open var triangulationMode: GKMeshGraphTriangulationMode = .vertices
    open private(set) var obstacles: [GKPolygonObstacle] = []
    private let low: SIMD2<Float>, high: SIMD2<Float>
    private var triangles: [[SIMD2<Float>]] = [], own: [[GKGraphNode2D]] = []
    public init(bufferRadius: Float, minCoordinate: vector_float2, maxCoordinate: vector_float2) { self.bufferRadius = bufferRadius; low = simd_min(minCoordinate, maxCoordinate); high = simd_max(minCoordinate, maxCoordinate); super.init([]) }
    public required init?(coder: NSCoder) { nil }
    public convenience init(bufferRadius: Float, minCoordinate: vector_float2, maxCoordinate: vector_float2, nodeClass: AnyClass) { self.init(bufferRadius: bufferRadius, minCoordinate: minCoordinate, maxCoordinate: maxCoordinate) }
    open func addObstacles(_ obstacles: [GKPolygonObstacle]) { self.obstacles += obstacles }
    open func removeObstacles(_ obstacles: [GKPolygonObstacle]) { self.obstacles.removeAll { one in obstacles.contains { $0 === one } } }
    open var triangleCount: Int { triangles.count }
    open func triangle(at index: Int) -> GKTriangle { let t = triangles[index].map { SIMD3($0.x, $0.y, 0) }; return GKTriangle(points: (t[0], t[1], t[2])) }
    open func classForGenericArgument(at index: Int) -> AnyClass { NodeType.self }

    open func triangulate() {
        remove(own.flatMap { $0 }); triangles = []; own = []
        let walls = obstacles.map { Wall($0, bufferRadius) }.filter { $0.edge.count > 2 }, sides = walls.flatMap { wall in wall.edge.indices.map { (wall.edge[$0], wall.edge[($0 + 1) % wall.edge.count]) } }
        var cuts = [low.x, high.x] + sides.map(\.0.x)
        for i in sides.indices { for j in sides.indices.dropFirst(i + 1) {
            let d = sides[i].1 - sides[i].0, e = sides[j].1 - sides[j].0, under = simd_cross(d, e).z; guard abs(under) > 1e-9 else { continue }
            let t = simd_cross(sides[j].0 - sides[i].0, e).z / under, s = simd_cross(sides[j].0 - sides[i].0, d).z / under; if t > 0, t < 1, s > 0, s < 1 { cuts.append(sides[i].0.x + d.x * t) }
        } }
        let tiny = max(high.x - low.x, high.y - low.y) * 1e-5; cuts = cuts.filter { $0 >= low.x && $0 <= high.x }.sorted()
        var xs: [Float] = []; for x in cuts where xs.last.map({ x - $0 > tiny }) ?? true { xs.append(x) }
        for (x0, x1) in zip(xs, xs.dropFirst()) {
            let middle = (x0 + x1) / 2
            func y(_ s: (SIMD2<Float>, SIMD2<Float>), _ x: Float) -> Float { min(max(s.0.y + (s.1.y - s.0.y) * (x - s.0.x) / (s.1.x - s.0.x), low.y), high.y) }
            let crossing = sides.filter { min($0.0.x, $0.1.x) < middle && max($0.0.x, $0.1.x) > middle }.map { (y($0, x0), y($0, x1)) }.sorted { $0.0 + $0.1 < $1.0 + $1.1 }
            let lines = [(low.y, low.y)] + crossing + [(high.y, high.y)]; var open: ((Float, Float), (Float, Float))?
            func close() {
                guard let (a, b) = open else { return }; open = nil
                let p = [SIMD2(x0, a.0), SIMD2(x1, a.1), SIMD2(x1, b.1), SIMD2(x0, b.0)]
                if p[2].y - p[1].y > tiny { triangles.append([p[0], p[1], p[2]]) }; if p[3].y - p[0].y > tiny { triangles.append([p[0], p[2], p[3]]) }
            }
            for (a, b) in zip(lines, lines.dropFirst()) {
                if b.0 + b.1 - a.0 - a.1 <= tiny { continue }
                if walls.contains(where: { $0.depth(SIMD2(middle, (a.0 + a.1 + b.0 + b.1) / 4)) > 0 }) { close() } else if let old = open { open = (old.0, b) } else { open = (a, b) }
            }
            close()
        }
        // Nodes: triangles that share a part of a side are neighbours
        var made: [(SIMD2<Float>, GKGraphNode2D)] = []
        func node(_ p: SIMD2<Float>) -> GKGraphNode2D { if let old = made.first(where: { simd_distance($0.0, p) <= tiny * 2 }) { return old.1 }; let new = GKGraphNode2D(point: p); made.append((p, new)); add([new]); return new }
        let corners = triangles.map { triangulationMode.contains(.vertices) ? $0.map(node) : [] }, centers = triangles.map { triangulationMode.contains(.centers) ? node(($0[0] + $0[1] + $0[2]) / 3) : nil }
        own = triangles.indices.map { corners[$0] + (centers[$0].map { [$0] } ?? []) }
        for i in triangles.indices { for j in triangles.indices.dropFirst(i + 1) {
            guard let shared = shared(triangles[i], triangles[j], tiny) else { continue }
            if triangulationMode.contains(.edgeMidpoints) { let middle = node((shared.0 + shared.1) / 2); own[i].append(middle); own[j].append(middle) } else if let a = centers[i], let b = centers[j] { a.addConnections(to: [b], bidirectional: true) }
        } }
        for all in own { for (i, a) in all.enumerated() { for b in all.dropFirst(i + 1) where a !== b { a.addConnections(to: [b], bidirectional: true) } } }
        // Corners that lie on a side of a neighbour belong to it too
        if triangulationMode.contains(.vertices) { for (i, t) in triangles.enumerated() { for (p, corner) in made where !own[i].contains(where: { $0 === corner }) && (0..<3).contains(where: { simd_distance(nearestOn(p, t[$0], t[($0 + 1) % 3]), p) <= tiny }) { corner.addConnections(to: own[i], bidirectional: true); own[i].append(corner) } } }
    }
    private func shared(_ s: [SIMD2<Float>], _ t: [SIMD2<Float>], _ tiny: Float) -> (SIMD2<Float>, SIMD2<Float>)? {
        for i in 0..<3 { for j in 0..<3 {
            let a = s[i], d = s[(i + 1) % 3] - a, l = simd_length(d); guard l > 0 else { continue }; let u = d / l, p = t[j] - a, q = t[(j + 1) % 3] - a
            guard abs(simd_cross(u, p).z) <= tiny, abs(simd_cross(u, q).z) <= tiny else { continue }
            let from = max(min(simd_dot(p, u), simd_dot(q, u)), 0), to = min(max(simd_dot(p, u), simd_dot(q, u)), l); if to - from > tiny { return (a + u * from, a + u * to) }
        } }
        return nil
    }
    open func connectUsingObstacles(node: NodeType) {
        add([node])
        guard let i = triangles.firstIndex(where: { within(node.position, $0) }) ?? triangles.indices.min(by: { a, b in func far(_ t: [SIMD2<Float>]) -> Float { (0..<3).reduce(.infinity) { min($0, simd_distance(node.position, nearestOn(node.position, t[$1], t[($1 + 1) % 3]))) } }; return far(triangles[a]) < far(triangles[b]) }) else { return }
        node.addConnections(to: own[i], bidirectional: true); own[i].append(node)
    }
}
