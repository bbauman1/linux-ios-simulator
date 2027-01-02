import CoreGraphics
import UIKit

@preconcurrency @MainActor open class SKSpriteNode: SKNode {
  open var texture: SKTexture?
  open var color = UIColor.white, colorBlendFactor: CGFloat = 0, blendMode = SKBlendMode.alpha
  open var anchorPoint = CGPoint(x: 0.5, y: 0.5), centerRect = CGRect(x: 0, y: 0, width: 1, height: 1)
  open var normalTexture: SKTexture?, shader: SKShader?, lightingBitMask: UInt32 = 0, shadowCastBitMask: UInt32 = 0, shadowedBitMask: UInt32 = 0
  /// Changes only what is seen, not the place or the physics body. The triangles of the grid are drawn as they are, whatever `subdivisionLevels` says.
  open var warpGeometry: SKWarpGeometry?, subdivisionLevels = 0
  private var isWarping = false
  /// Before scaling. SpriteKit's `size` includes the scale.
  private var base = CGSize.zero
  open var size: CGSize {
    get { CGSize(width: base.width * abs(xScale), height: base.height * abs(yScale)) }
    set { base = CGSize(width: xScale == 0 ? newValue.width : newValue.width / abs(xScale), height: yScale == 0 ? newValue.height : newValue.height / abs(yScale)) }
  }

  public init(texture: SKTexture?, color: UIColor, size: CGSize) { super.init(); self.texture = texture; self.color = color; base = size }
  public convenience init(texture: SKTexture?) { self.init(texture: texture, color: .white, size: texture?.size() ?? .zero) }
  public convenience init(texture: SKTexture?, size: CGSize) { self.init(texture: texture, color: .white, size: size) }
  public convenience init(imageNamed name: String) { self.init(texture: SKTexture(imageNamed: name)) }
  public convenience init(texture: SKTexture?, normalMap: SKTexture?) { self.init(texture: texture); normalTexture = normalMap }
  public convenience init(imageNamed name: String, normalMapped: Bool) { self.init(imageNamed: name); if normalMapped { normalTexture = texture?.generatingNormalMap() } }
  public convenience init(color: UIColor, size: CGSize) { self.init(texture: nil, color: color, size: size) }
  @preconcurrency @MainActor public convenience override init() { self.init(texture: nil, color: .white, size: .zero) }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  open func scale(to size: CGSize) { if base.width > 0, base.height > 0 { xScale = size.width / base.width; yScale = size.height / base.height } }

  override func read(_ file: SceneArchive.Object) {
    texture = file.object("_texture").flatMap(SceneArchive.texture)
    anchorPoint = file.point("_anchorPoint") ?? anchorPoint
    color = uiColor(file.color("_baseColor") ?? RGBA(1, 1, 1, 1)); colorBlendFactor = file.number("_colorMix") ?? 0
    blendMode = file.number("_blendMode").flatMap { SKBlendMode(rawValue: Int($0)) } ?? .alpha
    base = file.size("_size") ?? file.rect("_bounds")?.size ?? texture?.size() ?? .zero
    super.read(file)
  }
  override func blank() -> SKNode { SKSpriteNode(texture: texture, color: color, size: base) }
  override func take(_ other: SKNode) {
    super.take(other)
    guard let other = other as? SKSpriteNode else { return }
    (texture, color) = (other.texture, other.color)
    (colorBlendFactor, blendMode, anchorPoint, centerRect, base) = (other.colorBlendFactor, other.blendMode, other.anchorPoint, other.centerRect, other.base)
    (warpGeometry, subdivisionLevels, shader, normalTexture) = (other.warpGeometry, other.subdivisionLevels, other.shader, other.normalTexture)
    (lightingBitMask, shadowCastBitMask, shadowedBitMask) = (other.lightingBitMask, other.shadowCastBitMask, other.shadowedBitMask)
  }

  override var contentBounds: CGRect { CGRect(x: -anchorPoint.x * base.width, y: -anchorPoint.y * base.height, width: base.width, height: base.height) }
  override func draw(_ context: CGContext, alpha: CGFloat) {
    let bounds = contentBounds
    guard bounds.width > 0, bounds.height > 0 else { return }
    if !isWarping, let grid = warpGeometry as? SKWarpGeometryGrid, !grid.changesNothing {
      isWarping = true; defer { isWarping = false }; return grid.draw(bounds, in: context) { draw($0, alpha: alpha) }
    }
    context.setBlendMode(_SKOverlay.painting && texture == nil && blendMode == .add ? .normal : blendMode.cg)
    if let shader {
      let c = rgba(color), f = texture == nil ? 1 : Float(min(max(colorBlendFactor, 0), 1)), all = SIMD4<Float>(repeating: 1 - f) + SIMD4<Float>(c) * f
      if ShaderPainter.draw(shader, self, texture: texture, mix: SIMD4(all.x * all.w, all.y * all.w, all.z * all.w, all.w) * Float(alpha), in: bounds, context) { return }
    }
    let lamps = Lighting.lamps(lightingBitMask)
    if !lamps.isEmpty {
      let c = rgba(color), f = texture == nil ? 1 : Float(min(max(colorBlendFactor, 0), 1)), all = SIMD4<Float>(repeating: 1 - f) + SIMD4<Float>(c) * f
      if Lighting.draw(self, lamps, texture: texture, normals: normalTexture, mix: SIMD4(all.x * all.w, all.y * all.w, all.z * all.w, all.w) * Float(alpha), in: bounds, context) { return }
    }
    guard let texture else {
      context.setAlpha(alpha); context.setFillColor(color.cgColor); context.fill(bounds)
      return
    }
    let c = rgba(color), f = Float(min(max(colorBlendFactor, 0), 1))
    guard let image = texture.tinted(SIMD3(1, 1, 1) * (1 - f) + SIMD3(c.x, c.y, c.z) * f) else { return missing(context, bounds) }
    context.setAlpha(alpha * CGFloat(1 - f + c.w * f))
    context.interpolationQuality = texture.filteringMode == .nearest ? .none : .default
    // One that leaves the texture has no corners to keep. Apple doesn't document that case, so stretching it all is a guess, but games do it.
    let unit = CGRect(x: 0, y: 0, width: 1, height: 1)
    guard centerRect != unit, unit.contains(centerRect) else { return context.draw(image, in: bounds) }
    // Corners keep their size, and only what lies between them stretches.
    let w = CGFloat(image.width), h = CGFloat(image.height), points = texture.size(), r = centerRect
    let sourceX = [0, r.minX, r.maxX, 1], sourceY = [0, r.minY, r.maxY, 1]
    func places(_ from: CGFloat, _ length: CGFloat, _ low: CGFloat, _ high: CGFloat) -> [CGFloat] {
      let k = min(1, length / max(low + high, 0.001)); return [from, from + low * k, from + length - high * k, from + length]
    }
    let x = places(bounds.minX, bounds.width, r.minX * points.width, (1 - r.maxX) * points.width), y = places(bounds.minY, bounds.height, r.minY * points.height, (1 - r.maxY) * points.height)
    for i in 0..<3 { for j in 0..<3 where sourceX[i + 1] > sourceX[i] && sourceY[j + 1] > sourceY[j] && x[i + 1] > x[i] && y[j + 1] > y[j] {
      let from = CGRect(x: sourceX[i] * w, y: (1 - sourceY[j + 1]) * h, width: (sourceX[i + 1] - sourceX[i]) * w, height: (sourceY[j + 1] - sourceY[j]) * h)
      if let piece = image.cropping(to: from) { context.draw(piece, in: CGRect(x: x[i], y: y[j], width: x[i + 1] - x[i], height: y[j + 1] - y[j])) }
    } }
  }
  /// SpriteKit marks a missing image with a red cross.
  private func missing(_ context: CGContext, _ r: CGRect) {
    context.setFillColor(CGColor(gray: 1, alpha: 1)); context.fill(r)
    context.setStrokeColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1)); context.setLineWidth(max(r.width / 16, 1))
    context.strokeLineSegments(between: [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.maxX, y: r.minY)])
  }
}

@preconcurrency @MainActor open class SKShapeNode: SKNode {
  open var path: CGPath?
  open var fillColor = UIColor.clear, strokeColor = UIColor.white, lineWidth: CGFloat = 1, glowWidth: CGFloat = 0
  open var lineCap = CGLineCap.butt, lineJoin = CGLineJoin.miter, miterLimit: CGFloat = 10, isAntialiased = true, blendMode = SKBlendMode.alpha
  open var fillTexture: SKTexture?, strokeTexture: SKTexture?, fillShader: SKShader?, strokeShader: SKShader?
  open var lineLength: CGFloat { path.map { Track($0).length } ?? 0 }

  @preconcurrency @MainActor public override init() { super.init() }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  public convenience init(path: CGPath) { self.init(); self.path = path }
  public convenience init(path: CGPath, centered: Bool) {
    let box = path.boundingBoxOfPath
    var t = CGAffineTransform(translationX: -box.midX, y: -box.midY)
    self.init(path: centered ? path.copy(using: &t) ?? path : path)
  }
  public convenience init(rect: CGRect) { self.init(path: CGPath(rect: rect, transform: nil)) }
  public convenience init(rect: CGRect, cornerRadius: CGFloat) {
    let r = min(cornerRadius, rect.width / 2, rect.height / 2)
    self.init(path: CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil))
  }
  public convenience init(rectOf size: CGSize) { self.init(rect: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height)) }
  public convenience init(rectOf size: CGSize, cornerRadius: CGFloat) { self.init(rect: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height), cornerRadius: cornerRadius) }
  public convenience init(circleOfRadius r: CGFloat) { self.init(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)) }
  public convenience init(ellipseIn rect: CGRect) { self.init(path: CGPath(ellipseIn: rect, transform: nil)) }
  public convenience init(ellipseOf size: CGSize) { self.init(ellipseIn: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height)) }
  public convenience init(points: UnsafeMutablePointer<CGPoint>, count: Int) {
    let path = CGMutablePath(); if count > 0 { path.addLines(between: (0..<count).map { points[$0] }) }
    self.init(path: path)
  }
  /// A smooth line through the points.
  public convenience init(splinePoints points: UnsafeMutablePointer<CGPoint>, count: Int) {
    let p = (0..<count).map { points[$0] }, path = CGMutablePath()
    if let first = p.first { path.move(to: first) }
    for i in 0..<max(count - 1, 0) {
      let a = p[max(i - 1, 0)], b = p[i], c = p[i + 1], d = p[min(i + 2, count - 1)]
      path.addCurve(to: c, control1: CGPoint(x: b.x + (c.x - a.x) / 6, y: b.y + (c.y - a.y) / 6), control2: CGPoint(x: c.x - (d.x - b.x) / 6, y: c.y - (d.y - b.y) / 6))
    }
    self.init(path: path)
  }
  override func blank() -> SKNode { SKShapeNode() }
  override func take(_ other: SKNode) {
    super.take(other)
    guard let other = other as? SKShapeNode else { return }
    (path, fillColor, strokeColor, lineWidth, glowWidth) = (other.path, other.fillColor, other.strokeColor, other.lineWidth, other.glowWidth)
    (lineCap, lineJoin, blendMode, fillTexture) = (other.lineCap, other.lineJoin, other.blendMode, other.fillTexture)
    (strokeTexture, fillShader, strokeShader, miterLimit) = (other.strokeTexture, other.fillShader, other.strokeShader, other.miterLimit)
  }

  override var contentBounds: CGRect {
    guard let path, !path.isEmpty else { return .null }
    return path.boundingBoxOfPath.insetBy(dx: -lineWidth / 2, dy: -lineWidth / 2)
  }
  override func draw(_ context: CGContext, alpha: CGFloat) {
    guard let path else { return }
    context.setBlendMode(blendMode.cg); context.setAlpha(alpha)
    func premultiplied(_ color: UIColor) -> SIMD4<Float> { let c = rgba(color); return SIMD4(c.x * c.w, c.y * c.w, c.z * c.w, c.w) * Float(alpha) }
    func shaded(_ shader: SKShader, _ texture: SKTexture?, _ color: UIColor, _ box: CGRect, _ track: ShaderPainter.Path? = nil) -> Bool {
      context.saveGState(); defer { context.restoreGState() }
      context.addPath(path); if track != nil { context.replacePathWithStrokedPath() }; context.clip()
      return ShaderPainter.draw(shader, self, texture: texture, mix: premultiplied(color), in: box, context, path: track, width: track == nil ? 0 : lineWidth)
    }
    if let fillShader, shaded(fillShader, fillTexture, fillColor, path.boundingBoxOfPath) {
    } else if let image = fillTexture?.tinted(SIMD3(rgba(fillColor).x, rgba(fillColor).y, rgba(fillColor).z)) {
      context.saveGState(); context.addPath(path); context.clip(); context.draw(image, in: path.boundingBoxOfPath); context.restoreGState()
    } else if fillColor.cgColor.alpha > 0 { context.addPath(path); context.setFillColor(fillColor.cgColor); context.fillPath() }
    guard strokeColor.cgColor.alpha > 0 || strokeShader != nil, lineWidth > 0 || glowWidth > 0 else { return }
    context.setLineCap(lineCap); context.setLineJoin(lineJoin); context.setMiterLimit(miterLimit); context.setLineWidth(max(lineWidth, 1))
    if let strokeShader, shaded(strokeShader, strokeTexture, strokeColor, contentBounds, .init(path)) { return }
    if glowWidth > 0 {
      context.saveGState(); context.setShadow(offset: .zero, blur: glowWidth * 2, color: strokeColor.cgColor)
      context.setLineWidth(max(lineWidth, 1)); context.setStrokeColor(strokeColor.cgColor); context.addPath(path); context.strokePath(); context.restoreGState()
    }
    if lineWidth > 0 { context.setLineWidth(lineWidth); context.setStrokeColor(strokeColor.cgColor); context.addPath(path); context.strokePath() }
  }
}

@preconcurrency @MainActor open class SKLabelNode: SKNode {
  open var text: String? { didSet { picture = nil } }
  open var attributedText: NSAttributedString? { didSet { picture = nil } }
  open var fontName: String? = "HelveticaNeue-UltraLight" { didSet { picture = nil } }
  open var fontSize: CGFloat = 32 { didSet { picture = nil } }
  open var fontColor: UIColor? = .white { didSet { picture = nil } }
  open var numberOfLines = 1 { didSet { picture = nil } }
  open var preferredMaxLayoutWidth: CGFloat = 0 { didSet { picture = nil } }
  open var lineBreakMode = NSLineBreakMode.byTruncatingTail { didSet { picture = nil } }
  open var horizontalAlignmentMode = SKLabelHorizontalAlignmentMode.center { didSet { picture = nil } }
  open var verticalAlignmentMode = SKLabelVerticalAlignmentMode.baseline
  open var color: UIColor?, colorBlendFactor: CGFloat = 0, blendMode = SKBlendMode.alpha
  private var picture: (image: CGImage?, size: CGSize, baseline: CGFloat)?

  @preconcurrency @MainActor public override init() { super.init() }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  public convenience init(text: String?) { self.init(); self.text = text }
  public init(fontNamed name: String?) { super.init(); fontName = name }
  public convenience init(attributedText: NSAttributedString?) { self.init(); self.attributedText = attributedText }
  override func read(_ file: SceneArchive.Object) {
    super.read(file)
    text = file.string("_text"); fontName = file.string("_fontName") ?? fontName; fontSize = file.number("_fontSize") ?? fontSize
    fontColor = file.color("_fontColor").map(uiColor) ?? file.object("_fontColor").flatMap(SceneArchive.color) ?? fontColor
    horizontalAlignmentMode = file.number("_horizontalAlignmentMode").flatMap { SKLabelHorizontalAlignmentMode(rawValue: Int($0)) } ?? .center
    verticalAlignmentMode = file.number("_verticalAlignmentMode").flatMap { SKLabelVerticalAlignmentMode(rawValue: Int($0)) } ?? .baseline
    numberOfLines = file.number("_numberOfLines").map { Int($0) } ?? 1; preferredMaxLayoutWidth = file.number("_preferredMaxLayoutWidth") ?? 0
  }
  override func blank() -> SKNode { SKLabelNode() }
  override func take(_ other: SKNode) {
    super.take(other)
    guard let other = other as? SKLabelNode else { return }
    (text, attributedText, fontName, fontSize, fontColor) = (other.text, other.attributedText, other.fontName, other.fontSize, other.fontColor)
    (numberOfLines, preferredMaxLayoutWidth, lineBreakMode) = (other.numberOfLines, other.preferredMaxLayoutWidth, other.lineBreakMode)
    (horizontalAlignmentMode, verticalAlignmentMode, color, colorBlendFactor, blendMode) = (other.horizontalAlignmentMode, other.verticalAlignmentMode, other.color, other.colorBlendFactor, other.blendMode)
  }

  private var font: UIFont { fontName.flatMap { UIFont(name: $0, size: fontSize) } ?? UIFont.systemFont(ofSize: fontSize) }
  private func rendered() -> (image: CGImage?, size: CGSize, baseline: CGFloat) {
    if let picture { return picture }
    var words = attributedText ?? NSAttributedString(string: "")
    let font = font
    if attributedText == nil {
      let style = NSMutableParagraphStyle()
      style.alignment = switch horizontalAlignmentMode { case .center: .center; case .left: .left; case .right: .right }
      style.lineBreakMode = numberOfLines == 1 ? .byClipping : .byWordWrapping
      var line = text ?? ""
      if numberOfLines == 1 { line = line.replacingOccurrences(of: "\n", with: " ") }
      words = NSAttributedString(string: line, attributes: [.font: font, .foregroundColor: fontColor ?? .white, .paragraphStyle: style])
    }
    let width = preferredMaxLayoutWidth > 0 && numberOfLines != 1 ? preferredMaxLayoutWidth : 100_000
    var size = words.boundingRect(with: CGSize(width: width, height: 100_000), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil).size
    if attributedText == nil, numberOfLines > 0 { size.height = min(size.height, font.lineHeight * CGFloat(numberOfLines)) }
    size = CGSize(width: ceil(size.width), height: ceil(size.height))
    guard size.width > 0, size.height > 0, words.length > 0 else { picture = (nil, .zero, 0); return picture! }
    let image = UIGraphicsImageRenderer(size: size).image { _ in words.draw(with: CGRect(origin: .zero, size: size), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil) }
    picture = (image.cgImage, size, max(size.height - font.ascender, 0))
    return picture!
  }
  override var contentBounds: CGRect {
    let (image, size, baseline) = rendered()
    guard image != nil else { return .null }
    let x: CGFloat = switch horizontalAlignmentMode { case .center: -size.width / 2; case .left: 0; case .right: -size.width }
    let y: CGFloat = switch verticalAlignmentMode { case .baseline: -baseline; case .center: -size.height / 2; case .top: -size.height; case .bottom: 0 }
    return CGRect(x: x, y: y, width: size.width, height: size.height)
  }
  override func draw(_ context: CGContext, alpha: CGFloat) {
    guard let image = rendered().image else { return }
    context.setBlendMode(blendMode.cg); context.setAlpha(alpha)
    if let color, colorBlendFactor > 0 {
      let c = rgba(color), f = Float(min(colorBlendFactor, 1))
      return SKTexture(cgImage: image).tinted(SIMD3(1, 1, 1) * (1 - f) + SIMD3(c.x, c.y, c.z) * f).map { context.draw($0, in: contentBounds) } ?? ()
    }
    context.draw(image, in: contentBounds)
  }
}
