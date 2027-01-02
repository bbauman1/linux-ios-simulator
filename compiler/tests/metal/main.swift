// Swift and an Objective-C library work with the same Metal objects, in both directions.
import MetalKit
import SceneKit
import Painter
import CoreImage
import CoreVideo
MainActor.assumeIsolated {
  let device = MTLCreateSystemDefaultDevice()!, painter = Painter(device: device)
  precondition(painter.device === device)
  painter.format = .bgra8Unorm; painter.color = MTLClearColor(red: 0, green: 0.5, blue: 1, alpha: 1)
  weak var seen: (any MTLTexture)?
  do {
    let texture: any MTLTexture = try! painter.texture(of: MTLSize(width: 5, height: 6, depth: 1), usage: [.shaderRead, .renderTarget])
    seen = texture
    precondition(texture.width == 5 && texture.height == 6 && texture.pixelFormat == .bgra8Unorm && texture.usage == [.shaderRead, .renderTarget] && texture.label == "from Objective-C")
    precondition(texture.makeTextureView(pixelFormat: .bgra8Unorm_srgb)?.pixelFormat == .bgra8Unorm_srgb)
    nonisolated(unsafe) var status: MTLCommandBufferStatus?
    painter.clear(texture) { status = $0.status }
    precondition(status == .completed)
    var pixel = [UInt8](repeating: 0, count: 4); texture.getBytes(&pixel, bytesPerRow: 4, from: MTLRegionMake2D(3, 3, 1, 1), mipmapLevel: 0)
    precondition(pixel == [255, 128, 0, 255], "\(pixel)")
    let other = try! painter.texture(of: MTLSize(width: 5, height: 6, depth: 1), usage: [.shaderRead, .shaderWrite])
    painter.blur(texture, into: other, sigma: 2)
    var blurred = [UInt8](repeating: 0, count: 4); other.getBytes(&blurred, bytesPerRow: 4, from: MTLRegionMake2D(0, 5, 1, 1), mipmapLevel: 0)
    precondition(blurred == pixel, "\(blurred)")
  }
  precondition(seen == nil && painter.letsGo())
  do { _ = try painter.texture(of: MTLSize(width: 0, height: 1, depth: 1), usage: .shaderRead); preconditionFailure() } catch { precondition((error as NSError).domain == "Painter" && (error as NSError).code == 3) }
  precondition(try! painter.twice([1, 2, 3, 4]) == [2, 4, 6, 8] && painter.refusesBadSource())
  print("ok Metal's objects go both ways")

  let layer = PaintLayer(); layer.device = device; layer.drawableSize = CGSize(width: 8, height: 4)
  precondition(painter.draws(on: layer, drawable: layer.nextDrawable()) && layer.asked == 1)
  let view = PaintView(frame: CGRect(x: 0, y: 0, width: 20, height: 10), device: device)
  view.isPaused = true; view.draw(); precondition(view.painted == 1)
  view.delegate = painter; view.drawableSize = CGSize(width: 40, height: 20); view.draw()
  precondition(painter.drawn == 1 && view.currentDrawable?.texture.width == 40)
  print("ok Objective-C derives from MTKView and CAMetalLayer")

  let paper = CGContext(data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 16, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  let loaded = painter.load(paper.makeImage()!, options: [.SRGB: false, .origin: MTKTextureLoader.Origin.topLeft])
  precondition(loaded?.width == 4 && [.rgba8Unorm, .bgra8Unorm].contains(loaded!.pixelFormat))
  precondition(painter.byteThroughTextureCache() == 77)
  print("ok Textures from pictures and pixel buffers")

  var pixels: CVPixelBuffer?; precondition(CVPixelBufferCreate(nil, 6, 4, kCVPixelFormatType_32BGRA, nil, &pixels) == 0)
  weak var held: CVPixelBuffer?
  autoreleasepool {
    let whole = CIContext(options: [.workingColorSpace: NSNull()]); whole.render(CIImage(color: CIColor(red: 1, green: 0, blue: 0)).cropped(to: CGRect(x: 0, y: 0, width: 6, height: 4)), to: pixels!)
    let turned = painter.invert(pixels!)!; held = turned
    CVPixelBufferLockBaseAddress(turned, .readOnly); let p = CVPixelBufferGetBaseAddress(turned)!.assumingMemoryBound(to: UInt8.self)
    precondition(p[0] == 255 && p[1] == 255 && p[2] == 0 && p[3] == 255, "\(p[0]) \(p[1]) \(p[2]) \(p[3])"); CVPixelBufferUnlockBaseAddress(turned, .readOnly)
    precondition(painter.width(of: turned) == 6 && painter.width(of: nil) == 0 && "\(CVBufferCopyAttachment(turned, "by" as CFString, nil)!)" == "Objective-C")
    let gray = PaintFilter(); gray.setValue(CIImage(cvPixelBuffer: pixels!), forKey: kCIInputImageKey); gray.inputAmount = 0
    whole.render(gray.outputImage!, to: pixels!); CVPixelBufferLockBaseAddress(pixels!, .readOnly); let g = CVPixelBufferGetBaseAddress(pixels!)!.assumingMemoryBound(to: UInt8.self)
    precondition(g[0] == g[1] && g[1] == g[2] && g[0] > 10 && g[0] < 200, "\(g[0]) \(g[1]) \(g[2])")
  }
  precondition(held == nil)
  print("ok Pixel buffers and Core Image's filters")
  let scene = SCNScene(), picture = painter.box(in: scene, side: 40); var middle = [UInt8](repeating: 0, count: 4), corner = middle
  picture.getBytes(&middle, bytesPerRow: 160, from: MTLRegionMake2D(20, 20, 1, 1), mipmapLevel: 0); picture.getBytes(&corner, bytesPerRow: 160, from: MTLRegionMake2D(1, 1, 1, 1), mipmapLevel: 0)
  precondition(scene.rootNode.childNode(withName: "box", recursively: false)?.geometry is SCNBox && painter.updates == 1)
  precondition(middle[0] > 200 && middle[1] < 80 && corner[0] < 20, "\(middle) \(corner)")
  print("ok SceneKit from Objective-C")
}
// Games written in Objective-C derive their scenes and nodes from SpriteKit's classes, which are Swift's.
MainActor.assumeIsolated {
  var gone = false
  do {
    precondition(SIMGameKinds()); precondition(SIMTileKinds()); print("ok Tile maps, shaders and lights from Objective-C")
    precondition(SIMPlayKinds()); print("ok GameplayKit from Objective-C")
    precondition(SIMPictureKinds()); print("ok Core Image from Objective-C")
    precondition(SIMSpaceKinds()); print("ok Objective-C derives from SCNNode and SCNScene")
    precondition(SIMGameCenterKinds()); print("ok GameKit from Objective-C")
    precondition(SIMOldScene(CommandLine.arguments[1])); print("ok A scene from a keyed unarchiver")
    let scene = GameScene(size: CGSize(width: 100, height: 100)), renderer = SKRenderer(device: MTLCreateSystemDefaultDevice()!)
    scene.ship.onGone = { gone = true }
    renderer.scene = scene
    for i in 0...90 { renderer.update(atTime: Double(i) / 60) }
    precondition(scene.updates >= 90 && scene.physics >= 90 && scene.actions == 1, "\(scene.updates) \(scene.physics) \(scene.actions)")
    precondition(abs(scene.ship.position.x - 70) < 0.01 && scene.ship.shots == 3, "\(scene.ship.position)")
    precondition(scene.nodes(at: CGPoint(x: 70, y: 50)).first is Ship && scene["ship"].count == 1 && scene.calculateAccumulatedFrame().width >= 100)
    let view = SKView(frame: CGRect(x: 0, y: 0, width: 100, height: 100)); view.presentScene(scene)
    precondition(scene.shownIn === view && view.scene === scene && scene.view === view)
    let picture = view.texture(from: scene)!.cgImage(), flock = scene.childNode(withName: "flock") as! Flock
    let paper = CGContext(data: nil, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 400, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    paper.draw(picture, in: CGRect(x: 0, y: 0, width: 100, height: 100)); let p = paper.data!.assumingMemoryBound(to: UInt8.self)
    let at = { (x: Int, y: Int) in [p[(99 - y) * 400 + x * 4], p[(99 - y) * 400 + x * 4 + 1], p[(99 - y) * 400 + x * 4 + 2]] }
    precondition(at(70, 50) == [255, 0, 0] && at(10, 10) == [0, 255, 0] && at(40, 80) == [0, 0, 0], "\(at(70, 50)) \(at(10, 10)) \(at(40, 80))")
    precondition(flock.asked > 0); scene.shownIn = nil; view.presentScene(nil); renderer.scene = nil
  }
  precondition(gone, "the scene stays in memory")
  print("ok Objective-C derives from SKScene, SKSpriteNode and SKNode")
}
