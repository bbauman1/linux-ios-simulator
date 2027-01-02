import CoreImage
import GLKit
import UIKit

func near(_ a: GLKVector3, _ x: Float, _ y: Float, _ z: Float, _ what: String, line: Int = #line) { check(abs(a.x - x) < 1e-4 && abs(a.y - y) < 1e-4 && abs(a.z - z) < 1e-4, "\(what): \(NSStringFromGLKVector3(a))", line: line) }
func near(_ a: GLKMatrix4, _ b: GLKMatrix4, _ what: String, line: Int = #line) { let d = GLKMatrix4Subtract(a, b); check((0..<4).allSatisfy { GLKVector4Length(GLKMatrix4GetColumn(d, $0)) < 1e-4 }, "\(what): \(NSStringFromGLKMatrix4(a))", line: line) }

/// As photo editors before Metal showed their pictures
private final class Painter: NSObject, GLKViewDelegate {
  let context = CIContext(eaglContext: EAGLContext(api: .openGLES2)!)
  func glkView(_ view: GLKView, drawIn rect: CGRect) {
    glClearColor(0, 0, 0, 0); glClear(GLbitfield(GL_COLOR_BUFFER_BIT))
    // The lower left quarter, in pixels
    context.draw(CIImage(color: .red).cropped(to: CGRect(x: 0, y: 0, width: 4, height: 4)), in: CGRect(x: 0, y: 0, width: 20, height: 20), from: CGRect(x: 0, y: 0, width: 4, height: 4))
  }
}

@main struct GLKitTests {
  @MainActor static func main() {
    let turn = GLKMatrix4MakeZRotation(.pi / 2); near(GLKMatrix4MultiplyVector3(turn, GLKVector3Make(1, 0, 0)), 0, 1, 0, "a quarter turn"); near(GLKMatrix4MultiplyVector3(GLKMatrix4MakeXRotation(.pi / 2), GLKVector3Make(0, 1, 0)), 0, 0, 1, "about x"); near(GLKMatrix4MultiplyVector3(GLKMatrix4MakeYRotation(.pi / 2), GLKVector3Make(0, 0, 1)), 1, 0, 0, "about y")
    let move = GLKMatrix4Translate(turn, 5, 0, 0); near(GLKMatrix4MultiplyVector3WithTranslation(move, GLKVector3Make(0, 0, 0)), 0, 5, 0, "moved, then turned"); same(GLKMatrix4MakeTranslation(1, 2, 3).m.12, 1, "by columns"); same(GLKMatrix4GetRow(GLKMatrix4MakeTranslation(1, 2, 3), 1).w, 2, "a row")
    var fine = false; let mixed = GLKMatrix4Rotate(GLKMatrix4Scale(move, 2, 3, 4), 0.7, 1, 2, 3); near(GLKMatrix4Multiply(GLKMatrix4Invert(mixed, &fine), mixed), GLKMatrix4Identity, "inverse"); check(fine, "has one"); _ = GLKMatrix4Invert(GLKMatrix4(), &fine); check(!fine, "zero has none"); near(GLKMatrix4Transpose(GLKMatrix4Transpose(mixed)), mixed, "turned over twice")
    let q = GLKQuaternionMakeWithAngleAndAxis(.pi / 2, 0, 0, 1); near(GLKQuaternionRotateVector3(q, GLKVector3Make(1, 0, 0)), 0, 1, 0, "quaternion"); near(GLKMatrix4MakeWithQuaternion(q), turn, "as a matrix"); near(GLKMatrix4MakeWithQuaternion(GLKQuaternionMakeWithMatrix4(GLKMatrix4MakeRotation(2.5, 1, -1, 2))), GLKMatrix4MakeRotation(2.5, 1, -1, 2), "and back"); check(abs(GLKQuaternionAngle(GLKQuaternionSlerp(GLKQuaternionIdentity, q, 0.5)) - .pi / 4) < 1e-4, "half way")
    let look = GLKMatrix4MakeLookAt(0, 0, 10, 0, 0, 0, 0, 1, 0), eye = GLKMatrix4MakePerspective(GLKMathDegreesToRadians(90), 1, 1, 100); near(GLKMatrix4MultiplyVector3WithTranslation(look, GLKVector3()), 0, 0, -10, "10 in front"); near(GLKMatrix4MultiplyAndProjectVector3(eye, GLKVector3Make(0, 0, -1)), 0, 0, -1, "near plane"); near(GLKMatrix4MultiplyAndProjectVector3(eye, GLKVector3Make(100, 0, -100)), 1, 0, 1, "far corner"); near(GLKMatrix4MultiplyVector3WithTranslation(GLKMatrix4MakeOrtho(0, 100, 0, 50, -1, 1), GLKVector3Make(100, 25, 0)), 1, 0, 0, "flat")
    var port: [Int32] = [0, 0, 200, 100]; let spot = GLKMathProject(GLKVector3Make(1, 2, 3), look, eye, &port), back = GLKMathUnproject(spot, look, eye, &port, &fine); check(fine && abs(back.x - 1) < 1e-2 && abs(back.y - 2) < 1e-2 && abs(back.z - 3) < 1e-2, "screen and back \(back)")
    near(GLKVector3CrossProduct(GLKVector3Make(1, 0, 0), GLKVector3Make(0, 1, 0)), 0, 0, 1, "cross"); same(GLKVector2Length(GLKVector2Make(3, 4)), 5, "length"); same(NSStringFromGLKVector3(GLKVector3Make(1, 2.5, 3)), "{1, 2.5, 3}", "text"); same(MemoryLayout<GLKMatrix4>.size, 64, "size"); check(GLKVector3AllEqualToScalar(GLKVector3Make(2, 2, 2), 2), "all equal")
    let stack = GLKMatrixStackCreate(nil)!.takeRetainedValue(); GLKMatrixStackTranslate(stack, 1, 0, 0); GLKMatrixStackPush(stack); GLKMatrixStackScale(stack, 2, 2, 2); same(GLKMatrixStackSize(stack), 2, "two"); GLKMatrixStackPop(stack); near(GLKMatrixStackGetMatrix4(stack), GLKMatrix4MakeTranslation(1, 0, 0), "the first is back")
    let effect = GLKBaseEffect(); effect.transform.modelviewMatrix = GLKMatrix4MakeScale(2, 1, 1); same(effect.transform.normalMatrix.m00, 0.5, "normals"); do { _ = try GLKTextureLoader.texture(withContentsOfFile: "x.png"); check(false, "no texture") } catch { check(true, "no texture") }
    let gl = EAGLContext(api: .openGLES3)!; EAGLContext.setCurrent(gl); check(EAGLContext.current() === gl, "the current context")
    let painter = Painter(), view = GLKView(frame: CGRect(x: 0, y: 0, width: 20, height: 20), context: gl); view.delegate = painter
    let format = UIGraphicsImageRendererFormat(); format.scale = 2
    let shot = UIGraphicsImageRenderer(size: view.bounds.size, format: format).image { _ in view.draw(view.bounds) }.cgImage!
    var pixels = [UInt8](repeating: 0, count: 40 * 40 * 4)
    CGContext(data: &pixels, width: 40, height: 40, bitsPerComponent: 8, bytesPerRow: 160, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(shot, in: CGRect(x: 0, y: 0, width: 40, height: 40))
    func red(_ x: Int, _ y: Int) -> Bool { pixels[(y * 40 + x) * 4] > 200 }
    check(red(5, 35) && !red(5, 5) && !red(35, 35), "Core Image draws in the view, from the lower left corner")
    finish("GLKit")
  }
}
