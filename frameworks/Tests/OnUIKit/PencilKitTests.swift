import PencilKit
import UIKit

@MainActor func run(_ seconds: Double = 0.1) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
@MainActor func all<T: UIView>(_ type: T.Type, in view: UIView) -> [T] { ((view as? T).map { [$0] } ?? []) + view.subviews.flatMap { all(type, in: $0) } }
@MainActor func shoot(_ window: UIWindow, _ name: String) {
  guard let folder = ProcessInfo.processInfo.environment["PICTURES"] else { return }; window.layoutIfNeeded(); run(0.4)
  try? UIGraphicsImageRenderer(bounds: window.bounds).image { window.layer.render(in: $0.cgContext) }.pngData()?.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
}
final class Follower: NSObject, PKCanvasViewDelegate, PKToolPickerObserver {
  var changes = 0, rendered = 0, shown: [Bool] = [], tools = 0
  func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) { changes += 1 }
  func canvasViewDidFinishRendering(_ canvasView: PKCanvasView) { rendered += 1 }
  func toolPickerVisibilityDidChange(_ toolPicker: PKToolPicker) { shown.append(toolPicker.isVisible) }
  func toolPickerSelectedToolDidChange(_ toolPicker: PKToolPicker) { tools += 1 }
}
func point(_ x: CGFloat, _ y: CGFloat, _ time: Double = 0, _ width: CGFloat = 4) -> PKStrokePoint { PKStrokePoint(location: CGPoint(x: x, y: y), timeOffset: time, size: CGSize(width: width, height: width), opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2) }
func line(_ from: CGFloat, _ to: CGFloat, y: CGFloat, _ ink: PKInk = PKInk(.pen, color: .red), width: CGFloat = 4) -> PKStroke { PKStroke(ink: ink, path: PKStrokePath(controlPoints: (0...10).map { point(from + (to - from) * CGFloat($0) / 10, y, Double($0) / 10, width) }, creationDate: Date())) }
/// Red, green, blue and alpha at a place of a picture at scale 1
func color(_ image: UIImage, _ x: Int, _ y: Int) -> [UInt8] {
  var bytes = [UInt8](repeating: 0, count: 4); let context = CGContext(data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!, picture = image.cgImage!
  context.draw(picture, in: CGRect(x: -x, y: y + 1 - picture.height, width: picture.width, height: picture.height)); return Array(UnsafeBufferPointer(start: context.data!.assumingMemoryBound(to: UInt8.self), count: 4))
}

@main struct PencilKitTests {
  @MainActor static func main() throws {
    // paths
    let path = line(0, 100, y: 50).path; same(path.count, 11, "points"); check(abs(path.interpolatedLocation(at: 0).x) < 0.001 && abs(path.interpolatedLocation(at: 10).x - 100) < 0.001, "begins and ends at the points"); check(abs(path.interpolatedLocation(at: 5).x - 50) < 0.001, "middle"); check(abs(path.interpolatedPoint(at: 5).timeOffset - 0.5) < 0.001, "time")
    let steps = Array(path.interpolatedPoints(by: .distance(10))); check(steps.count == 11 && abs(steps[3].location.x - 30) < 0.2, "every 10: \(steps.count)"); same(Array(path.interpolatedPoints(in: 2...4, by: .parametricStep(0.5))).count, 5, "half steps"); check(abs(path.parametricValue(0, offsetBy: .time(0.35)) - 3.5) < 0.05, "by time"); check(abs(path.parametricValue(5, offsetBy: .distance(-20)) - 3) < 0.05, "back")
    let round = PKStrokePath(bezierPath: UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: 100, height: 60)).cgPath, creationDate: Date()) { point($0.location.x, $0.location.y) }; check(round.count > 20 && abs(round.bezierRepresentation.boundingBox.width - 100) < 2, "from an oval")

    // drawings
    var drawing = PKDrawing(strokes: [line(10, 110, y: 20), line(10, 110, y: 60, PKInk(.marker, color: .blue), width: 20)]); let box = drawing.bounds; check(abs(box.minX - 0) < 1 && abs(box.maxX - 120) < 1 && abs(box.minY - 18) < 1 && abs(box.maxY - 70) < 1, "bounds \(box)")
    let picture = drawing.image(from: CGRect(x: 0, y: 0, width: 130, height: 80), scale: 1); same(picture.size, CGSize(width: 130, height: 80), "size"); same(color(picture, 60, 20), [255, 0, 0, 255], "pen"); same(color(picture, 60, 40), [0, 0, 0, 0], "empty"); let mark = color(picture, 60, 60); check(mark[2] > 100 && mark[3] > 100 && mark[3] < 200, "marker lets light through \(mark)")
    same(drawing.image(from: CGRect(x: 0, y: 0, width: 130, height: 80), scale: 3).cgImage?.width, 390, "scale")
    let saved = try PKDrawing(data: drawing.dataRepresentation()); same(saved.strokes.count, 2, "saved"); same(saved, drawing, "the same"); same(color(saved.image(from: CGRect(x: 0, y: 0, width: 130, height: 80), scale: 1), 60, 20), [255, 0, 0, 255], "looks the same"); same(try JSONDecoder().decode([PKDrawing].self, from: JSONEncoder().encode([drawing])).first, drawing, "Codable")
    do { _ = try PKDrawing(data: Data("wrong".utf8)); check(false, "refuses") } catch { check(true, "refuses") }
    check(abs(drawing.transformed(using: CGAffineTransform(translationX: 50, y: 0)).bounds.minX - 50) < 1, "moved"); same(drawing.appending(saved).strokes.count, 4, "appended")
    let cut = drawing.erasingPath(PKStrokePath(controlPoints: [point(60, 10, 0, 20), point(60, 30, 1, 20)], creationDate: Date())); same(cut.strokes.count, 3, "a line in two pieces"); let after = cut.image(from: CGRect(x: 0, y: 0, width: 130, height: 80), scale: 1); same(color(after, 60, 20)[3], 0, "a gap"); same(color(after, 20, 20), [255, 0, 0, 255], "the rest stays")
    drawing.strokes[0].mask = UIBezierPath(rect: CGRect(x: 0, y: 0, width: 60, height: 80)); let half = drawing.image(from: CGRect(x: 0, y: 0, width: 130, height: 80), scale: 1); check(color(half, 30, 20)[3] == 255 && color(half, 90, 20)[3] == 0, "mask"); same(drawing.strokes[0].maskedPathRanges.count, 1, "one part"); same(try PKDrawing(data: drawing.dataRepresentation()).strokes[0].mask?.bounds, CGRect(x: 0, y: 0, width: 60, height: 80), "mask saved")

    // tools
    let white = PKInkingTool.convertColor(.black, from: .light, to: .dark); var w: CGFloat = 0, a: CGFloat = 0; white.getWhite(&w, alpha: &a); same(w, 1, "black is white in the dark"); same(PKInkingTool(.pen, color: .black, width: 500).width, 25.7, "widest"); same(PKInkingTool(.pen), PKInkingTool(.pen), "equal"); same(PKInk(.reed).requiredContentVersion, .version4, "version")

    // the app holds the first responder
    exit(UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(App.self)))
  }
}
final class App: UIResponder, UIApplicationDelegate {
  func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool { Timer.scheduledTimer(withTimeInterval: 0.01, repeats: false) { _ in MainActor.assumeIsolated { self.test() } }; return true }
  func test() {
    UIView.setAnimationsEnabled(false); let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852)), root = UIViewController(), canvas = PKCanvasView(frame: CGRect(x: 0, y: 0, width: 393, height: 852)), ear = Follower(); root.view.addSubview(canvas); window.rootViewController = root; window.makeKeyAndVisible(); canvas.delegate = ear; check(canvas.delegate === ear, "delegate")
    same(canvas.panGestureRecognizer.minimumNumberOfTouches, 2, "two fingers scroll"); canvas.drawingPolicy = .pencilOnly; same(canvas.panGestureRecognizer.minimumNumberOfTouches, 1, "one without a pencil"); canvas.drawingPolicy = .anyInput
    let colors: [UIColor] = [.systemRed, .darkGray, .systemYellow, .black, .systemBlue, .systemTeal, .systemOrange, .systemPurple]; var strokes: [PKStroke] = []
    for (i, type) in PKInkingTool.InkType.allCases.enumerated() {
      var points: [PKStrokePoint] = []; for n in 0...20 { let t = CGFloat(n), x: CGFloat = 40 + t * 15, y: CGFloat = 120 + CGFloat(i) * 60 + 18 * sin(t / 2), part: CGFloat = type == .fountainPen ? 0.6 + 0.4 * abs(cos(t / 2)) : 1; points.append(point(x, y, Double(n) / 20, type.defaultWidth * part)) }
      strokes.append(PKStroke(ink: PKInk(type, color: colors[i]), path: PKStrokePath(controlPoints: points, creationDate: Date())))
    }
    canvas.drawing = PKDrawing(strokes: strokes); run(); same(ear.changes, 1, "told"); same(ear.rendered, 1, "drawn")
    // A canvas zooms its own drawing, whatever view its delegate names, as the one of the scroll view around it does.
    let zoomed = PKCanvasView(frame: CGRect(x: 0, y: 0, width: 200, height: 200)), names = Names(); zoomed.delegate = names; zoomed.contentSize = CGSize(width: 200, height: 400)
    zoomed.maximumZoomScale = 4; zoomed.zoomScale = 2; same(zoomed.zoomScale, 2, "keeps the zoom"); same(zoomed.contentSize, CGSize(width: 400, height: 800), "grows"); check(names.view.transform.isIdentity, "leaves the view alone")
    zoomed.zoomScale = 9; same(zoomed.zoomScale, 4, "within its limits"); zoomed.zoomScale = 4; same(names.zooms, 2, "told of each change")
    let picker = PKToolPicker(); picker.prefersDismissControlVisible = true; picker.addObserver(canvas); picker.addObserver(ear); picker.setVisible(true, forFirstResponder: canvas); check(!picker.isVisible, "not yet"); check(canvas.becomeFirstResponder(), "first responder"); check(picker.isVisible, "visible"); same(ear.shown, [true], "told that it shows"); check(picker.frameObscured(in: canvas).minY > 650, "covers the bottom")
    shoot(window, "pencilkit"); let buttons = all(UIButton.self, in: window), press = { (name: String) in all(UIButton.self, in: window).first { $0.accessibilityLabel == name }?.sendActions(for: .primaryActionTriggered) }; if !buttons.contains(where: { $0.accessibilityLabel == "Marker" }) { same(picker.frameObscured(in: canvas).width, 80, "a round button"); press("Pen"); shoot(window, "pencilkit-open") }; check(all(UIButton.self, in: window).contains { $0.accessibilityLabel == "Marker" }, "tools"); press("Marker"); same((canvas.tool as? PKInkingTool)?.inkType, .marker, "canvas takes the tool"); if all(UIButton.self, in: window).contains(where: { $0.accessibilityLabel == "Blue" }) { press("Blue"); same((canvas.tool as? PKInkingTool)?.color, .systemBlue.withAlphaComponent(0.8), "and the color") }; press("Marker"); press("Width 5"); same((canvas.tool as? PKInkingTool)?.width, 80, "and the width"); press("Eraser"); check(canvas.tool is PKEraserTool, "eraser"); press("Ruler"); check(canvas.isRulerActive, "ruler")
    picker.selectedTool = PKInkingTool(.pen, color: .red, width: 8); same(picker.selectedToolItem.identifier, "com.apple.ink.pen", "set from code"); same((canvas.tool as? PKInkingTool)?.width, 8, "reaches the canvas"); press("Lasso"); canvas.selectAll(nil); same(canvas.selection.count, 8, "all held"); shoot(window, "pencilkit-lasso"); canvas.delete(nil); same(canvas.drawing.strokes.count, 0, "deleted"); canvas.undoManager?.undo(); same(canvas.drawing.strokes.count, 8, "undone")
    picker.stateAutosaveName = "test"; picker.selectedTool = PKInkingTool(.pencil, color: .green, width: 9); let other = PKToolPicker(); other.stateAutosaveName = "test"; same((other.selectedTool as? PKInkingTool)?.inkType, .pencil, "kept"); same((other.selectedTool as? PKInkingTool)?.width, 9, "its width too")
    window.overrideUserInterfaceStyle = .dark; run(); shoot(window, "pencilkit-dark"); press("Done"); check(!picker.isVisible, "done"); same(ear.shown, [true, false], "told that it hides")
    finish("PencilKit")
  }
}
final class Names: NSObject, PKCanvasViewDelegate {
  let view = UIView(); var zooms = 0
  func viewForZooming(in scrollView: UIScrollView) -> UIView? { view }
  func scrollViewDidZoom(_ scrollView: UIScrollView) { zooms += 1 }
}
