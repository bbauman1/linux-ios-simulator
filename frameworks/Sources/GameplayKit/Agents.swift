import Foundation
import simd

public protocol GKAgentDelegate: NSObjectProtocol { func agentWillUpdate(_ agent: GKAgent); func agentDidUpdate(_ agent: GKAgent) }
extension GKAgentDelegate {
    public func agentWillUpdate(_ agent: GKAgent) {}
    public func agentDidUpdate(_ agent: GKAgent) {}
}

/// Something that moves by itself: its goals push it, as far as its strength and speed allow.
open class GKAgent: GKComponent {
    open weak var delegate: (any GKAgentDelegate)?
    open var behavior: GKBehavior?
    open var mass: Float = 1, radius: Float = 0.5, maxAcceleration: Float = 1, maxSpeed: Float = 1
    /// Along where it looks
    open var speed: Float { get { simd_length(motion) } set { motion = heading * newValue } }
    var place = SIMD3<Float>.zero, motion = SIMD3<Float>.zero, heading = SIMD3<Float>(1, 0, 0)
    var flat: Bool { false }
    /// Where it is going at random, for wandering
    var whim = SIMD3<Float>(1, 0, 0)

    open override func update(deltaTime seconds: TimeInterval) {
        delegate?.agentWillUpdate(self)
        let time = Float(seconds)
        if let push = behavior?.push(self, time), time > 0 {
            var push = push; if flat { push.z = 0 }
            let strength = simd_length(push); if strength > maxAcceleration, strength > 0 { push *= maxAcceleration / strength }
            motion += push / max(mass, 1e-6) * time
            let fast = simd_length(motion); if fast > maxSpeed { motion *= maxSpeed / fast }
        }
        place += motion * time
        if simd_length(motion) > 1e-5 { heading = simd_normalize(motion) }
        delegate?.agentDidUpdate(self)
    }
}
open class GKAgent2D: GKAgent {
    override var flat: Bool { true }
    open var position: vector_float2 { get { .init(place.x, place.y) } set { place = .init(newValue.x, newValue.y, 0) } }
    open var velocity: vector_float2 { .init(motion.x, motion.y) }
    /// In radians, counterclockwise from the x axis
    open var rotation: Float { get { atan2f(heading.y, heading.x) } set { let speed = speed; heading = .init(cosf(newValue), sinf(newValue), 0); motion = heading * speed } }
}
open class GKAgent3D: GKAgent {
    open var rightHanded = true
    open var position: vector_float3 { get { place } set { place = newValue } }
    open var velocity: vector_float3 { motion }
    /// Turns the x axis to where the agent looks
    open var rotation: matrix_float3x3 {
        get {
            let up = abs(heading.y) > 0.999 ? SIMD3<Float>(0, 0, 1) : SIMD3(0, 1, 0), side = simd_normalize(simd_cross(heading, up)), top = simd_cross(side, heading)
            return matrix_float3x3(columns: (heading, top, rightHanded ? side : -side))
        }
        set { let speed = speed, to = newValue.columns.0; if simd_length(to) > 1e-6 { heading = simd_normalize(to) }; motion = heading * speed }
    }
}

open class GKObstacle: NSObject {
    /// The nearest point of the obstacle, and how far it is: negative inside
    func nearest(_ p: SIMD3<Float>) -> (point: SIMD3<Float>, far: Float) { (p, .infinity) }
}
open class GKCircleObstacle: GKObstacle {
    open var radius: Float, position = vector_float2.zero
    public init(radius: Float) { self.radius = radius; super.init() }
    override func nearest(_ p: SIMD3<Float>) -> (point: SIMD3<Float>, far: Float) { round(p, .init(position.x, position.y, p.z), radius) }
}
open class GKSphereObstacle: GKObstacle {
    open var radius: Float, position = vector_float3.zero
    public init(radius: Float) { self.radius = radius; super.init() }
    override func nearest(_ p: SIMD3<Float>) -> (point: SIMD3<Float>, far: Float) { round(p, position, radius) }
}
private func round(_ p: SIMD3<Float>, _ middle: SIMD3<Float>, _ radius: Float) -> (point: SIMD3<Float>, far: Float) {
    let d = p - middle, l = simd_length(d); return (middle + (l > 1e-6 ? d / l : SIMD3(1, 0, 0)) * radius, l - radius)
}
open class GKPolygonObstacle: GKObstacle, NSSecureCoding {
    public class var supportsSecureCoding: Bool { true }
    let points: [SIMD2<Float>]
    public init(points: [SIMD2<Float>]) { self.points = points; super.init() }
    public required init?(coder: NSCoder) {
        let all = coder.decodeObject(of: NSData.self, forKey: "points") as Data? ?? Data()
        points = all.withUnsafeBytes { b in (0..<(all.count / 8)).map { .init(b.loadUnaligned(fromByteOffset: $0 * 8, as: Float.self), b.loadUnaligned(fromByteOffset: $0 * 8 + 4, as: Float.self)) } }; super.init()
    }
    open func encode(with coder: NSCoder) { coder.encode(points.flatMap { [$0.x, $0.y] }.withUnsafeBytes { Data($0) as NSData }, forKey: "points") }
    open var vertexCount: Int { points.count }
    open func vertex(at index: Int) -> vector_float2 { points[index] }
    override func nearest(_ p: SIMD3<Float>) -> (point: SIMD3<Float>, far: Float) {
        guard !points.isEmpty else { return (p, .infinity) }
        let q = SIMD2(p.x, p.y); var best = points[0], far = Float.infinity
        for i in points.indices { let on = nearestOn(q, points[i], points[(i + 1) % points.count]), d = simd_distance(on, q); if d < far { far = d; best = on } }
        return (.init(best.x, best.y, p.z), within(q, points) ? -far : far)
    }
}
func nearestOn(_ p: SIMD2<Float>, _ a: SIMD2<Float>, _ b: SIMD2<Float>) -> SIMD2<Float> { let d = b - a, l = simd_length_squared(d); return l == 0 ? a : a + d * min(max(simd_dot(p - a, d) / l, 0), 1) }
func within(_ p: SIMD2<Float>, _ polygon: [SIMD2<Float>]) -> Bool {
    var inside = false, j = polygon.count - 1
    for i in polygon.indices { let a = polygon[i], b = polygon[j]; if (a.y > p.y) != (b.y > p.y), p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x { inside.toggle() }; j = i }
    return inside
}

/// A line with a width, for agents to stay on
open class GKPath: NSObject {
    private let points: [SIMD3<Float>]
    open var radius: Float, isCyclical: Bool
    public init(points: [SIMD3<Float>], radius: Float, cyclical: Bool) { self.points = points; self.radius = radius; isCyclical = cyclical; super.init() }
    public convenience init(points: [SIMD2<Float>], radius: Float, cyclical: Bool) { self.init(points: points.map { SIMD3($0.x, $0.y, 0) }, radius: radius, cyclical: cyclical) }
    public convenience init(graphNodes: [GKGraphNode], radius: Float) {
        self.init(points: graphNodes.compactMap { node -> SIMD3<Float>? in
            if let node = node as? GKGraphNode2D { return .init(node.position.x, node.position.y, 0) }; if let node = node as? GKGridGraphNode { return .init(Float(node.gridPosition.x), Float(node.gridPosition.y), 0) }
            return (node as? GKGraphNode3D)?.position
        }, radius: radius, cyclical: false)
    }
    open var numPoints: Int { points.count }
    open func float2(at index: Int) -> vector_float2 { .init(points[index].x, points[index].y) }
    open func float3(at index: Int) -> vector_float3 { points[index] }
    open func point(at index: Int) -> vector_float2 { float2(at: index) }

    private var sides: [(SIMD3<Float>, SIMD3<Float>)] { let all = Array(zip(points, points.dropFirst())); return isCyclical && points.count > 2 ? all + [(points.last!, points[0])] : all }
    /// The nearest point of the line, and how far along the line it lies
    func nearest(_ p: SIMD3<Float>) -> (point: SIMD3<Float>, along: Float) {
        var best = (points.first ?? p, Float(0)), far = Float.infinity, done: Float = 0
        for (a, b) in sides {
            let d = b - a, l = simd_length(d), t = l == 0 ? 0 : min(max(simd_dot(p - a, d) / (l * l), 0), 1), on = a + d * t, off = simd_distance(on, p)
            if off < far { far = off; best = (on, done + t * l) }; done += l
        }
        return best
    }
    func point(along distance: Float) -> SIMD3<Float> {
        let sides = sides, whole = sides.reduce(0) { $0 + simd_distance($1.0, $1.1) }; guard whole > 0 else { return points.first ?? .zero }
        var left = distance; if isCyclical { left = left.truncatingRemainder(dividingBy: whole); if left < 0 { left += whole } } else { left = min(max(left, 0), whole) }
        for (a, b) in sides { let l = simd_distance(a, b); if left <= l, l > 0 { return a + (b - a) * (left / l) }; left -= l }
        return sides.last!.1
    }
}

/// What an agent wants. Each one gives a push, in the way of Craig Reynolds' steering behaviors.
open class GKGoal: NSObject, NSCopying {
    let push: (GKAgent, Float) -> SIMD3<Float>
    init(_ push: @escaping (GKAgent, Float) -> SIMD3<Float>) { self.push = push; super.init() }
    open func copy(with zone: NSZone? = nil) -> Any { self }

    public convenience init(toSeekAgent agent: GKAgent) { self.init { me, _ in me.towards(agent.place) } }
    public convenience init(toFleeAgent agent: GKAgent) { self.init { me, _ in me.away(agent.place) } }
    public convenience init(toReachTargetSpeed speed: Float) { self.init { me, _ in me.heading * (speed - me.speed) } }
    public convenience init(toWander speed: Float) {
        self.init { me, time in
            func small() -> Float { .random(in: -1...1) }
            var whim = me.whim + SIMD3(small(), small(), me.flat ? 0 : small()) * min(max(time * 8, 0.05), 0.5); let l = simd_length(whim); whim = l > 1e-5 ? whim / l : me.heading; me.whim = whim
            let to = me.heading * 1.5 + whim, long = simd_length(to); return (long > 1e-5 ? to / long : me.heading) * speed - me.motion
        }
    }
    public convenience init(toInterceptAgent target: GKAgent, maxPredictionTime: TimeInterval) {
        self.init { me, _ in
            let time = min(simd_distance(target.place, me.place) / max(me.speed, me.maxSpeed, 1e-5), Float(maxPredictionTime)); return me.towards(target.place + target.motion * time)
        }
    }
    /// Around agents that will come too close
    public convenience init(toAvoid agents: [GKAgent], maxPredictionTime: TimeInterval) {
        self.init { me, _ in
            var soonest = Float(maxPredictionTime), threat: GKAgent?, there = SIMD3<Float>.zero
            for other in agents where other !== me {
                let apart = other.place - me.place, closing = other.motion - me.motion, speed = simd_length_squared(closing), time = speed < 1e-9 ? 0 : max(-simd_dot(apart, closing) / speed, 0), gap = apart + closing * time
                if time <= soonest, simd_length(gap) < me.radius + other.radius { soonest = time; threat = other; there = gap }
            }
            guard let threat else { return .zero }
            var from = -there; if simd_length(from) < 1e-3 { from = side(threat.place - me.place, me) }
            return simd_normalize(from) * me.maxSpeed
        }
    }
    /// Around things that stand in the way
    public convenience init(toAvoid obstacles: [GKObstacle], maxPredictionTime: TimeInterval) {
        self.init { me, _ in
            let steps = 16; guard me.speed > 1e-5 || obstacles.contains(where: { $0.nearest(me.place).far < me.radius }) else { return .zero }
            for i in 0...steps {
                let ahead = me.place + me.motion * Float(maxPredictionTime) * Float(i) / Float(steps)
                for obstacle in obstacles {
                    let (point, far) = obstacle.nearest(ahead); guard far < me.radius else { continue }
                    var out = far < 0 ? point - ahead : ahead - point; if simd_length(out) < 1e-4 { out = side(me.motion, me) }; out = simd_normalize(out)
                    // Only what leads aside helps, or the agent would just stop
                    let aside = out - me.heading * simd_dot(out, me.heading); if i > 0 { out = simd_length(aside) > 0.05 ? simd_normalize(aside) : side(me.motion, me) }
                    return out * me.maxSpeed * (i == 0 ? 2 : 1)
                }
            }
            return .zero
        }
    }
    public convenience init(toSeparateFrom agents: [GKAgent], maxDistance: Float, maxAngle: Float) {
        self.init { me, _ in
            let near = me.neighbours(agents, maxDistance, maxAngle); guard !near.isEmpty else { return .zero }
            let sum = near.reduce(SIMD3<Float>.zero) { let d = me.place - $1.place, l = max(simd_length_squared(d), 1e-6); return $0 + d / l }; let l = simd_length(sum); return l > 1e-6 ? sum / l * me.maxSpeed : .zero
        }
    }
    public convenience init(toAlignWith agents: [GKAgent], maxDistance: Float, maxAngle: Float) {
        self.init { me, _ in let near = me.neighbours(agents, maxDistance, maxAngle); return near.isEmpty ? .zero : near.reduce(.zero) { $0 + $1.motion } / Float(near.count) - me.motion }
    }
    public convenience init(toCohereWith agents: [GKAgent], maxDistance: Float, maxAngle: Float) {
        self.init { me, _ in let near = me.neighbours(agents, maxDistance, maxAngle); return near.isEmpty ? .zero : me.towards(near.reduce(.zero) { $0 + $1.place } / Float(near.count)) }
    }
    public convenience init(toStayOn path: GKPath, maxPredictionTime: TimeInterval) {
        self.init { me, _ in let next = me.place + me.motion * Float(maxPredictionTime), on = path.nearest(next).point; return simd_distance(on, next) > path.radius ? me.towards(on) : .zero }
    }
    public convenience init(toFollow path: GKPath, maxPredictionTime: TimeInterval, forward: Bool) {
        self.init { me, _ in
            let time = Float(maxPredictionTime), next = me.place + me.motion * time, here = path.nearest(me.place).along, step = max(me.speed, me.maxSpeed * 0.5) * max(time, 0.1), to = path.point(along: here + (forward ? step : -step)), on = path.nearest(next)
            let right = simd_dot(me.motion, to - me.place) > 0; return right && me.speed > me.maxSpeed * 0.5 && simd_distance(on.point, next) < path.radius ? me.heading * (me.maxSpeed - me.speed) : me.towards(to)
        }
    }
    public convenience init(toAvoidAgents agents: [GKAgent], maxPredictionTime: TimeInterval) { self.init(toAvoid: agents, maxPredictionTime: maxPredictionTime) }
    public convenience init(toAvoidObstacles obstacles: [GKObstacle], maxPredictionTime: TimeInterval) { self.init(toAvoid: obstacles, maxPredictionTime: maxPredictionTime) }
    public convenience init(toSeparateFromAgents agents: [GKAgent], maxDistance: Float, maxAngle: Float) { self.init(toSeparateFrom: agents, maxDistance: maxDistance, maxAngle: maxAngle) }
    public convenience init(toAlignWithAgents agents: [GKAgent], maxDistance: Float, maxAngle: Float) { self.init(toAlignWith: agents, maxDistance: maxDistance, maxAngle: maxAngle) }
    public convenience init(toCohereWithAgents agents: [GKAgent], maxDistance: Float, maxAngle: Float) { self.init(toCohereWith: agents, maxDistance: maxDistance, maxAngle: maxAngle) }
    public convenience init(toStayOnPath path: GKPath, maxPredictionTime: TimeInterval) { self.init(toStayOn: path, maxPredictionTime: maxPredictionTime) }
    public convenience init(toFollowPath path: GKPath, maxPredictionTime: TimeInterval, forward: Bool) { self.init(toFollow: path, maxPredictionTime: maxPredictionTime, forward: forward) }
}
private func side(_ way: SIMD3<Float>, _ me: GKAgent) -> SIMD3<Float> { let d = simd_length(way) > 1e-5 ? simd_normalize(way) : me.heading; return me.flat || abs(d.z) < 0.9 ? { let s = SIMD3(-d.y, d.x, 0); return simd_length(s) > 1e-5 ? simd_normalize(s) : SIMD3(1, 0, 0) }() : SIMD3(1, 0, 0) }
extension GKAgent {
    func towards(_ p: SIMD3<Float>) -> SIMD3<Float> { let d = p - place, l = simd_length(d); return l < 1e-5 ? -motion : d / l * maxSpeed - motion }
    func away(_ p: SIMD3<Float>) -> SIMD3<Float> { let d = place - p, l = simd_length(d); return (l < 1e-5 ? heading : d / l) * maxSpeed - motion }
    /// Agents close by, within an angle of where this one looks
    func neighbours(_ all: [GKAgent], _ far: Float, _ angle: Float) -> [GKAgent] {
        all.filter { other in
            guard other !== self else { return false }
            let d = other.place - place, l = simd_length(d); guard l <= far else { return false }
            return l < 1e-5 || acosf(min(max(simd_dot(d / l, heading), -1), 1)) <= angle
        }
    }
}

open class GKBehavior: NSObject, NSCopying {
    fileprivate(set) var goals: [(goal: GKGoal, weight: Float)] = []
    public override init() { super.init() }
    public convenience init(goal: GKGoal, weight: Float) { self.init(); setWeight(weight, for: goal) }
    public convenience init(goals: [GKGoal]) { self.init(); for goal in goals { setWeight(1, for: goal) } }
    public convenience init(goals: [GKGoal], andWeights weights: [NSNumber]) { self.init(); for (goal, weight) in zip(goals, weights) { setWeight(weight.floatValue, for: goal) } }
    public convenience init(weightedGoals: [GKGoal: NSNumber]) { self.init(); for (goal, weight) in weightedGoals { setWeight(weight.floatValue, for: goal) } }
    open func setWeight(_ weight: Float, for goal: GKGoal) { if let i = goals.firstIndex(where: { $0.goal === goal }) { goals[i].weight = weight } else { goals.append((goal, weight)) } }
    open func weight(for goal: GKGoal) -> Float { goals.first { $0.goal === goal }?.weight ?? 0 }
    open func remove(_ goal: GKGoal) { goals.removeAll { $0.goal === goal } }
    open func removeAllGoals() { goals = [] }
    open var goalCount: Int { goals.count }
    /*@nonobjc*/ open subscript(index: Int) -> GKGoal { goals[index].goal }
    /*@nonobjc*/ open subscript(goal: GKGoal) -> NSNumber! { get { goals.first { $0.goal === goal }.map { NSNumber(value: $0.weight) } } set { if let newValue { setWeight(newValue.floatValue, for: goal) } else { remove(goal) } } }
    func push(_ agent: GKAgent, _ time: Float) -> SIMD3<Float> { goals.reduce(.zero) { $0 + $1.goal.push(agent, time) * $1.weight } }
    open func copy(with zone: NSZone? = nil) -> Any { let other = GKBehavior(); other.goals = goals; return other }
}
extension GKBehavior: Sequence { public func makeIterator() -> AnyIterator<GKGoal> { AnyIterator(goals.map(\.goal).makeIterator()) } }
open class GKCompositeBehavior: GKBehavior {
    private var behaviors: [(behavior: GKBehavior, weight: Float)] = []
    public convenience init(behaviors: [GKBehavior]) { self.init(); for one in behaviors { setWeight(1, for: one) } }
    public convenience init(behaviors: [GKBehavior], andWeights weights: [NSNumber]) { self.init(); for (one, weight) in zip(behaviors, weights) { setWeight(weight.floatValue, for: one) } }
    open func setWeight(_ weight: Float, for behavior: GKBehavior) { if let i = behaviors.firstIndex(where: { $0.behavior === behavior }) { behaviors[i].weight = weight } else { behaviors.append((behavior, weight)) } }
    open func weight(for behavior: GKBehavior) -> Float { behaviors.first { $0.behavior === behavior }?.weight ?? 0 }
    open func remove(_ behavior: GKBehavior) { behaviors.removeAll { $0.behavior === behavior } }
    open func removeAllBehaviors() { behaviors = [] }
    open var behaviorCount: Int { behaviors.count }
    /*@nonobjc*/ open subscript(index: Int) -> GKBehavior { behaviors[index].behavior }
    /*@nonobjc*/ open subscript(behavior: GKBehavior) -> NSNumber { get { NSNumber(value: weight(for: behavior)) } set { setWeight(newValue.floatValue, for: behavior) } }
    override func push(_ agent: GKAgent, _ time: Float) -> SIMD3<Float> { behaviors.reduce(super.push(agent, time)) { $0 + $1.behavior.push(agent, time) * $1.weight } }
    open override func copy(with zone: NSZone? = nil) -> Any { let other = GKCompositeBehavior(); other.goals = goals; other.behaviors = behaviors; return other }
}
