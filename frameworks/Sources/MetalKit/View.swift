@_exported import _Metal_UIKit
@_exported import ModelIO

/// The methods are tied to the main actor and the protocol isn't, so classes of both kinds can be delegates, also in Swift 6.
public protocol MTKViewDelegate: NSObjectProtocol {
  @preconcurrency @MainActor func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize)
  @preconcurrency @MainActor func draw(in view: MTKView)
}

/// Draws once a frame through its delegate, or through draw(_:) in a subclass.
@preconcurrency @MainActor open class MTKView: UIView {
  open override class var layerClass: AnyClass { CAMetalLayer.self }
  private var metal: CAMetalLayer { layer as! CAMetalLayer }
  public init(frame: CGRect, device: (any MTLDevice)?) { super.init(frame: frame); prepare(); self.device = device; metal.device = device }  // Observers don't run in an init.
  /// Not a designated one, as on Apple: subclasses that override the one above also get this.
  public override convenience init(frame: CGRect) { self.init(frame: frame, device: nil) }
  public required init(coder: NSCoder) { super.init(coder: coder)!; prepare() }
  /// What storyboards set. They give formats as numbers.
  @objc func setColorPixelFormat(_ raw: UInt) { if let f = MTLPixelFormat(rawValue: raw) { colorPixelFormat = f } }
  @objc func setDepthStencilPixelFormat(_ raw: UInt) { if let f = MTLPixelFormat(rawValue: raw) { depthStencilPixelFormat = f } }
  @objc func setSampleCount(_ count: Int) { sampleCount = count }
  @objc func setPreferredFramesPerSecond(_ rate: Int) { preferredFramesPerSecond = rate }
  @objc func setPaused(_ on: Bool) { isPaused = on }
  @objc func setEnableSetNeedsDisplay(_ on: Bool) { enableSetNeedsDisplay = on }
  @objc func setFramebufferOnly(_ on: Bool) { framebufferOnly = on }
  private func prepare() {
    isOpaque = true; metal.isOpaque = true; metal.contentsScale = UIScreen.main.scale
    fit()
  }
  /// The size is right in init and after a new frame, before any layout, as measured. Apps make their own pictures of this size early.
  private func fit() { if autoResizeDrawable { metal.drawableSize = CGSize(width: bounds.width * layer.contentsScale, height: bounds.height * layer.contentsScale) } }
  open override var frame: CGRect { didSet { if frame.size != oldValue.size { fit(); releaseDrawables() } } }
  open override var bounds: CGRect { didSet { if bounds.size != oldValue.size { fit(); releaseDrawables() } } }

  open weak var delegate: (any MTKViewDelegate)? { didSet { told = nil; if window != nil { setNeedsLayout() } } }
  open var device: (any MTLDevice)? { didSet { metal.device = device; releaseDrawables(); if device != nil { expose() } } }
  open var preferredDevice: (any MTLDevice)? { MTLCreateSystemDefaultDevice() }
  open var colorPixelFormat = MTLPixelFormat.bgra8Unorm { didSet { metal.pixelFormat = colorPixelFormat; releaseDrawables() } }
  open var colorspace: CGColorSpace? { get { metal.colorspace } set { metal.colorspace = newValue } }
  open var framebufferOnly: Bool { get { metal.framebufferOnly } set { metal.framebufferOnly = newValue; current = nil } }
  open var presentsWithTransaction: Bool { get { metal.presentsWithTransaction } set { metal.presentsWithTransaction = newValue } }
  open var depthStencilPixelFormat = MTLPixelFormat.invalid { didSet { depth = nil } }
  open var depthStencilAttachmentTextureUsage = MTLTextureUsage.renderTarget { didSet { depth = nil } }
  open var depthStencilStorageMode = MTLStorageMode.private { didSet { depth = nil } }
  open var multisampleColorAttachmentTextureUsage = MTLTextureUsage.renderTarget { didSet { samples = nil } }
  open var sampleCount = 1 { didSet { samples = nil; depth = nil } }
  open var clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1), clearDepth = 1.0, clearStencil: UInt32 = 0

  // MARK: Size

  open var autoResizeDrawable = true { didSet { setNeedsLayout() } }
  open var preferredDrawableSize: CGSize { let k = window?.screen.scale ?? UIScreen.main.scale; return CGSize(width: bounds.width * k, height: bounds.height * k) }
  open var drawableSize: CGSize { get { metal.drawableSize } set { metal.drawableSize = newValue; tell() } }
  private var told: CGSize?
  private func tell() {
    let size = metal.drawableSize
    guard size != told, size.width >= 1, size.height >= 1 else { return }
    told = size; releaseDrawables()
    delegate?.mtkView(self, drawableSizeWillChange: size)
    expose()
  }
  open override func layoutSubviews() {
    super.layoutSubviews()
    fit()
    tell()
  }

  // MARK: Frames

  open var preferredFramesPerSecond = 60 { didSet { link?.preferredFramesPerSecond = preferredFramesPerSecond } }
  open var isPaused = false { didSet { run() } }
  open var enableSetNeedsDisplay = false { didSet { run() } }
  private var link: CADisplayLink?, asked = false
  // The link holds its target, so it runs only while the view is in a window.
  private func run() {
    guard window != nil, !isPaused, !enableSetNeedsDisplay else { link?.invalidate(); link = nil; return }
    guard link == nil else { return }
    let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
    link.preferredFramesPerSecond = preferredFramesPerSecond; link.add(to: .main, forMode: .common); self.link = link
  }
  @objc private func tick(_ l: CADisplayLink) { draw() }
  open override func didMoveToWindow() { super.didMoveToWindow(); run(); setNeedsLayout(); expose() }
  /// A view that draws only when asked is asked by the system too: when it appears, and with a new size.
  private func expose() { if enableSetNeedsDisplay, window != nil { setNeedsDisplay() } }
  open override func setNeedsDisplay() { super.setNeedsDisplay(); ask() }
  open override func setNeedsDisplay(_ rect: CGRect) { super.setNeedsDisplay(rect); ask() }
  private func ask() {
    guard enableSetNeedsDisplay, !asked else { return }
    asked = true
    DispatchQueue.main.async { [weak self] in guard let self else { return }; asked = false; if window != nil { draw() } }
  }
  open func draw() {
    if window != nil, told == nil { layoutIfNeeded() }
    if let delegate { delegate.draw(in: self) } else { draw(bounds) }
    current = nil
  }
  open override func draw(_ rect: CGRect) {}

  // MARK: What a frame draws into

  private var current: (any CAMetalDrawable)?, depth: (any MTLTexture)?, samples: (any MTLTexture)?
  open var currentDrawable: (any CAMetalDrawable)? { if current == nil { current = metal.nextDrawable() }; return current }
  open func releaseDrawables() { current = nil; depth = nil; samples = nil }
  private func attachment(_ format: MTLPixelFormat, _ usage: MTLTextureUsage, _ mode: MTLStorageMode) -> (any MTLTexture)? {
    let size = drawableSize
    guard format != .invalid, let device, size.width >= 1, size.height >= 1 else { return nil }
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: Int(size.width), height: Int(size.height), mipmapped: false)
    d.usage = usage; d.storageMode = mode
    if sampleCount > 1 { d.textureType = .type2DMultisample; d.sampleCount = sampleCount }
    return device.makeTexture(descriptor: d)
  }
  open var depthStencilTexture: (any MTLTexture)? { if depth == nil { depth = attachment(depthStencilPixelFormat, depthStencilAttachmentTextureUsage, depthStencilStorageMode) }; return depth }
  open var multisampleColorTexture: (any MTLTexture)? { if samples == nil, sampleCount > 1 { samples = attachment(colorPixelFormat, multisampleColorAttachmentTextureUsage, .private) }; return samples }
  open var currentRenderPassDescriptor: MTLRenderPassDescriptor? {
    guard let texture = currentDrawable?.texture else { return nil }
    let d = MTLRenderPassDescriptor(), c = d.colorAttachments[0]!
    c.loadAction = .clear; c.clearColor = clearColor
    if let many = multisampleColorTexture { c.texture = many; c.resolveTexture = texture; c.storeAction = .multisampleResolve } else { c.texture = texture; c.storeAction = .store }
    if let t = depthStencilTexture {
      if t.pixelFormat != .stencil8 { d.depthAttachment.texture = t; d.depthAttachment.loadAction = .clear; d.depthAttachment.storeAction = .dontCare; d.depthAttachment.clearDepth = clearDepth }
      if [.stencil8, .depth32Float_stencil8].contains(t.pixelFormat) { d.stencilAttachment.texture = t; d.stencilAttachment.loadAction = .clear; d.stencilAttachment.storeAction = .dontCare; d.stencilAttachment.clearStencil = clearStencil }
    }
    return d
  }
  /// The same for Metal 4
  open var currentMTL4RenderPassDescriptor: MTL4RenderPassDescriptor? {
    guard let from = currentRenderPassDescriptor else { return nil }
    let d = MTL4RenderPassDescriptor()
    d.colorAttachments[0] = from.colorAttachments[0]; d.depthAttachment = from.depthAttachment; d.stencilAttachment = from.stencilAttachment
    return d
  }
  open var residencySet: any MTLResidencySet { metal.residencySet }
}
