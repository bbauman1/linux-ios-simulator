import GameplayKit
import SceneKit
import SpriteKit
import UIKit

final class Turret: GKComponent { var ticks = 0; override func update(deltaTime seconds: TimeInterval) { ticks += 1 } }

@main struct GameSceneTests {
  @MainActor static func main() {
    // Entities and nodes
    let sprite = SKSpriteNode(color: .red, size: CGSize(width: 10, height: 20)), entity = GKEntity(), link = GKSKNodeComponent(node: sprite), turret = Turret()
    entity.addComponent(link); entity.addComponent(turret); check(sprite.entity === entity, "the node knows its entity"); check(sprite.entity?.component(ofType: Turret.self) === turret, "and so its components")
    let target = GKAgent2D(); target.position = .init(100, 0)
    let agent = GKAgent2D(); agent.maxSpeed = 50; agent.maxAcceleration = 200; agent.delegate = link; agent.behavior = GKBehavior(goal: GKGoal(toSeekAgent: target), weight: 1); entity.addComponent(agent)
    sprite.position = CGPoint(x: 0, y: 5); for _ in 0..<60 { entity.update(deltaTime: 1.0 / 60) }
    check(abs(sprite.position.x - 50 * exp(-1)) < 1 && sprite.position.y > 0 && sprite.position.y < 5, "an agent moves its node \(sprite.position)"); same(turret.ticks, 60, "every component is updated")
    entity.removeComponent(ofType: GKSKNodeComponent.self); check(sprite.entity == nil, "gone")
    let solid = SCNNode(), body = GKEntity(), flyer = GKAgent3D(), part = GKSCNNodeComponent(node: solid); body.addComponent(part); check(solid.entity === body, "SceneKit too")
    flyer.delegate = part; let far = GKAgent3D(); far.position = .init(0, 0, 9); flyer.behavior = GKBehavior(goal: GKGoal(toSeekAgent: far), weight: 1); for _ in 0..<60 { flyer.update(deltaTime: 1.0 / 60) }; check(solid.position.z > 0.2, "and moves")

    // Obstacles from nodes
    let scene = SKScene(size: CGSize(width: 200, height: 200)), wall = SKSpriteNode(color: .blue, size: CGSize(width: 20, height: 40)), holder = SKNode(); holder.position = CGPoint(x: 50, y: 60); holder.addChild(wall); scene.addChild(holder)
    func box(_ o: GKPolygonObstacle) -> [Int] { let v = (0..<o.vertexCount).map { o.vertex(at: $0) }; return [v.map(\.x).min()!, v.map(\.y).min()!, v.map(\.x).max()!, v.map(\.y).max()!].map { Int($0.rounded()) } }
    same(SKNode.obstacles(fromNodeBounds: [wall]).map(box), [[40, 40, 60, 80]], "bounds")
    wall.physicsBody = SKPhysicsBody(circleOfRadius: 8); same(SKNode.obstacles(fromNodePhysicsBodies: [wall, holder]).map(box), [[42, 52, 58, 68]], "body, and none without one")
    let ring = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { _ in UIColor.red.setFill(); UIBezierPath(ovalIn: CGRect(x: 10, y: 10, width: 20, height: 20)).fill() }
    let ball = SKSpriteNode(texture: SKTexture(image: ring)); ball.position = CGPoint(x: 100, y: 100); scene.addChild(ball)
    let outline = SKNode.obstacles(fromSpriteTextures: [ball], accuracy: 0.5); check(outline.count == 1 && zip(box(outline[0]), [90, 90, 110, 110]).allSatisfy { abs($0 - $1) <= 2 } && outline[0].vertexCount > 5, "picture \(outline.map(box))")
    let graph = GKObstacleGraph<GKGraphNode2D>(obstacles: SKNode.obstacles(fromNodeBounds: [wall]), bufferRadius: 5), a = GKGraphNode2D(point: .init(0, 60)), b = GKGraphNode2D(point: .init(150, 60)); graph.connectUsingObstacles(node: a); graph.connectUsingObstacles(node: b); same(graph.findPath(from: a, to: b).count, 4, "a way around a node")

    // Noise as a picture
    let noise = GKNoise(GKCheckerboardNoiseSource(squareSize: 1), gradientColors: [-1: .blue, 1: .green]); same(noise.gradientColors.count, 2, "colors")
    let map = GKNoiseMap(noise, size: .init(2, 2), origin: .init(0, 0), sampleCount: .init(20, 10), seamless: false), picture = SKTexture(noiseMap: map); same(picture.size(), CGSize(width: 20, height: 10), "size of a noise texture")
    map.setValue(0, at: .init(0, 0)); let bytes = SKTexture(noiseMap: map).cgImage().dataProvider!.data! as Data; same([UInt8](bytes[(9 * 20) * 4..<(9 * 20 + 1) * 4]), [0, 128, 128, 255], "halfway between colors, at the bottom left"); same([UInt8](bytes[0..<4]), [0, 0, 255, 255], "blue at the top left")

    // Xcode's template for games
    guard let game = GKScene(fileNamed: "Small"), let root = game.rootNode as? SKScene else { check(false, "no scene"); finish("Game scenes") }
    same(root.size, CGSize(width: 320, height: 480), "the scene of the file"); check(GKScene(fileNamed: "Missing") == nil, "missing"); game.addEntity(entity); game.addEntity(entity); same(game.entities.count, 1, "entities"); game.addGraph(graph, name: "ways"); check(game.graphs["ways"] === graph, "graphs"); game.removeGraph("ways"); same(game.graphs.count, 0, "removed")
    finish("Game scenes")
  }
}
