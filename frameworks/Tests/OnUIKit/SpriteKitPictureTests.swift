import CoreImage
import GameplayKit
import Metal
import SceneKit
import SpriteKit

/// A scene of 100 x 100 points as 200 x 200 pixels
@MainActor final class Canvas {
  let scene = SKScene(size: CGSize(width: 100, height: 100))
  private let device = MTLCreateSystemDefaultDevice()!, renderer: SKRenderer, target: any MTLTexture, pass = MTLRenderPassDescriptor(), queue: any MTLCommandQueue
  private var time = 10.0
  init() {
    renderer = SKRenderer(device: device); queue = device.makeCommandQueue()!
    let t = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: 200, height: 200, mipmapped: false); t.usage = [.renderTarget, .shaderRead]
    target = device.makeTexture(descriptor: t)!; pass.colorAttachments[0].texture = target; pass.colorAttachments[0].loadAction = .clear
    pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1); renderer.scene = scene; renderer.update(atTime: time)
  }
  func draw() {
    let buffer = queue.makeCommandBuffer()!
    renderer.render(withViewport: CGRect(x: 0, y: 0, width: 200, height: 200), commandBuffer: buffer, renderPassDescriptor: pass); buffer.commit(); buffer.waitUntilCompleted()
  }
  func pass(_ seconds: Double) { for _ in 0..<Int((seconds * 60).rounded()) { time += 1.0 / 60; renderer.update(atTime: time) } }
  /// The color at a place of the scene
  func at(_ x: CGFloat, _ y: CGFloat) -> [Int] {
    var out = [UInt8](repeating: 0, count: 4); target.getBytes(&out, bytesPerRow: 800, from: MTLRegionMake2D(Int(x * 2), Int((100 - y) * 2), 1, 1), mipmapLevel: 0); return out.prefix(3).map(Int.init)
  }
}

@main struct SpriteKitPictureTests {
  @MainActor static func main() {
    func near(_ a: CGFloat, _ b: CGFloat, _ by: CGFloat, _ what: String) { check(abs(a - b) <= by, "\(what): \(a), not \(b)") }
    func color(_ a: [Int], _ b: [Int], _ what: String, _ by: Int = 6) { check(zip(a, b).allSatisfy { abs($0 - $1) <= by }, "\(what): \(a), not \(b)") }
    func plain(_ c: UIColor, _ side: CGFloat = 10) -> SKTexture {
      SKTexture(image: UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { c.setFill(); $0.fill(CGRect(x: 0, y: 0, width: side, height: side)) })
    }
    let canvas = Canvas(), scene = canvas.scene

    // Shaders
    let sprite = SKSpriteNode(color: .white, size: CGSize(width: 100, height: 100)); sprite.position = CGPoint(x: 50, y: 50); scene.addChild(sprite)
    let shader = SKShader(source: """
      float half_of(float v) { return v * 0.5; }
      void main() { vec2 p = v_tex_coord; gl_FragColor = vec4(p.x, half_of(p.y), u_blue * a_part, 1.0); }
      """, uniforms: [SKUniform(name: "u_blue", float: 1)])
    shader.attributes = [SKAttribute(name: "a_part", type: .float)]; sprite.shader = shader; sprite.setValue(SKAttributeValue(float: 0.25), forAttribute: "a_part")
    canvas.draw(); color(canvas.at(75, 50), [191, 64, 64], "a shader's pixel"); color(canvas.at(25, 90), [64, 115, 64], "another")
    shader.uniformNamed("u_blue")?.floatValue = 4; canvas.draw(); color(canvas.at(75, 50), [191, 64, 255], "another number")
    sprite.shader = SKShader(source: "void main() { this is no shader }"); canvas.draw(); color(canvas.at(50, 50), [255, 255, 255], "without a broken one")
    sprite.removeFromParent()

    // A filter over nodes
    let effect = SKEffectNode(), red = SKSpriteNode(color: .red, size: CGSize(width: 60, height: 60)); red.position = CGPoint(x: 50, y: 50)
    effect.filter = CIFilter(name: "CIColorInvert"); effect.addChild(red); scene.addChild(effect)
    canvas.draw(); color(canvas.at(50, 50), [0, 255, 255], "an inverted sprite"); effect.shouldEnableEffects = false; canvas.draw(); color(canvas.at(50, 50), [255, 0, 0], "without effects")
    effect.removeFromParent()

    // Tile maps
    func tile(_ name: String, _ c: UIColor) -> SKTileDefinition { let d = SKTileDefinition(texture: plain(c)); d.name = name; return d }
    let sides: [(String, SKTileAdjacencyMask)] = [("center", .adjacencyAll), ("up", .adjacencyUpEdge), ("upper right", .adjacencyUpperRightEdge), ("right", .adjacencyRightEdge), ("lower right", .adjacencyLowerRightEdge),
      ("down", .adjacencyDownEdge), ("lower left", .adjacencyLowerLeftEdge), ("left", .adjacencyLeftEdge), ("upper left", .adjacencyUpperLeftEdge)]
    let grass = SKTileGroup(rules: sides.map { SKTileGroupRule(adjacency: $0.1, tileDefinitions: [tile($0.0, $0.0 == "center" ? .green : .yellow)]) }), water = SKTileGroup(tileDefinition: tile("water", .blue))
    grass.name = "grass"
    let set = SKTileSet(tileGroups: [grass, water]), map = SKTileMapNode(tileSet: set, columns: 5, rows: 5, tileSize: CGSize(width: 10, height: 10), fillWith: water)
    same(set.defaultTileSize, CGSize(width: 10, height: 10), "a set's size"); same(map.mapSize, CGSize(width: 50, height: 50), "a map's size")
    map.enableAutomapping = false; for c in 1...3 { for r in 1...3 { map.setTileGroup(grass, forColumn: c, row: r) } }
    same(map.tileDefinition(atColumn: 1, row: 1)?.name, "center", "as it is without rules")
    map.enableAutomapping = true; map.setTileGroup(grass, forColumn: 2, row: 2)
    same((0..<5).reversed().map { r in (0..<5).map { map.tileDefinition(atColumn: $0, row: r)?.name ?? "-" }.joined(separator: ",") },
         ["water,water,water,water,water", "water,upper left,up,upper right,water", "water,left,center,right,water", "water,lower left,down,lower right,water", "water,water,water,water,water"], "edges by the neighbors")
    map.position = CGPoint(x: 50, y: 50); scene.addChild(map); canvas.draw()
    color(canvas.at(50, 50), [0, 255, 0], "the middle tile"); color(canvas.at(41, 41), [255, 255, 0], "an edge"); color(canvas.at(30, 30), [0, 0, 255], "water"); color(canvas.at(20, 20), [0, 0, 0], "beside the map")
    map.setTileGroup(nil, forColumn: 0, row: 4); check(map.tileGroup(atColumn: 0, row: 4) == nil && map.tileGroup(atColumn: 9, row: 9) == nil, "no tile")
    canvas.draw(); color(canvas.at(30, 70), [0, 0, 0], "a hole, in the upper left")
    let copy = map.copy() as! SKTileMapNode; same(copy.tileGroup(atColumn: 2, row: 2)?.name, "grass", "a copy has the tiles"); map.removeFromParent()
    for type in [SKTileSetType.grid, .isometric, .hexagonalFlat, .hexagonalPointy] {
      let other = SKTileMapNode(tileSet: SKTileSet(tileGroups: [water], tileSetType: type), columns: 7, rows: 6, tileSize: CGSize(width: 20, height: 16)); var wrong = 0
      for c in 0..<7 { for r in 0..<6 {
        let p = other.centerOfTile(atColumn: c, row: r); if other.tileColumnIndex(fromPosition: p) != c || other.tileRowIndex(fromPosition: p) != r || !other.frame.contains(p) { wrong += 1 }
      } }
      same(wrong, 0, "places of tiles, type \(type.rawValue)")
    }
    let noise = GKNoiseMap(GKNoise(GKPerlinNoiseSource()), size: .init(2, 2), origin: .zero, sampleCount: .init(8, 8), seamless: false)
    let maps = SKTileMapNode.tileMapNodes(tileSet: set, columns: 8, rows: 8, tileSize: CGSize(width: 4, height: 4), from: noise, tileTypeNoiseMapThresholds: [0])
    same(maps.count, 2, "a map for each group"); check((0..<64).allSatisfy { i in maps.filter { $0.tileGroup(atColumn: i % 8, row: i / 8) != nil }.count <= 1 }, "one kind in each place")

    // An arm reaches for a place, as far as its joints turn
    let arm = SKNode(), fore = SKNode(), hand = SKNode(); arm.position = CGPoint(x: 20, y: 20); fore.position = CGPoint(x: 30, y: 0); hand.position = CGPoint(x: 30, y: 0)
    scene.addChild(arm); arm.addChild(fore); fore.addChild(hand); arm.zRotation = 0.3; fore.zRotation = 0.3
    hand.run(.reach(to: CGPoint(x: 40, y: 50), rootNode: arm, duration: 0.5)); canvas.pass(0.6)
    var place = scene.convert(CGPoint.zero, from: hand); near(place.x, 40, 0.5, "reached x"); near(place.y, 50, 0.5, "reached y")
    hand.run(.reach(to: CGPoint(x: 60, y: 30), rootNode: arm, velocity: 100)); canvas.pass(0.1); check(hand.hasActions(), "still on its way"); canvas.pass(0.4)
    place = scene.convert(CGPoint.zero, from: hand); near(place.x, 60, 0.5, "with a speed, x"); near(place.y, 30, 0.5, "with a speed, y"); check(!hand.hasActions(), "there")
    fore.reachConstraints = SKReachConstraints(lowerAngleLimit: -0.1, upperAngleLimit: 0.1); hand.run(.reach(to: CGPoint(x: 30, y: 30), rootNode: arm, duration: 0.1)); canvas.pass(0.2)
    check(abs(fore.zRotation) <= 0.1001, "a stiff joint: \(fore.zRotation)"); arm.removeFromParent()

    // Tilted nodes
    let tilted = SKTransformNode(), card = SKSpriteNode(color: .red, size: CGSize(width: 40, height: 40)); tilted.position = CGPoint(x: 50, y: 50); tilted.addChild(card); scene.addChild(tilted)
    tilted.yRotation = .pi / 3; near(tilted.calculateAccumulatedFrame().width, 20, 0.01, "half as wide"); near(tilted.calculateAccumulatedFrame().height, 40, 0.01, "as high")
    canvas.draw(); color(canvas.at(50, 65), [255, 0, 0], "the tilted card"); color(canvas.at(63, 50), [0, 0, 0], "beside it")
    tilted.setEulerAngles(SIMD3(0.3, -0.5, 1.1)); let q = tilted.quaternion(); tilted.setEulerAngles(.zero); tilted.setQuaternion(q)
    let angles = tilted.eulerAngles(); check(simd_length(angles - SIMD3(0.3, -0.5, 1.1)) < 1e-4, "angles and back: \(angles)"); tilted.removeFromParent()

    // Pixels that the app writes
    let pixels = SKMutableTexture(size: CGSize(width: 4, height: 4)), screen = SKSpriteNode(texture: pixels, size: CGSize(width: 40, height: 40)); screen.position = CGPoint(x: 50, y: 50); scene.addChild(screen)
    nonisolated(unsafe) var length = 0
    pixels.modifyPixelData { start, count in length = count; for i in 0..<count { start!.storeBytes(of: i % 4 == 1 || i % 4 == 3 ? 255 : 0, toByteOffset: i, as: UInt8.self) } }
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)); same(length, 64, "its bytes"); canvas.draw(); color(canvas.at(50, 50), [0, 255, 0], "its new pixels"); screen.removeFromParent()
    let bumps = plain(.gray).generatingNormalMap(withSmoothness: 0, contrast: 1).cgImage(); color(SKTexture(cgImage: bumps).cgImage().dataProvider.flatMap { ($0.data as Data?).map { $0.prefix(3).map(Int.init) } } ?? [], [127, 127, 255], "flat ground")

    // A 3D scene among the nodes
    let world = SCNScene(), box = SCNNode(geometry: SCNBox(width: 1, height: 1, length: 1, chamferRadius: 0)), eye = SCNNode(); box.geometry?.firstMaterial?.lightingModel = .constant
    box.geometry?.firstMaterial?.diffuse.contents = UIColor.blue; eye.camera = SCNCamera(); eye.position = SCNVector3(0, 0, 3); world.rootNode.addChildNode(box); world.rootNode.addChildNode(eye)
    let solid = SK3DNode(viewportSize: CGSize(width: 60, height: 60)); solid.scnScene = world; solid.pointOfView = eye; solid.position = CGPoint(x: 50, y: 50); scene.addChild(solid)
    canvas.pass(0.1); canvas.draw(); color(canvas.at(50, 50), [0, 0, 255], "the box"); color(canvas.at(24, 24), [0, 0, 0], "nothing around it")
    same(solid.hitTest(CGPoint(x: 30, y: 30)).first?.node === box, true, "hit"); same(solid.frame, CGRect(x: 20, y: 20, width: 60, height: 60), "its frame"); solid.removeFromParent()

    // Charged bodies
    let field = SKFieldNode.electricField(), ion = SKNode(); scene.physicsWorld.gravity = .zero; field.falloff = 0; field.strength = 2; ion.position = CGPoint(x: 80, y: 50); field.position = CGPoint(x: 20, y: 50)
    ion.physicsBody = SKPhysicsBody(circleOfRadius: 5); ion.run(.changeCharge(to: 1, duration: 0)); scene.addChild(field); scene.addChild(ion); canvas.pass(0.3); check(ion.position.x < 79.9, "pulled: \(ion.position.x)")
    let ring = SKRegion(radius: 10).byDifference(from: SKRegion(radius: 5)); check(ring.contains(CGPoint(x: 7, y: 0)) && !ring.contains(.zero) && ring.inverse().contains(.zero), "regions")
    finish("SpriteKit's pictures")
  }
}
