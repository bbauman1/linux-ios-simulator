@_exported import CoreGraphics
import CoreImage
@_exported import Foundation
@_exported import UIKit

// There is no OpenGL ES here. The view and its controller keep time and call their delegates, but nothing that OpenGL draws shows.
// What Core Image draws in such a view does.
public enum EAGLRenderingAPI: UInt, Sendable { case openGLES1 = 1, openGLES2, openGLES3 }
open class EAGLSharegroup: NSObject, @unchecked Sendable {}
open class EAGLContext: NSObject, @unchecked Sendable {
  nonisolated(unsafe) private static var chosen: EAGLContext?
  public let api: EAGLRenderingAPI, sharegroup: EAGLSharegroup
  open var isMultiThreaded = false
  public init?(api: EAGLRenderingAPI) { self.api = api; sharegroup = EAGLSharegroup() }
  public init?(api: EAGLRenderingAPI, sharegroup: EAGLSharegroup) { self.api = api; self.sharegroup = sharegroup }
  @discardableResult open class func setCurrent(_ context: EAGLContext?) -> Bool { chosen = context; return true }
  open class func current() -> EAGLContext? { chosen }
}
public typealias GLbitfield = UInt32
public typealias GLenum = UInt32
public typealias GLclampf = Float
public typealias GLfloat = Float
public typealias GLint = Int32
public typealias GLuint = UInt32
public typealias GLsizei = Int32
public let GL_DEPTH_BUFFER_BIT: Int32 = 0x100, GL_STENCIL_BUFFER_BIT: Int32 = 0x400, GL_COLOR_BUFFER_BIT: Int32 = 0x4000
public func glClearColor(_ red: GLclampf, _ green: GLclampf, _ blue: GLclampf, _ alpha: GLclampf) {}
/// A view's pixels are clear already when it draws.
public func glClear(_ mask: GLbitfield) {}
extension CIContext {
  /// Draws in the GLKView that is drawing. Its coordinates are pixels from the lower left corner.
  public convenience init(eaglContext: EAGLContext, options: [CIContextOption: Any]? = nil) {
    self.init(options: options)
    place = { image, rect in
      guard let c = UIGraphicsGetCurrentContext() else { return }
      let scale = abs(c.ctm.a), height = CGFloat(c.height) / scale
      c.saveGState(); defer { c.restoreGState() }
      c.translateBy(x: 0, y: height); c.scaleBy(x: 1 / scale, y: -1 / scale)
      c.draw(image, in: rect)
    }
  }
}

@preconcurrency @MainActor public protocol GLKViewDelegate: AnyObject { func glkView(_ view: GLKView, drawIn rect: CGRect) }
public enum GLKViewDrawableColorFormat: Int32, Sendable { case RGBA8888, RGB565, SRGBA8888 }
public enum GLKViewDrawableDepthFormat: Int32, Sendable { case formatNone, format16, format24 }
public enum GLKViewDrawableStencilFormat: Int32, Sendable { case formatNone, format8 }
public enum GLKViewDrawableMultisample: Int32, Sendable { case multisampleNone, multisample4X }
@preconcurrency @MainActor open class GLKView: UIView {
  open var context: EAGLContext?
  public override init(frame: CGRect) { super.init(frame: frame) }
  public init(frame: CGRect, context: EAGLContext) { self.context = context; super.init(frame: frame) }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  open override func draw(_ rect: CGRect) { delegate?.glkView(self, drawIn: rect) }
  open var drawableColorFormat = GLKViewDrawableColorFormat.RGBA8888, drawableDepthFormat = GLKViewDrawableDepthFormat.formatNone
  open var drawableStencilFormat = GLKViewDrawableStencilFormat.formatNone, drawableMultisample = GLKViewDrawableMultisample.multisampleNone
  open weak var delegate: (any GLKViewDelegate)?
  open var enableSetNeedsDisplay = true
  open var drawableWidth: Int { Int(bounds.width * contentScaleFactor) }
  open var drawableHeight: Int { Int(bounds.height * contentScaleFactor) }
  open var snapshot: UIImage { UIGraphicsImageRenderer(bounds: bounds).image { layer.render(in: $0.cgContext) } }
  open func bindDrawable() {}
  open func deleteDrawable() {}
  open func display() { if let delegate { delegate.glkView(self, drawIn: bounds) } else { draw(bounds) } }
}
@preconcurrency @MainActor public protocol GLKViewControllerDelegate: AnyObject { func glkViewControllerUpdate(_ controller: GLKViewController); func glkViewController(_ controller: GLKViewController, willPause pause: Bool) }
extension GLKViewControllerDelegate { public func glkViewController(_ controller: GLKViewController, willPause pause: Bool) {} }
@preconcurrency @MainActor open class GLKViewController: UIViewController, GLKViewDelegate {
  open weak var delegate: (any GLKViewControllerDelegate)?
  open var preferredFramesPerSecond = 30 { didSet { link?.preferredFramesPerSecond = preferredFramesPerSecond } }
  open var framesPerSecond: Int { preferredFramesPerSecond }
  open var pauseOnWillResignActive = true, resumeOnDidBecomeActive = true
  open private(set) var framesDisplayed = 0
  private var link: CADisplayLink?, began = CACurrentMediaTime(), resumed = CACurrentMediaTime(), updated: Double?, drawn: Double?
  open var timeSinceFirstResume: TimeInterval { CACurrentMediaTime() - began }
  open var timeSinceLastResume: TimeInterval { CACurrentMediaTime() - resumed }
  open private(set) var timeSinceLastUpdate: TimeInterval = 0
  open var timeSinceLastDraw: TimeInterval { drawn.map { CACurrentMediaTime() - $0 } ?? 0 }
  open var isPaused = false { didSet { guard isPaused != oldValue else { return }; delegate?.glkViewController(self, willPause: isPaused); link?.isPaused = isPaused; if !isPaused { resumed = CACurrentMediaTime(); updated = nil } } }
  open override func loadView() { let new = GLKView(frame: UIScreen.main.bounds); new.delegate = self; view = new }
  open func glkView(_ view: GLKView, drawIn rect: CGRect) {}
  /// Called before each frame, unless the delegate is
  open func update() {}
  open override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); guard link == nil else { return }; let new = CADisplayLink(target: self, selector: #selector(beat(_:))); new.preferredFramesPerSecond = preferredFramesPerSecond; new.isPaused = isPaused; new.add(to: .main, forMode: .common); link = new; began = CACurrentMediaTime(); resumed = began }
  open override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); link?.invalidate(); link = nil }
  @objc private func beat(_ link: CADisplayLink) { let now = CACurrentMediaTime(); timeSinceLastUpdate = updated.map { now - $0 } ?? 0; updated = now; if let delegate { delegate.glkViewControllerUpdate(self) } else { update() }; (view as? GLKView)?.display(); framesDisplayed += 1; drawn = now }
}

// MARK: Effects and textures

public protocol GLKNamedEffect: AnyObject { func prepareToDraw() }
public enum GLKLightingType: Int32, Sendable { case perVertex, perPixel, perPixelSpotlight }
public enum GLKTextureEnvMode: Int32, Sendable { case replace, modulate, decal }
public enum GLKTextureTarget: UInt32, Sendable { case target2D = 0x0DE1, targetCubeMap = 0x8513 }
public enum GLKFogMode: Int32, Sendable { case exp, exp2, linear }
public enum GLKVertexAttrib: Int, Sendable { case position, normal, color, texCoord0, texCoord1 }
open class GLKEffectProperty: NSObject {}
open class GLKEffectPropertyTransform: GLKEffectProperty { open var modelviewMatrix = GLKMatrix4Identity, projectionMatrix = GLKMatrix4Identity; open var normalMatrix: GLKMatrix3 { GLKMatrix3InvertAndTranspose(GLKMatrix4GetMatrix3(modelviewMatrix), nil) } }
open class GLKEffectPropertyMaterial: GLKEffectProperty { open var ambientColor = GLKVector4Make(0.2, 0.2, 0.2, 1), diffuseColor = GLKVector4Make(0.8, 0.8, 0.8, 1), specularColor = GLKVector4Make(0, 0, 0, 1), emissiveColor = GLKVector4Make(0, 0, 0, 1), shininess: Float = 0 }
open class GLKEffectPropertyLight: GLKEffectProperty { open var enabled: UInt8 = 0, position = GLKVector4Make(0, 0, 1, 0), ambientColor = GLKVector4Make(0, 0, 0, 1), diffuseColor = GLKVector4Make(1, 1, 1, 1), specularColor = GLKVector4Make(1, 1, 1, 1), spotDirection = GLKVector3Make(0, 0, -1), spotExponent: Float = 0, spotCutoff: Float = 180, constantAttenuation: Float = 1, linearAttenuation: Float = 0, quadraticAttenuation: Float = 0; public let transform = GLKEffectPropertyTransform() }
open class GLKEffectPropertyTexture: GLKEffectProperty { open var enabled: UInt8 = 1, name: UInt32 = 0, target = GLKTextureTarget.target2D, envMode = GLKTextureEnvMode.modulate }
open class GLKEffectPropertyFog: GLKEffectProperty { open var enabled: UInt8 = 0, mode = Int32(0x0800), color = GLKVector4Make(0, 0, 0, 0), density: Float = 1, start: Float = 0, end: Float = 1 }
open class GLKBaseEffect: NSObject, GLKNamedEffect {
  open var label: String?, colorMaterialEnabled: UInt8 = 0, lightModelTwoSided: UInt8 = 0, useConstantColor: UInt8 = 1, lightingType = GLKLightingType.perVertex, lightModelAmbientColor = GLKVector4Make(0.2, 0.2, 0.2, 1), constantColor = GLKVector4Make(1, 1, 1, 1), textureOrder: [GLKEffectPropertyTexture]?
  public let transform = GLKEffectPropertyTransform(), material = GLKEffectPropertyMaterial(), light0 = GLKEffectPropertyLight(), light1 = GLKEffectPropertyLight(), light2 = GLKEffectPropertyLight(), texture2d0 = GLKEffectPropertyTexture(), texture2d1 = GLKEffectPropertyTexture(), fog = GLKEffectPropertyFog()
  open func prepareToDraw() {}
}
open class GLKReflectionMapEffect: GLKBaseEffect { public let textureCubeMap = GLKEffectPropertyTexture(); open var matrix = GLKMatrix3Identity }
open class GLKSkyboxEffect: NSObject, GLKNamedEffect { open var label: String?, center = GLKVector3(), xSize: Float = 1, ySize: Float = 1, zSize: Float = 1; public let textureCubeMap = GLKEffectPropertyTexture(), transform = GLKEffectPropertyTransform(); open func prepareToDraw() {}; open func draw() {} }
public let GLKTextureLoaderApplyPremultiplication = "GLKTextureLoaderApplyPremultiplication", GLKTextureLoaderGenerateMipmaps = "GLKTextureLoaderGenerateMipmaps", GLKTextureLoaderOriginBottomLeft = "GLKTextureLoaderOriginBottomLeft", GLKTextureLoaderGrayscaleAsAlpha = "GLKTextureLoaderGrayscaleAsAlpha", GLKTextureLoaderSRGB = "GLKTextureLoaderSRGB", GLKTextureLoaderErrorDomain = "GLKTextureLoaderErrorDomain"
public enum GLKTextureInfoAlphaState: Int32, Sendable { case none, nonPremultiplied, premultiplied }
public enum GLKTextureInfoOrigin: Int32, Sendable { case unknown, topLeft, bottomLeft }
public typealias GLKTextureLoaderCallback = (GLKTextureInfo?, (any Error)?) -> Void
open class GLKTextureInfo: NSObject {
  public let alphaState = GLKTextureInfoAlphaState.none, textureOrigin = GLKTextureInfoOrigin.unknown, arrayLength: UInt32 = 0, depth: UInt32 = 0, mimapLevelCount: UInt32 = 0
  public let name: UInt32 = 0, target: UInt32 = 0x0DE1, width: UInt32 = 0, height: UInt32 = 0, containsMipmaps = false
}
/// Every request fails: a texture needs OpenGL ES
open class GLKTextureLoader: NSObject {
  static var none: any Error { CocoaError(.featureUnsupported, userInfo: [NSLocalizedDescriptionKey: "There is no OpenGL ES here."]) }
  open class func texture(withContentsOfFile path: String, options: [String: NSNumber]? = nil) throws -> GLKTextureInfo { throw none }
  open class func texture(withContentsOf url: URL, options: [String: NSNumber]? = nil) throws -> GLKTextureInfo { throw none }
  open class func texture(withContentsOf data: Data, options: [String: NSNumber]? = nil) throws -> GLKTextureInfo { throw none }
  open class func texture(with image: CGImage, options: [String: NSNumber]? = nil) throws -> GLKTextureInfo { throw none }
  open class func cubeMap(withContentsOfFile path: String, options: [String: NSNumber]? = nil) throws -> GLKTextureInfo { throw none }
  open class func cubeMap(withContentsOf url: URL, options: [String: NSNumber]? = nil) throws -> GLKTextureInfo { throw none }
}
