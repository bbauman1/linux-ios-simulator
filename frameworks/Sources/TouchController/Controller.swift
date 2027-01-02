import CoreGraphics
import Foundation
import GameController
import Metal
import MetalKit
import UIKit

open class TCTouchControllerDescriptor: NSObject, @unchecked Sendable {
  private var given: (any MTLDevice)?
  open var device: any MTLDevice { get { given ?? MTLCreateSystemDefaultDevice()! } set { given = newValue } }
  open var colorPixelFormat = MTLPixelFormat.bgra8Unorm, depthAttachmentPixelFormat = MTLPixelFormat.invalid, stencilAttachmentPixelFormat = MTLPixelFormat.invalid, sampleCount = 1
  /// In pixels, and in points
  open var drawableSize = CGSize.zero, size = CGSize.zero
  public override init() {}
  @preconcurrency @MainActor public convenience init(mtkView: MTKView) {
    self.init(); if let device = mtkView.device { self.device = device }; colorPixelFormat = mtkView.colorPixelFormat; sampleCount = mtkView.sampleCount; drawableSize = mtkView.drawableSize; size = mtkView.bounds.size
    let both = mtkView.depthStencilPixelFormat; if both != .stencil8 { depthAttachmentPixelFormat = both }; if [.stencil8, .depth32Float_stencil8].contains(both) { stencilAttachmentPixelFormat = both }
  }
}

/// Draws an app's buttons and sticks over its game, and is a game controller that says what the fingers do.
open class TCTouchController: NSObject, @unchecked Sendable {
  open class var isSupported: Bool { true }
  public let device: any MTLDevice, controller = GCController._touchController(TCGameControllerProductCategoryTouchController)
  open var drawableSize: CGSize, size: CGSize
  open private(set) var isConnected = false
  private let lock = NSRecursiveLock(), format: MTLPixelFormat, pipeline: any MTLRenderPipelineState, depth: any MTLDepthStencilState
  private var all: [_TCControl] = [], fingers: [Int: _TCControl] = [:]
  private static let source = """
    #include <metal_stdlib>
    using namespace metal;
    struct Corner { float4 at [[position]]; float2 uv; };
    struct Picture { float4 box; float4 tint; float glow; float highlighted; };
    vertex Corner touchVertex(uint i [[vertex_id]], constant Picture &p [[buffer(0)]]) {
      float2 uv = float2(i & 1, i >> 1); Corner o; o.at = float4(p.box.xy + uv * p.box.zw, 0, 1); o.uv = uv; return o;
    }
    fragment float4 touchFragment(Corner in [[stage_in]], constant Picture &p [[buffer(0)]], texture2d<float> usual [[texture(0)]], texture2d<float> lit [[texture(1)]]) {
      constexpr sampler s(filter::linear, address::clamp_to_edge); float4 c = usual.sample(s, in.uv);
      if (p.highlighted > 0) c = mix(c, lit.sample(s, in.uv), p.glow); else c = mix(c, float4(c.a), p.glow * 0.5);
      return c * float4(p.tint.rgb * p.tint.a, p.tint.a);
    }
    """
  public init(descriptor: TCTouchControllerDescriptor) {
    device = descriptor.device; drawableSize = descriptor.drawableSize; size = descriptor.size; format = descriptor.colorPixelFormat
    do {
      let library = try device.makeLibrary(source: Self.source, options: nil), d = MTLRenderPipelineDescriptor()
      d.vertexFunction = library.makeFunction(name: "touchVertex"); d.fragmentFunction = library.makeFunction(name: "touchFragment"); d.rasterSampleCount = max(1, descriptor.sampleCount)
      d.depthAttachmentPixelFormat = descriptor.depthAttachmentPixelFormat; d.stencilAttachmentPixelFormat = descriptor.stencilAttachmentPixelFormat
      let color = d.colorAttachments[0]!; color.pixelFormat = format; color.isBlendingEnabled = true; color.sourceRGBBlendFactor = .one; color.sourceAlphaBlendFactor = .one; color.destinationRGBBlendFactor = .oneMinusSourceAlpha; color.destinationAlphaBlendFactor = .oneMinusSourceAlpha
      pipeline = try device.makeRenderPipelineState(descriptor: d)
    } catch { fatalError("TouchController: its shaders can't be built: \(error)") }
    let about = MTLDepthStencilDescriptor(); about.depthCompareFunction = .always; about.isDepthWriteEnabled = false; depth = device.makeDepthStencilState(descriptor: about)!
  }
  deinit { controller._setConnected(false) }

  open var controls: [any TCControl] { lock.withLock { all } }
  open var buttons: [TCButton] { lock.withLock { all.compactMap { $0 as? TCButton } } }
  open var switches: [TCSwitch] { lock.withLock { all.compactMap { $0 as? TCSwitch } } }
  open var throttles: [TCThrottle] { lock.withLock { all.compactMap { $0 as? TCThrottle } } }
  open var thumbsticks: [TCThumbstick] { lock.withLock { all.compactMap { $0 as? TCThumbstick } } }
  open var touchpads: [TCTouchpad] { lock.withLock { all.compactMap { $0 as? TCTouchpad } } }
  open var directionPads: [TCDirectionPad] { lock.withLock { all.compactMap { $0 as? TCDirectionPad } } }
  private func add<T: _TCControl>(_ new: T) -> T { lock.withLock { all.append(new) }; return new }
  @discardableResult open func addButton(descriptor: TCButtonDescriptor) -> TCButton { _ = controller._button(descriptor.label.name); return add(TCButton(descriptor, self)) }
  @discardableResult open func addSwitch(descriptor: TCSwitchDescriptor) -> TCSwitch { _ = controller._button(descriptor.label.name); return add(TCSwitch(descriptor, self)) }
  @discardableResult open func addThrottle(descriptor: TCThrottleDescriptor) -> TCThrottle { add(TCThrottle(descriptor, self)) }
  @discardableResult open func addThumbstick(descriptor: TCThumbstickDescriptor) -> TCThumbstick { _ = controller._pad(descriptor.label.name); return add(TCThumbstick(descriptor, self)) }
  @discardableResult open func addTouchpad(descriptor: TCTouchpadDescriptor) -> TCTouchpad { _ = controller._pad(descriptor.label.name); return add(TCTouchpad(descriptor, self)) }
  @discardableResult open func addDirectionPad(descriptor: TCDirectionPadDescriptor) -> TCDirectionPad {
    if let one = descriptor.compositeLabel { _ = controller._pad(one.name) } else { for label in [descriptor.upLabel, descriptor.downLabel, descriptor.leftLabel, descriptor.rightLabel] { if let label { _ = controller._button(label.name) } } }
    return add(TCDirectionPad(descriptor, self))
  }
  open func removeControl(_ control: any TCControl) {
    lock.withLock { for (finger, held) in fingers where held === control { held.handleTouchEnded(at: held.position); fingers[finger] = nil }; all.removeAll { $0 === control } }
  }
  open func removeAllControls() { controls.forEach(removeControl) }
  open func connect() { isConnected = true; controller._setConnected(true) }
  open func disconnect() { isConnected = false; lock.withLock { fingers.values.forEach { $0.handleTouchEnded(at: $0.position) }; fingers = [:] }; controller._setConnected(false) }

  // MARK: Places

  func place(_ anchor: TCControlLayoutAnchor, _ system: TCControlLayoutAnchorCoordinateSystem) -> CGPoint {
    // On something larger than a phone, relative places are nearer together, within reach of the thumbs.
    let most = system == .relative && min(size.width, size.height) > 600 ? 0.9 : 1, x = CGFloat(anchor.rawValue % 3), y = CGFloat(anchor.rawValue / 3)
    return CGPoint(x: size.width * (0.5 + (x / 2 - 0.5) * most), y: size.height * (0.5 + (y / 2 - 0.5) * most))
  }
  /// Puts the controls of these labels where a game controller has them.
  open func automaticallyLayoutControls(for labels: [TCControlLabel]) {
    let places: [String: (TCControlLayoutAnchor, CGFloat, CGFloat)] = [
      GCInputLeftThumbstick: (.bottomLeft, 110, -110), GCInputDirectionPad: (.bottomLeft, 250, -80), GCInputRightThumbstick: (.bottomRight, -110, -110),
      GCInputButtonA: (.bottomRight, -110, -50), GCInputButtonB: (.bottomRight, -50, -110), GCInputButtonX: (.bottomRight, -170, -110), GCInputButtonY: (.bottomRight, -110, -170),
      GCInputLeftShoulder: (.topLeft, 60, 120), GCInputLeftTrigger: (.topLeft, 60, 60), GCInputRightShoulder: (.topRight, -60, 120), GCInputRightTrigger: (.topRight, -60, 60),
      GCInputButtonOptions: (.topCenter, -40, 40), GCInputButtonMenu: (.topCenter, 40, 40), GCInputLeftThumbstickButton: (.bottomLeft, 60, -210), GCInputRightThumbstickButton: (.bottomRight, -60, -240),
    ]
    lock.withLock {
      let faces = all.contains { [GCInputButtonA, GCInputButtonB, GCInputButtonX, GCInputButtonY].contains($0.label.name) }
      for control in all where labels.contains(control.label) {
        guard var place = places[control.label.name] else { continue }
        if control.label.name == GCInputRightThumbstick, faces { place = (.bottomRight, -260, -80) }  // beside the four buttons
        control.anchor = place.0; control.offset = CGPoint(x: place.1, y: place.2)
      }
    }
  }

  // MARK: Fingers

  private func found(_ point: CGPoint) -> _TCControl? {
    // The one on top first, and one that fills half of the screen last
    let hit = all.filter { $0.isEnabled && $0.contains(point) }, near = hit.filter { $0.colliderShape == .circle || $0.colliderShape == .rect }; let from = near.isEmpty ? hit : near
    return from.reversed().max { $0.zIndex < $1.zIndex }
  }
  open func control(at point: CGPoint) -> (any TCControl)? { lock.withLock { found(point) } }
  @discardableResult open func handleTouchBegan(at point: CGPoint, index: Int) -> Bool {
    lock.withLock { guard let control = found(point), !fingers.values.contains(where: { $0 === control }) else { return false }; fingers[index] = control; control.handleTouchBegan(at: point); return true }
  }
  @discardableResult open func handleTouchMoved(at point: CGPoint, index: Int) -> Bool { lock.withLock { guard let control = fingers[index] else { return false }; control.handleTouchMoved(at: point); return true } }
  @discardableResult open func handleTouchEnded(at point: CGPoint, index: Int) -> Bool { lock.withLock { guard let control = fingers.removeValue(forKey: index) else { return false }; control.handleTouchEnded(at: point); return true } }

  // MARK: Drawing

  private struct Picture { var box: SIMD4<Float>, tint: SIMD4<Float>, glow: Float, highlighted: Float, rest = SIMD2<Float>.zero }
  /// Draws into the pass that the app has open.
  open func render(using encoder: any MTLRenderCommandEncoder) {
    let parts = lock.withLock { all.enumerated().sorted { ($0.element.zIndex, $0.offset) < ($1.element.zIndex, $1.offset) }.flatMap { $0.element.pictures() } }
    guard !parts.isEmpty, size.width > 0, size.height > 0 else { return }
    encoder.pushDebugGroup("TouchController"); encoder.setRenderPipelineState(pipeline); encoder.setDepthStencilState(depth); encoder.setCullMode(.none); encoder.setTriangleFillMode(.fill)
    encoder.setViewport(MTLViewport(originX: 0, originY: 0, width: drawableSize.width, height: drawableSize.height, znear: 0, zfar: 1))
    for (contents, at, glow) in parts {
      for image in contents.images {
        let x = at.x + image.offset.x - image.size.width / 2, y = at.y + image.offset.y - image.size.height / 2, tint = image.parts
        var p = Picture(box: SIMD4(Float(x / size.width * 2 - 1), Float(1 - y / size.height * 2), Float(image.size.width / size.width * 2), Float(-image.size.height / size.height * 2)), tint: tint, glow: Float(glow), highlighted: image.highlightTexture == nil ? 0 : 1)
        encoder.setVertexBytes(&p, length: MemoryLayout<Picture>.stride, index: 0); encoder.setFragmentBytes(&p, length: MemoryLayout<Picture>.stride, index: 0)
        encoder.setFragmentTexture(image.texture, index: 0); encoder.setFragmentTexture(image.highlightTexture ?? image.texture, index: 1); encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
      }
    }
    encoder.popDebugGroup()
  }
  /// A picture of our own for controls, drawn once dark and once lit
  func drawn(_ size: CGSize, _ draw: (CGContext, Bool) -> Void) -> TCControlContents {
    let scale = self.size.width > 0 ? max(1, drawableSize.width / self.size.width) : 3
    func make(_ lit: Bool) -> (any MTLTexture)? { _texture(Int((size.width * scale).rounded(.up)), Int((size.height * scale).rounded(.up)), format.isLinear, device) { c in c.scaleBy(x: scale, y: scale); draw(c, lit) } }
    guard let dark = make(false) else { return TCControlContents(images: []) }
    return TCControlContents(images: [TCControlImage(texture: dark, size: size, highlight: make(true), offset: .zero, tintColor: CGColor(red: 1, green: 1, blue: 1, alpha: 1))])
  }
}
extension MTLPixelFormat { fileprivate var isLinear: Bool { [.bgra8Unorm_srgb, .rgba8Unorm_srgb, .rgba16Float, .bgr10a2Unorm, .rgba32Float].contains(self) && self != .bgr10a2Unorm } }
/// A texture with something drawn. The origin is at the top left.
private func _texture(_ width: Int, _ height: Int, _ srgb: Bool, _ device: any MTLDevice, _ draw: (CGContext) -> Void) -> (any MTLTexture)? {
  guard width > 0, height > 0, let c = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
  c.translateBy(x: 0, y: CGFloat(height)); c.scaleBy(x: 1, y: -1); draw(c); guard let data = c.data else { return nil }
  let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: srgb ? .rgba8Unorm_srgb : .rgba8Unorm, width: width, height: height, mipmapped: false); d.usage = .shaderRead
  guard let texture = device.makeTexture(descriptor: d) else { return nil }
  texture.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: data, bytesPerRow: c.bytesPerRow); return texture
}

open class TCControlImage: NSObject, @unchecked Sendable {
  open var texture: any MTLTexture, highlightTexture: (any MTLTexture)?, size: CGSize, offset: CGPoint, tintColor: CGColor
  public init(texture: any MTLTexture, size: CGSize, highlight highlightTexture: (any MTLTexture)?, offset: CGPoint, tintColor: CGColor) { self.texture = texture; self.size = size; self.highlightTexture = highlightTexture; self.offset = offset; self.tintColor = tintColor }
  public convenience init(texture: any MTLTexture, size: CGSize, highlightTexture: (any MTLTexture)?, offset: CGPoint, tintColor: CGColor) { self.init(texture: texture, size: size, highlight: highlightTexture, offset: offset, tintColor: tintColor) }
  public convenience init(texture: any MTLTexture, size: CGSize) { self.init(texture: texture, size: size, highlight: nil, offset: .zero, tintColor: CGColor(red: 1, green: 1, blue: 1, alpha: 1)) }
  public convenience init?(cgImage: CGImage, size: CGSize, device: any MTLDevice) {
    guard let made = _texture(cgImage.width, cgImage.height, false, device, { c in let w = CGFloat(cgImage.width), h = CGFloat(cgImage.height); c.translateBy(x: 0, y: h); c.scaleBy(x: 1, y: -1); c.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h)) }) else { return nil }
    self.init(texture: made, size: size)
  }
  public convenience init?(uiImage: UIImage, size: CGSize, device: any MTLDevice) { guard let image = uiImage.cgImage else { return nil }; self.init(cgImage: image, size: size, device: device) }
  public convenience init?(CGImage cgImage: CGImage, size: CGSize, device: any MTLDevice) { self.init(cgImage: cgImage, size: size, device: device) }
  public convenience init?(UIImage uiImage: UIImage, size: CGSize, device: any MTLDevice) { self.init(uiImage: uiImage, size: size, device: device) }
  fileprivate var parts: SIMD4<Float> { let c = (tintColor.components ?? [1, 1]).map { Float($0) }; return c.count >= 4 ? SIMD4(c[0], c[1], c[2], c[3]) : c.count >= 2 ? SIMD4(c[0], c[0], c[0], c[1]) : .one }
}
open class TCControlContents: NSObject, @unchecked Sendable {
  public let images: [TCControlImage]
  public init(images: [TCControlImage]) { self.images = images }
  // The looks are our own: a light glass disc with a white sign.
  private static func disc(_ c: CGContext, _ path: CGPath, _ lit: Bool, _ strong: CGFloat = 0.22) {
    c.addPath(path); c.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: lit ? strong + 0.35 : strong)); c.fillPath(); c.addPath(path); c.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.5)); c.setLineWidth(1); c.strokePath()
  }
  private static func shape(_ size: CGSize, _ round: Bool) -> CGPath {
    let box = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1); return round ? CGPath(ellipseIn: box, transform: nil) : CGPath(roundedRect: box, cornerWidth: min(box.width, box.height) / 4, cornerHeight: min(box.width, box.height) / 4, transform: nil)
  }
  private static func sign(_ c: CGContext, _ name: String, _ size: CGSize, _ color: UIColor) {
    guard let image = UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: min(size.width, size.height) * 0.42, weight: .semibold))?.withTintColor(color, renderingMode: .alwaysOriginal) else { return }
    let fit = min(1, size.width * 0.7 / max(image.size.width, 1), size.height * 0.7 / max(image.size.height, 1)), w = image.size.width * fit, h = image.size.height * fit
    UIGraphicsPushContext(c); image.draw(in: CGRect(x: (size.width - w) / 2, y: (size.height - h) / 2, width: w, height: h)); UIGraphicsPopContext()
  }
  open class func buttonContents(forSystemImageNamed imageName: String, size: CGSize, shape: ButtonShape, controller: TCTouchController) -> TCControlContents { controller.drawn(size) { c, lit in disc(c, Self.shape(size, shape == .circle), lit); sign(c, imageName, size, .white) } }
  open class func switchedOnContents(forSystemImageNamed imageName: String, size: CGSize, shape: ButtonShape, controller: TCTouchController) -> TCControlContents { controller.drawn(size) { c, lit in disc(c, Self.shape(size, shape == .circle), lit, 0.85); sign(c, imageName, size, .black) } }
  open class func thumbstickStickBackgroundContents(size: CGSize, controller: TCTouchController) -> TCControlContents { controller.drawn(size) { c, _ in disc(c, shape(size, true), false, 0.15) } }
  open class func thumbstickStickContents(size: CGSize, controller: TCTouchController) -> TCControlContents { controller.drawn(size) { c, lit in disc(c, shape(size, true), lit, 0.5) } }
  open class func throttleBackgroundContents(size: CGSize, controller: TCTouchController) -> TCControlContents { controller.drawn(size) { c, _ in let r = min(size.width, size.height) / 2 - 1; disc(c, CGPath(roundedRect: CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1), cornerWidth: r, cornerHeight: r, transform: nil), false, 0.15) } }
  open class func throttleIndicatorContents(size: CGSize, controller: TCTouchController) -> TCControlContents { controller.drawn(size) { c, lit in disc(c, shape(size, true), lit, 0.5) } }
  /// An arm of a cross, with an arrow that points outward
  open class func directionPadContents(label: TCControlLabel, size: CGSize, style: DpadElementStyle, direction: DpadDirection, controller: TCTouchController) -> TCControlContents {
    controller.drawn(size) { c, lit in
      let turn: CGFloat = switch direction { case .up: 0; case .right: .pi / 2; case .down: .pi; case .left: -.pi / 2 }, side = turn == 0 || direction == .down ? size : CGSize(width: size.height, height: size.width)
      c.translateBy(x: size.width / 2, y: size.height / 2); c.rotate(by: turn); c.translateBy(x: -side.width / 2, y: -side.height / 2)
      if style == .circle { disc(c, shape(side, true), lit) } else {
        let p = CGMutablePath(); p.addLines(between: [CGPoint(x: 1, y: 1), CGPoint(x: side.width - 1, y: 1), CGPoint(x: side.width - 1, y: side.height * 0.6), CGPoint(x: side.width / 2, y: side.height - 1), CGPoint(x: 1, y: side.height * 0.6)]); p.closeSubpath(); disc(c, p, lit)
      }
      let x = side.width / 2, y = side.height * (style == .circle ? 0.45 : 0.32), r = min(side.width, side.height) * 0.16
      c.move(to: CGPoint(x: x, y: y - r)); c.addLine(to: CGPoint(x: x + r, y: y + r * 0.7)); c.addLine(to: CGPoint(x: x - r, y: y + r * 0.7)); c.closePath(); c.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1)); c.fillPath()
    }
  }
}
