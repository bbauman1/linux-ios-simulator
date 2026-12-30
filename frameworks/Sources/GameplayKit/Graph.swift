import Foundation
import simd

open class GKGraphNode: NSObject {
    public fileprivate(set) var connectedNodes: [GKGraphNode] = []

    public override init() { super.init() }
    /// Without its connections
    public required init?(coder: NSCoder) { super.init() }

    open func addConnections(to nodes: [GKGraphNode], bidirectional: Bool) {
        for node in nodes {
            if !connectedNodes.contains(where: { $0 === node }) { connectedNodes.append(node) }
            if bidirectional { node.addConnections(to: [self], bidirectional: false) }
        }
    }
    open func removeConnections(to nodes: [GKGraphNode], bidirectional: Bool) {
        for node in nodes {
            connectedNodes.removeAll { $0 === node }
            if bidirectional { node.removeConnections(to: [self], bidirectional: false) }
        }
    }
    open func estimatedCost(to node: GKGraphNode) -> Float { 0 }
    open func cost(to node: GKGraphNode) -> Float { 1 }

    /// The cheapest way (A*), both ends included, or an empty list if there is none.
    open func findPath(to goalNode: GKGraphNode) -> [GKGraphNode] {
        var known: [ObjectIdentifier: Float] = [ObjectIdentifier(self): 0], before: [ObjectIdentifier: GKGraphNode] = [:]
        var open = Heap()
        open.push(self, estimatedCost(to: goalNode), 0)
        while let (node, cost) = open.pop() {
            if node === goalNode {
                var path = [node]
                while let previous = before[ObjectIdentifier(path.last!)] { path.append(previous) }
                return path.reversed()
            }
            guard cost <= known[ObjectIdentifier(node)]! else { continue }  // reached in a cheaper way since
            for next in node.connectedNodes {
                let total = cost + node.cost(to: next)
                if let old = known[ObjectIdentifier(next)], old <= total { continue }
                known[ObjectIdentifier(next)] = total; before[ObjectIdentifier(next)] = node
                open.push(next, total + next.estimatedCost(to: goalNode), total)
            }
        }
        return []
    }
    open func findPath(from startNode: GKGraphNode) -> [GKGraphNode] { startNode.findPath(to: self) }

    private struct Heap {
        private var items: [(node: GKGraphNode, guess: Float, cost: Float, order: Int)] = [], pushed = 0
        private func before(_ a: Int, _ b: Int) -> Bool { (items[a].guess, items[a].order) < (items[b].guess, items[b].order) }
        mutating func push(_ node: GKGraphNode, _ guess: Float, _ cost: Float) {
            items.append((node, guess, cost, pushed)); pushed += 1
            var i = items.count - 1
            while i > 0, before(i, (i - 1) / 2) { items.swapAt(i, (i - 1) / 2); i = (i - 1) / 2 }
        }
        mutating func pop() -> (GKGraphNode, Float)? {
            guard !items.isEmpty else { return nil }
            items.swapAt(0, items.count - 1)
            let top = items.removeLast()
            var i = 0
            while let child = [2 * i + 1, 2 * i + 2].filter({ $0 < items.count }).min(by: before), before(child, i) { items.swapAt(i, child); i = child }
            return (top.node, top.cost)
        }
    }
}

open class GKGraphNode2D: GKGraphNode {
    open var position: vector_float2
    public init(point: vector_float2) { position = point; super.init() }
    public required init?(coder: NSCoder) { position = .init(coder.decodeFloat(forKey: "x"), coder.decodeFloat(forKey: "y")); super.init(coder: coder) }
    open class func node(withPoint point: vector_float2) -> GKGraphNode2D { GKGraphNode2D(point: point) }
    open override func estimatedCost(to node: GKGraphNode) -> Float { cost(to: node) }
    open override func cost(to node: GKGraphNode) -> Float { (node as? GKGraphNode2D).map { simd_distance(position, $0.position) } ?? 1 }
}

open class GKGridGraphNode: GKGraphNode {
    public internal(set) var gridPosition: vector_int2
    public init(gridPosition: vector_int2) { self.gridPosition = gridPosition; super.init() }
    public required init?(coder: NSCoder) { gridPosition = .init(coder.decodeInt32(forKey: "x"), coder.decodeInt32(forKey: "y")); super.init(coder: coder) }
    open override func estimatedCost(to node: GKGraphNode) -> Float { cost(to: node) }
    open override func cost(to node: GKGraphNode) -> Float {
        guard let other = node as? GKGridGraphNode else { return 1 }
        let x = Float(other.gridPosition.x - gridPosition.x), y = Float(other.gridPosition.y - gridPosition.y)
        return (x * x + y * y).squareRoot()
    }
}

open class GKGraph: NSObject {
    public private(set) var nodes: [GKGraphNode]?
    public override init() { nodes = []; super.init() }
    public init(_ nodes: [GKGraphNode]) { self.nodes = nodes; super.init() }
    /// Without nodes
    public required init?(coder: NSCoder) { nodes = []; super.init() }

    open func add(_ nodes: [GKGraphNode]) { for node in nodes where !self.nodes!.contains(where: { $0 === node }) { self.nodes!.append(node) } }
    open func remove(_ nodes: [GKGraphNode]) {
        let gone = Set(nodes.map(ObjectIdentifier.init))
        self.nodes!.removeAll { gone.contains(ObjectIdentifier($0)) }
        for node in self.nodes! + nodes { node.connectedNodes.removeAll { gone.contains(ObjectIdentifier($0)) } }
        for node in nodes { node.connectedNodes = [] }
    }
    open func connectToLowestCostNode(node: GKGraphNode, bidirectional: Bool) {
        nodes!.filter { $0 !== node }.min { node.cost(to: $0) < node.cost(to: $1) }.map { node.addConnections(to: [$0], bidirectional: bidirectional) }
    }
    open func findPath(from startNode: GKGraphNode, to endNode: GKGraphNode) -> [GKGraphNode] { startNode.findPath(to: endNode) }
}

open class GKGridGraph<NodeType: GKGridGraphNode>: GKGraph {
    public let gridOrigin: vector_int2, gridWidth: Int, gridHeight: Int, diagonalsAllowed: Bool

    public init(fromGridStartingAt position: vector_int2, width: Int32, height: Int32, diagonalsAllowed: Bool) {
        gridOrigin = position; gridWidth = Int(width); gridHeight = Int(height); self.diagonalsAllowed = diagonalsAllowed
        let all = (0..<width).map { x in (0..<height).map { GKGridGraphNode(gridPosition: vector_int2(position.x + x, position.y + $0)) } }
        super.init(all.flatMap { $0 })
        for x in all.indices {
            for y in all[x].indices {
                all[x][y].connectedNodes = steps.compactMap { step in
                    all.indices.contains(x + step.0) && all[x].indices.contains(y + step.1) ? all[x + step.0][y + step.1] : nil
                }
            }
        }
    }
    public convenience init(fromGridStartingAt position: vector_int2, width: Int32, height: Int32, diagonalsAllowed: Bool, nodeClass: AnyClass) { self.init(fromGridStartingAt: position, width: width, height: height, diagonalsAllowed: diagonalsAllowed) }
    public required init?(coder: NSCoder) { nil }
    open func classForGenericArgument(at index: Int) -> AnyClass { NodeType.self }
    private var steps: [(Int, Int)] {
        [(-1, 0), (1, 0), (0, -1), (0, 1)] + (diagonalsAllowed ? [(-1, -1), (-1, 1), (1, -1), (1, 1)] : [])
    }
    open func node(atGridPosition position: vector_int2) -> NodeType? {
        nodes?.first { ($0 as? GKGridGraphNode)?.gridPosition == position } as? NodeType
    }
    open func connectToAdjacentNodes(node: GKGridGraphNode) {
        for step in steps {
            let place = vector_int2(node.gridPosition.x + Int32(step.0), node.gridPosition.y + Int32(step.1))
            (self.node(atGridPosition: place) as GKGridGraphNode?).map { node.addConnections(to: [$0], bidirectional: true) }
        }
    }
}
