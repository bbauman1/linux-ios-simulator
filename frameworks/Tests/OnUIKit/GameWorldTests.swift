import Foundation
import GameplayKit
import simd

final class Watcher: NSObject, GKAgentDelegate {
    var before = 0, after = 0
    func agentWillUpdate(_ agent: GKAgent) { before += 1 }
    func agentDidUpdate(_ agent: GKAgent) { after += 1 }
}
final class Station: GKGraphNode2D, @unchecked Sendable {}
@MainActor func agent(_ x: Float, _ y: Float, speed: Float = 10, _ behavior: GKBehavior? = nil) -> GKAgent2D {
    let a = GKAgent2D(); a.position = .init(x, y); a.maxSpeed = speed; a.maxAcceleration = 50; a.behavior = behavior; return a
}
@MainActor func run(_ agents: [GKAgent], _ seconds: Double, each: () -> Void = {}) { for _ in 0..<Int(seconds * 60) { for a in agents { a.update(deltaTime: 1.0 / 60) }; each() } }

@main struct GameWorldTests {
    @MainActor static func main() {
        // Noise
        let perlin = GKPerlinNoiseSource(frequency: 2, octaveCount: 4, persistence: 0.5, lacunarity: 2, seed: 7), noise = GKNoise(perlin)
        let map = GKNoiseMap(noise, size: .init(4, 4), origin: .init(0, 0), sampleCount: .init(64, 64), seamless: false)
        var values: [Float] = []; for y in 0..<64 { for x in 0..<64 { values.append(map.value(at: .init(Int32(x), Int32(y)))) } }
        let mean = values.reduce(0, +) / Float(values.count)
        check(values.allSatisfy { $0.isFinite && abs($0) < 2 }, "noise stays small"); check(abs(mean) < 0.2, "noise is balanced \(mean)")
        check((values.max()! - values.min()!) > 0.7, "noise varies")
        check(zip(values, values.dropFirst()).enumerated().allSatisfy { $0.offset % 64 == 63 || abs($0.element.0 - $0.element.1) < 0.6 }, "noise is smooth")
        let again = GKNoiseMap(GKNoise(GKPerlinNoiseSource(frequency: 2, octaveCount: 4, persistence: 0.5, lacunarity: 2, seed: 7)), size: .init(4, 4), origin: .init(0, 0), sampleCount: .init(64, 64), seamless: false)
        same(again.value(at: .init(13, 40)), map.value(at: .init(13, 40)), "same seed, same noise")
        perlin.seed = 8; check(GKNoiseMap(noise, size: .init(4, 4), origin: .init(0, 0), sampleCount: .init(64, 64), seamless: false).value(at: .init(13, 40)) != map.value(at: .init(13, 40)), "another seed")
        same(map.interpolatedValue(at: .init(3, 5)), map.value(at: .init(3, 5)), "between samples")
        check(abs(map.interpolatedValue(at: .init(3.5, 5)) - (map.value(at: .init(3, 5)) + map.value(at: .init(4, 5))) / 2) < 1e-6, "halfway")
        map.setValue(5, at: .init(0, 0)); same(map.value(at: .init(0, 0)), 5, "a value that was set")
        let tile = GKNoiseMap(noise, size: .init(3.3, 3.3), origin: .init(0.2, 0.1), sampleCount: .init(400, 400), seamless: true)
        check((0..<400).allSatisfy { abs(tile.value(at: .init(0, $0)) - tile.value(at: .init(399, $0))) < 0.1 && abs(tile.value(at: .init($0, 0)) - tile.value(at: .init($0, 399))) < 0.1 }, "seamless edges meet")
        same(GKNoiseMap().sampleCount, vector_int2(100, 100), "default samples")

        let flat = GKNoise(GKConstantNoiseSource(value: 0.5)); flat.invert(); same(flat.value(atPosition: .zero), -0.5, "invert"); flat.applyAbsoluteValue(); same(flat.value(atPosition: .zero), 0.5, "absolute")
        flat.add(GKNoise(GKConstantNoiseSource(value: 1))); flat.multiply(GKNoise(GKConstantNoiseSource(value: 2))); same(flat.value(atPosition: .zero), 3, "add and multiply")
        flat.clamp(lowerBound: -1, upperBound: 1); same(flat.value(atPosition: .zero), 1, "clamp")
        flat.minimum(GKNoise(GKConstantNoiseSource(value: 0.25))); same(flat.value(atPosition: .zero), 0.25, "minimum")
        flat.remapValues(toCurveWithControlPoints: [-1: -1, 0.25: 0.75, 1: 1]); same(flat.value(atPosition: .zero), 0.75, "curve")
        flat.remapValues(toTerracesWithPeaks: [0, 0.5, 1], terracesInverted: false); same(flat.value(atPosition: .zero), 0.625, "terraces")
        let board = GKNoise(GKCheckerboardNoiseSource(squareSize: 1)); same(board.value(atPosition: .init(0.5, 0.5)), 1, "white square"); same(board.value(atPosition: .init(1.5, 0.5)), -1, "black square")
        board.move(by: .init(1, 0, 0)); same(board.value(atPosition: .init(0.5, 0.5)), -1, "moved"); board.scale(by: .init(2, 2, 2)); same(board.value(atPosition: .init(0.2, 0.2)), -1, "scaled")
        let rings = GKNoise(GKCylindersNoiseSource(frequency: 1)); same(rings.value(atPosition: .init(3, 0)), 1, "on a ring"); same(rings.value(atPosition: .init(0, 2.5)), -1, "between rings")
        let ball = GKNoise(GKSpheresNoiseSource(frequency: 1)); ball.move(by: .init(0, 0, 0.5)); same(ball.value(atPosition: .zero), -1, "inside a sphere")
        let quarter = GKNoise(GKCheckerboardNoiseSource(squareSize: 1)); quarter.rotate(by: .init(0, 0, .pi / 2)); same(quarter.value(atPosition: .init(0.5, 0.5)), -1, "a quarter turn")
        let cells = GKNoise(GKVoronoiNoiseSource(frequency: 1, displacement: 1, distanceEnabled: false, seed: 1)), here = cells.value(atPosition: .init(0.5, 0.5))
        check((0..<40).filter { cells.value(atPosition: .init(0.5 + Float($0) * 0.01, 0.5)) == here }.count > 5, "cells are flat")
        let pick = GKNoise(componentNoises: [GKNoise(GKConstantNoiseSource(value: 0)), GKNoise(GKConstantNoiseSource(value: 1))], selectionNoise: GKNoise(GKCheckerboardNoiseSource(squareSize: 1)))
        same(pick.value(atPosition: .init(0.5, 0.5)), 1, "chosen high"); same(pick.value(atPosition: .init(1.5, 0.5)), 0, "chosen low")
        for source in [GKBillowNoiseSource(frequency: 1, octaveCount: 5, persistence: 0.5, lacunarity: 2, seed: 3), GKRidgedNoiseSource(frequency: 1, octaveCount: 5, lacunarity: 2, seed: 3)] as [GKNoiseSource] {
            let n = GKNoise(source), v = (0..<900).map { n.value(atPosition: .init(Float($0 % 30) * 0.17, Float($0 / 30) * 0.17)) }; check(v.allSatisfy { $0 > -1.6 && $0 < 1.6 } && v.max()! - v.min()! > 0.8, "\(type(of: source)) \(v.min()!) \(v.max()!)")
        }

        // Agents
        let goal = agent(100, 0), seeker = agent(0, 0, GKBehavior(goal: GKGoal(toSeekAgent: goal), weight: 1)), watcher = Watcher(); seeker.delegate = watcher
        run([seeker], 5); check(seeker.position.x > 40 && abs(seeker.position.y) < 0.01, "seeks \(seeker.position)"); same(watcher.before, 300, "told before"); same(watcher.after, 300, "told after"); check(abs(seeker.rotation) < 0.01, "looks ahead"); check(seeker.speed <= 10.001, "no faster than allowed")
        let scared = agent(1, 1, GKBehavior(goal: GKGoal(toFleeAgent: agent(0, 0)), weight: 1)); run([scared], 2); check(scared.position.x > 5 && scared.position.y > 5, "flees")
        let runner = agent(0, 0, GKBehavior(goal: GKGoal(toReachTargetSpeed: 4), weight: 1)); run([runner], 6); check(abs(runner.speed - 4) < 0.1, "reaches speed \(runner.speed)")
        let wanderer = agent(0, 0, GKBehavior(goal: GKGoal(toWander: 5), weight: 1)); var turns: Set<Int> = []; run([wanderer], 20) { turns.insert(Int(wanderer.rotation * 4)) }; check(turns.count > 3 && wanderer.speed > 2, "wanders \(turns.count) \(wanderer.speed)")
        let prey = agent(50, -50, GKBehavior(goal: GKGoal(toReachTargetSpeed: 8), weight: 1)); prey.rotation = .pi / 2; let hunter = agent(0, 0, speed: 12, GKBehavior(goal: GKGoal(toInterceptAgent: prey, maxPredictionTime: 5), weight: 1))
        var closest = Float.infinity; run([prey, hunter], 14) { closest = min(closest, simd_distance(prey.position, hunter.position)) }; check(closest < 3, "intercepts \(closest)")
        let rock = GKCircleObstacle(radius: 5); rock.position = .init(30, 0.5); let end = agent(60, 0), careful = agent(0, 0, GKBehavior(goals: [GKGoal(toAvoid: [rock], maxPredictionTime: 2), GKGoal(toSeekAgent: end)], andWeights: [10, 1])); careful.radius = 1
        var gap = Float.infinity; run([careful], 9) { gap = min(gap, simd_distance(careful.position, rock.position)) }; check(gap > 5, "goes around a rock \(gap)"); check(simd_distance(careful.position, end.position) < 15, "and arrives \(careful.position)")
        let wall = GKPolygonObstacle(points: [.init(20, -10), .init(24, -10), .init(24, 3), .init(20, 3)]), other = agent(0, 0, GKBehavior(goals: [GKGoal(toAvoid: [wall], maxPredictionTime: 2), GKGoal(toSeekAgent: end)], andWeights: [10, 1])); other.radius = 1
        var hit = false; run([other], 12) { let p = other.position; if p.x > 20 && p.x < 24 && p.y > -10 && p.y < 3 { hit = true } }; check(!hit, "goes around a wall"); check(simd_distance(other.position, end.position) < 15, "and arrives there too \(other.position)")
        let one = agent(0, 0.2), two = agent(40, 0); one.behavior = GKBehavior(goals: [GKGoal(toAvoid: [two], maxPredictionTime: 3), GKGoal(toSeekAgent: agent(40, 0.2))], andWeights: [5, 1]); two.behavior = GKBehavior(goals: [GKGoal(toAvoid: [one], maxPredictionTime: 3), GKGoal(toSeekAgent: agent(0, 0))], andWeights: [5, 1])
        var near = Float.infinity; run([one, two], 4) { near = min(near, simd_distance(one.position, two.position)) }; check(near > 0.9, "agents pass each other \(near)")
        let flock = (0..<12).map { agent(Float($0 % 4) * 6, Float($0 / 4) * 6) }; for (i, a) in flock.enumerated() { a.rotation = Float(i); a.speed = 5; a.behavior = GKBehavior(goals: [GKGoal(toSeparateFrom: flock, maxDistance: 3, maxAngle: .pi), GKGoal(toAlignWith: flock, maxDistance: 60, maxAngle: .pi), GKGoal(toCohereWith: flock, maxDistance: 60, maxAngle: .pi)], andWeights: [2, 3, 1]) }
        run(flock, 10); let middle = flock.reduce(SIMD2<Float>.zero) { $0 + $1.position } / 12; check(flock.allSatisfy { simd_distance($0.position, middle) < 20 }, "a flock stays together"); let way = flock.reduce(SIMD2<Float>.zero) { $0 + $1.velocity } / 12; check(flock.allSatisfy { simd_distance($0.velocity, way) < 6 }, "and goes one way")
        let square = GKPath(points: [SIMD2<Float>(0, 0), .init(40, 0), .init(40, 40), .init(0, 40)], radius: 2, cyclical: true), follower = agent(0, -3, GKBehavior(goals: [GKGoal(toFollow: square, maxPredictionTime: 0.5, forward: true), GKGoal(toStayOn: square, maxPredictionTime: 0.5)]))
        var off: Float = 0, corners: Set<Int> = []; run([follower], 25) { let p = follower.position; off = max(off, [abs(p.x), abs(p.y), abs(p.x - 40), abs(p.y - 40)].min()!); for (i, c) in [SIMD2<Float>(0, 0), .init(40, 0), .init(40, 40), .init(0, 40)].enumerated() where simd_distance(p, c) < 6 { corners.insert(i) } }
        same(corners.count, 4, "follows a path around"); check(off < 6, "and stays near it \(off)")
        let deep = GKAgent3D(), target = GKAgent3D(); target.position = .init(0, 30, 30); deep.maxSpeed = 10; deep.maxAcceleration = 50; deep.behavior = GKBehavior(goal: GKGoal(toSeekAgent: target), weight: 1); run([deep], 3); check(deep.position.y > 10 && abs(deep.position.y - deep.position.z) < 0.5, "seeks in space"); check(abs(simd_determinant(deep.rotation) - 1) < 1e-4, "a true rotation")
        let slow = GKGoal(toReachTargetSpeed: 0), both = GKCompositeBehavior(behaviors: [GKBehavior(goal: slow, weight: 2)], andWeights: [3]); same(both.behaviorCount, 1, "composite"); same(both[0].weight(for: slow), 2, "weight"); let plain = GKBehavior(goal: slow, weight: 1); plain[slow] = 4; same(plain[slow], 4, "weight by goal"); same(plain.goalCount, 1, "goals"); plain.remove(slow); same(plain.goalCount, 0, "removed")

        // Rules
        let rules = GKRuleSystem(); rules.state["distance"] = 5; var order: [String] = []
        let late = GKRule(blockPredicate: { $0.grade(forFact: "near") > 0.5 }) { _ in order.append("late") }; late.salience = 10
        let first = GKRule(blockPredicate: { ($0.state["distance"] as! Int) < 10 }) { order.append("near"); $0.assertFact("near" as AnyHashable, grade: 0.6) }
        rules.add([late, first, GKRule(blockPredicate: { _ in false }) { _ in order.append("never") }]); rules.evaluate()
        same(order, ["near", "late"], "rules that wait for facts"); same(rules.executed.count, 2, "executed"); same(rules.agenda.count, 1, "left"); same(rules.grade(forFact: "near"), 0.6, "grade")
        rules.assertFact("near" as AnyHashable, grade: 0.7); same(rules.grade(forFact: "near"), 1, "at most 1"); rules.assertFact("far" as AnyHashable, grade: 0.25); same(rules.minimumGrade(forFacts: ["near", "far"]), 0.25, "fuzzy and"); same(rules.maximumGrade(forFacts: ["near", "far"]), 1, "fuzzy or")
        rules.retractFact("near" as AnyHashable); same(rules.facts.count, 1, "retracted"); rules.reset(); same(rules.facts.count, 0, "reset"); same(rules.agenda.count, 3, "and all rules wait")
        let written = GKRuleSystem(); written.state["health"] = 20; written.add(GKRule(predicate: NSPredicate(format: "$health < 50"), assertingFact: "weak", grade: 1)); written.evaluate(); same(written.grade(forFact: "weak"), 1, "a written condition")

        // Decision trees
        let tree = GKDecisionTree(attribute: "hungry"), root = tree.rootNode!; root.createBranch(value: true, attribute: "eat"); let sleepy = root.createBranch(value: false, attribute: "energy")
        sleepy.createBranch(predicate: NSPredicate(block: { v, _ in ((v as? NSNumber)?.intValue ?? 0) < 5 }), attribute: "sleep"); sleepy.createBranch(predicate: NSPredicate(block: { v, _ in ((v as? NSNumber)?.intValue ?? 0) >= 5 }), attribute: "play")
        same(tree.findAction(forAnswers: ["hungry": NSNumber(value: true)]) as? NSString, "eat", "a value"); same(tree.findAction(forAnswers: ["hungry": NSNumber(value: false), "energy": NSNumber(value: 9)]) as? NSString, "play", "a condition"); check(tree.findAction(forAnswers: [:]) == nil, "no answer")
        func n(_ v: Int) -> NSNumber { NSNumber(value: v) }
        let learned = GKDecisionTree(examples: [[n(1), n(0)], [n(1), n(1)], [n(0), n(0)], [n(0), n(1)]], actions: ["stay", "stay", "go", "swim"] as [NSString], attributes: ["rain", "sun"] as [NSString])
        same(learned.findAction(forAnswers: ["rain": n(1)]) as? NSString, "stay", "asks first what tells most"); same(learned.findAction(forAnswers: ["rain": n(1), "sun": n(1)]) as? NSString, "stay", "learned"); same(learned.findAction(forAnswers: ["rain": n(0), "sun": n(1)]) as? NSString, "swim", "learned in two steps")
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("tree-\(UUID()).json"); check(learned.export(to: file, error: nil), "saves"); same(GKDecisionTree(url: file, error: nil).findAction(forAnswers: ["rain": n(0), "sun": n(0)]) as? NSString, "go", "and loads"); try? FileManager.default.removeItem(at: file)
        let dice = GKDecisionTree(attribute: "roll"); dice.randomSource = GKMersenneTwisterRandomSource(seed: 1); dice.rootNode!.createBranch(weight: 9, attribute: "often"); dice.rootNode!.createBranch(weight: 1, attribute: "rarely")
        let often = (0..<1000).filter { _ in dice.findAction(forAnswers: [:]) as? NSString == "often" }.count; check(often > 850 && often < 950, "by weight \(often)")

        // Spatial trees, against looking at everything
        var random = SystemRandomNumberGenerator(); func f() -> Float { .random(in: 0...100, using: &random) }
        let quads = GKQuadtree<NSNumber>(boundingQuad: GKQuad(quadMin: .init(0, 0), quadMax: .init(100, 100)), minimumCellSize: 1), octs = GKOctree<NSNumber>(boundingBox: GKBox(boxMin: .init(0, 0, 0), boxMax: .init(100, 100, 100)), minimumCellSize: 1), rects = GKRTree<NSNumber>(maxNumberOfChildren: 5)
        var spots: [(NSNumber, SIMD2<Float>, SIMD3<Float>, SIMD2<Float>)] = []
        for i in 0..<500 { let e = NSNumber(value: i), p = SIMD2(f(), f()), q = SIMD3(f(), f(), f()), s = SIMD2(f(), f()) / 20; spots.append((e, p, q, p + s)); quads.add(e, at: p); octs.add(e, at: q); rects.addElement(e, boundingRectMin: p, boundingRectMax: p + s, splitStrategy: .linear) }
        for e in spots[..<100] { check(quads.remove(e.0), "removes"); check(octs.remove(e.0), "removes"); rects.removeElement(e.0, boundingRectMin: e.1, boundingRectMax: e.3) }; spots.removeFirst(100)
        for _ in 0..<50 {
            let a = SIMD2(f(), f()), b = a + SIMD2(f(), f()) / 3, c = SIMD3(f(), f(), f()), d = c + SIMD3(f(), f(), f()) / 2; func ids(_ l: [NSNumber]) -> [Int] { l.map(\.intValue).sorted() }
            check(ids(quads.elements(in: GKQuad(quadMin: a, quadMax: b))) == ids(spots.filter { all($0.1 .>= a) && all($0.1 .<= b) }.map(\.0)), "quadtree finds all")
            check(ids(octs.elements(in: GKBox(boxMin: c, boxMax: d))) == ids(spots.filter { all($0.2 .>= c) && all($0.2 .<= d) }.map(\.0)), "octree finds all")
            check(ids(rects.elements(inBoundingRectMin: a, rectMax: b)) == ids(spots.filter { all($0.1 .<= b) && all($0.3 .>= a) }.map(\.0)), "R-tree finds all")
        }
        check(spots.allSatisfy { quads.elements(at: $0.1).contains($0.0) }, "quadtree finds a place")

        // Ways around obstacles
        let box = GKPolygonObstacle(points: [.init(4, -4), .init(6, -4), .init(6, 4), .init(4, 4)]), graph = GKObstacleGraph<GKGraphNode2D>(obstacles: [box], bufferRadius: 1), start = GKGraphNode2D(point: .init(0, 0)), finish_ = GKGraphNode2D(point: .init(10, 0))
        graph.connectUsingObstacles(node: start); graph.connectUsingObstacles(node: finish_); same(graph.nodes(for: box).count, 4, "a node at each corner")
        let path = graph.findPath(from: start, to: finish_).compactMap { $0 as? GKGraphNode2D }, long = zip(path, path.dropFirst()).reduce(Float(0)) { $0 + simd_distance($1.0.position, $1.1.position) }
        same(path.count, 4, "around the corners"); check(abs(long - (2 * Float(34).squareRoot() + 4)) < 0.01, "the shortest way \(long)")
        let more = GKPolygonObstacle(points: [.init(3, 5.5), .init(7, 5.5), .init(5, 40)]); graph.addObstacles([more]); check(graph.findPath(from: start, to: finish_).allSatisfy { ($0 as! GKGraphNode2D).position.y <= 0 }, "a new obstacle sends it the other way")
        graph.removeAllObstacles(); same(graph.findPath(from: start, to: finish_).count, 2, "straight when all are gone")
        let along = GKPath(graphNodes: path, radius: 1); same(along.numPoints, 4, "a path from nodes")
        let u = GKPolygonObstacle(points: [.init(20, 20), .init(60, 20), .init(60, 60), .init(50, 60), .init(50, 30), .init(30, 30), .init(30, 60), .init(20, 60)]), mesh = GKMeshGraph<GKGraphNode2D>(bufferRadius: 1, minCoordinate: .init(0, 0), maxCoordinate: .init(100, 100))
        mesh.addObstacles([u]); for mode in [.vertices, .centers, .edgeMidpoints, [.centers, .edgeMidpoints]] as [GKMeshGraphTriangulationMode] {
            mesh.triangulationMode = mode; mesh.triangulate()
            let area = (0..<mesh.triangleCount).reduce(Float(0)) { let t = mesh.triangle(at: $1).points; return $0 + abs(simd_cross(t.1 - t.0, t.2 - t.0).z) / 2 }; check(abs(area - (10000 - (42 * 42 - 18 * 30))) < 5, "triangles fill the free area \(area)")
            let inside = GKGraphNode2D(point: .init(40, 40)), outside = GKGraphNode2D(point: .init(40, 5)); mesh.connectUsingObstacles(node: inside); mesh.connectUsingObstacles(node: outside)
            let way = mesh.findPath(from: inside, to: outside) as! [GKGraphNode2D]; check(way.count > 3 && way.contains { $0.position.y > 55 }, "\(mode.rawValue): leaves through the opening \(way.count)")
            mesh.remove([inside, outside])
        }
        let station = GKGraphNode3D(point: .init(1, 2, 3)); same(station.cost(to: GKGraphNode3D(point: .init(1, 2, 8))), 5, "distance in space")
        finish("Game worlds")
    }
}
