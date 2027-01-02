@_exported import Metal
@_exported import UIKit
import Dispatch

// CAMetalLayer, for whoever imports Metal and UIKit (or QuartzCore). A frame is a texture that goes on screen as a picture.

public protocol CAMetalDrawable: MTLDrawable {
  var texture: any MTLTexture { get }
  var layer: CAMetalLayer { get }
}
open class CAEDRMetadata: NSObject, @unchecked Sendable {
  public static var hdr10: CAEDRMetadata { CAEDRMetadata() }
  public static var hlg: CAEDRMetadata { CAEDRMetadata() }
  public static func hdr10(minLuminance: Float, maxLuminance: Float, opticalOutputScale: Float) -> CAEDRMetadata { CAEDRMetadata() }
  public static var isAvailable: Bool { false }
}

open class CAMetalLayer: CALayer, @unchecked Sendable {
  open var device: (any MTLDevice)?
  open var preferredDevice: (any MTLDevice)? { MTLCreateSystemDefaultDevice() }
  open var pixelFormat = MTLPixelFormat.bgra8Unorm
  open var colorspace: CGColorSpace?
  open var framebufferOnly = true, presentsWithTransaction = false, allowsNextDrawableTimeout = true, displaySyncEnabled = true, wantsExtendedDynamicRangeContent = false
  open var edrMetadata: CAEDRMetadata?
  open var maximumDrawableCount = 3
  /// What the layer's drawables live in. Memory is always at hand here, so it stays empty.
  public private(set) lazy var residencySet: any MTLResidencySet = try! (device ?? preferredDevice!).makeResidencySet(descriptor: MTLResidencySetDescriptor())
  open var developerHUDProperties: [AnyHashable: Any]?
  private var chosen = CGSize.zero
  /// Empty until the app sets it or asks for the first drawable, which takes the layer's size. It doesn't follow the layer after that. Measured on iOS 18.0 and 27.2.
  open var drawableSize: CGSize { get { chosen } set { if newValue.width > 0, newValue.height > 0 { chosen = newValue } } }

  // The app draws from any thread; what follows is behind the lock.
  private let lock = NSCondition()
  private var textures: [(texture: any MTLTexture, free: Bool)] = [], waiting = 0, count = 0

  /// Nil if there's no size. An app may leave out the device and gets drawables of the default one, as open source apps rely on. Off the main thread it waits while all drawables are on their way to the screen.
  open func nextDrawable() -> (any CAMetalDrawable)? {
    if chosen == .zero { drawableSize = CGSize(width: bounds.width * contentsScale, height: bounds.height * contentsScale) }
    let size = chosen
    guard let device = device ?? preferredDevice, size.width >= 1, size.height >= 1, size.width <= 16384, size.height <= 16384 else { return nil }
    let w = Int(size.width), h = Int(size.height), usage: MTLTextureUsage = framebufferOnly ? .renderTarget : [.renderTarget, .shaderRead, .shaderWrite]
    lock.lock(); defer { lock.unlock() }
    if !Thread.isMainThread {
      let end = Date(timeIntervalSinceNow: 1)
      while waiting >= maximumDrawableCount { if !lock.wait(until: end), allowsNextDrawableTimeout { return nil } }
    }
    textures.removeAll { $0.free && ($0.texture.width != w || $0.texture.height != h || $0.texture.pixelFormat != pixelFormat || $0.texture.usage != usage) }
    count += 1
    if let i = textures.firstIndex(where: { $0.free }) { textures[i].free = false; return Drawable(textures[i].texture, self, count) }
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: pixelFormat, width: w, height: h, mipmapped: false)
    d.usage = usage
    guard let t = device.makeTexture(descriptor: d) else { return nil }
    textures.append((t, false))
    return Drawable(t, self, count)
  }
  fileprivate func free(_ t: any MTLTexture) { lock.lock(); if let i = textures.firstIndex(where: { $0.texture === t }) { textures[i].free = true }; lock.unlock() }
  fileprivate func wait(_ n: Int) { lock.lock(); waiting += n; lock.signal(); lock.unlock() }

  // Not this layer's own contents, which UIKit replaces when it draws a view.
  private lazy var screen: CALayer = { let l = CALayer(); l.actions = ["contents": NSNull(), "bounds": NSNull(), "position": NSNull()]; insertSublayer(l, at: 0); return l }()
  fileprivate func show(_ image: CGImage?) {
    CATransaction.begin(); CATransaction.setDisableActions(true)
    screen.contents = image; screen.contentsGravity = contentsGravity; screen.contentsScale = contentsScale; place()
    CATransaction.commit()
  }
  private func place() { if screen.frame != bounds { screen.frame = bounds } }
  open override func layoutSublayers() {
    super.layoutSublayers()
    if screen.contents != nil { CATransaction.begin(); CATransaction.setDisableActions(true); place(); CATransaction.commit() }
  }
  /// UIKit asks this only of views that also have a draw(_:), which it never calls.
  open override func display() { delegate?.display?(self) }
  @objc func simShowsDrawables() {}
}

final class Drawable: NSObject, CAMetalDrawable, @unchecked Sendable {
  let texture: any MTLTexture, layer: CAMetalLayer, drawableID: Int
  private(set) var presentedTime = 0.0
  private let lock = NSLock()
  private var handlers: [MTLDrawablePresentedHandler] = []
  init(_ t: any MTLTexture, _ l: CAMetalLayer, _ n: Int) { texture = t; layer = l; drawableID = n }
  deinit { layer.free(texture) }
  func addPresentedHandler(_ block: @escaping MTLDrawablePresentedHandler) { lock.withLock { handlers.append(block) } }
  func present() {
    // Copied now, as the app may draw into the texture again.
    let image = _simPixels(texture, opaque: layer.isOpaque, linear: layer.colorspace.map { $0.name.map { "\($0)".lowercased().contains("linear") } ?? false } ?? false) {
      CGImage._sim(rgba: $0, width: texture.width, height: texture.height, bytesPerRow: $1, opaque: layer.isOpaque)
    }
    layer.wait(1)
    let show = { [self] in
      layer.show(image); layer.wait(-1); presentedTime = CACurrentMediaTime()
      for h in lock.withLock({ defer { handlers = [] }; return handlers }) { h(self) }
    }
    if Thread.isMainThread { show() } else { DispatchQueue.main.async(execute: show) }
  }
  func present(at t: Double) { let wait = t - CACurrentMediaTime(); if wait > 0.001 { DispatchQueue.main.asyncAfter(deadline: .now() + wait) { self.present() } } else { present() } }
  func present(afterMinimumDuration: Double) { present() }
}

public protocol CAMetalDisplayLinkDelegate: AnyObject {
  func metalDisplayLink(_ link: CAMetalDisplayLink, needsUpdate update: CAMetalDisplayLink.Update)
}
open class CAMetalDisplayLink: NSObject {
  open class Update: NSObject {
    public let drawable: any CAMetalDrawable, targetTimestamp: CFTimeInterval, targetPresentationTimestamp: CFTimeInterval
    init(_ d: any CAMetalDrawable, _ t: CFTimeInterval) { drawable = d; targetTimestamp = t; targetPresentationTimestamp = t }
  }
  private let layer: CAMetalLayer, target = Target()
  private lazy var link = CADisplayLink(target: target, selector: #selector(Target.tick(_:)))
  open weak var delegate: (any CAMetalDisplayLinkDelegate)?
  open var preferredFrameLatency: Float = 2
  open var preferredFrameRateRange: CAFrameRateRange { get { link.preferredFrameRateRange } set { link.preferredFrameRateRange = newValue } }
  open var isPaused: Bool { get { link.isPaused } set { link.isPaused = newValue } }
  public init(metalLayer: CAMetalLayer) { layer = metalLayer; super.init(); target.owner = self }
  open func add(to loop: RunLoop, forMode mode: RunLoop.Mode) { link.add(to: loop, forMode: mode) }
  open func remove(from loop: RunLoop, forMode mode: RunLoop.Mode) { link.remove(from: loop, forMode: mode) }
  open func invalidate() { link.invalidate() }
  fileprivate func tick(_ l: CADisplayLink) { if let delegate, let d = layer.nextDrawable() { delegate.metalDisplayLink(self, needsUpdate: Update(d, l.targetTimestamp)) } }
  final class Target: NSObject {
    weak var owner: CAMetalDisplayLink?
    @objc func tick(_ l: CADisplayLink) { if let owner { owner.tick(l) } else { l.invalidate() } }
  }
}
