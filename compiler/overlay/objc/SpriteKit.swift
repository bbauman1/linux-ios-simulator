// Objective-C code makes these with class methods, which Swift has as init().
import Metal
import UIKit

extension SKRenderer { @objc(rendererWithDevice:) public class func _objc_make(_ d: any MTLDevice) -> SKRenderer { SKRenderer(device: d) } }
extension SKNode { @objc(node) public class func _objc_make() -> Self { (self as NSObject.Type).init() as! Self } }
extension SKScene { @objc(sceneWithSize:) public class func _objc_make(_ s: CGSize) -> SKScene { SKScene(size: s) } }
extension SKSpriteNode {
  @objc(spriteNodeWithImageNamed:) public class func _objc_make(_ n: String) -> SKSpriteNode { SKSpriteNode(imageNamed: n) }
  @objc(spriteNodeWithTexture:) public class func _objc_make(texture t: SKTexture?) -> SKSpriteNode { SKSpriteNode(texture: t) }
  @objc(spriteNodeWithColor:size:) public class func _objc_make(_ c: UIColor, _ s: CGSize) -> SKSpriteNode { SKSpriteNode(color: c, size: s) }
}
extension SKLabelNode {
  @objc(labelNodeWithText:) public class func _objc_make(_ t: String?) -> SKLabelNode { SKLabelNode(text: t) }
  @objc(labelNodeWithFontNamed:) public class func _objc_make(font n: String?) -> SKLabelNode { SKLabelNode(fontNamed: n) }
}
extension SKTexture {
  @objc(textureWithImageNamed:) public class func _objc_make(_ n: String) -> SKTexture { SKTexture(imageNamed: n) }
  @objc(textureWithImage:) public class func _objc_make(_ i: UIImage) -> SKTexture { SKTexture(image: i) }
  @objc(textureWithCGImage:) public class func _objc_make(cg i: CGImage) -> SKTexture { SKTexture(cgImage: i) }
}
