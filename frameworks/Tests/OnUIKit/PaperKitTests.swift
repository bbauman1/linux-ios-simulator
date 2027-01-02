import PaperKit
import UIKit

let touchCall = unsafeBitCast(dlsym(nil, "SIMHostTouch"), to: (@convention(c) (Int, Int, Double, Double) -> Void).self)
func hostTouch(_ phase: Int, _ id: Int, _ at: CGPoint) { touchCall(phase, id, Double(at.x), Double(at.y)) }
@MainActor func run(_ seconds: Double = 0.05) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
@MainActor func shoot(_ window: UIWindow, _ name: String) { guard let folder = ProcessInfo.processInfo.environment["PICTURES"] else { return }; window.layoutIfNeeded(); run(0.3); try? UIGraphicsImageRenderer(bounds: window.bounds).image { window.layer.render(in: $0.cgContext) }.pngData()?.write(to: URL(fileURLWithPath: "\(folder)/\(name).png")) }
@MainActor func finger(_ points: [CGPoint]) { hostTouch(0, 1, points[0]); run(0.02); for (a, b) in zip(points, points.dropFirst()) { for i in 1...5 { let t = CGFloat(i) / 5; hostTouch(1, 1, CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)); run(0.01) } }; run(0.04); hostTouch(3, 1, points.last!); run(0.05) }
func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
func close(_ a: CGFloat, _ b: CGFloat, _ room: CGFloat = 1) -> Bool { abs(a - b) <= room }
let red = CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1), blue = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)
/// Red, green, blue and alpha of the paper drawn at its own size
func pixels(_ paper: PaperMarkup, dark: Bool = false) async -> (Int, Int) -> [UInt8] {
  let w = Int(paper.bounds.width), h = Int(paper.bounds.height), context = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; context.translateBy(x: 0, y: CGFloat(h)); context.scaleBy(x: 1, y: -1)
  await paper.draw(in: context, frame: CGRect(x: 0, y: 0, width: w, height: h), options: RenderingOptions(darkUserInterfaceStyle: dark)); let bytes = Array(UnsafeBufferPointer(start: context.data!.assumingMemoryBound(to: UInt8.self), count: w * h * 4)); return { x, y in Array(bytes[(y * w + x) * 4..<(y * w + x) * 4 + 4]) }
}
final class Hearer: PaperMarkupViewController.Delegate {
  var changes = 0, selections = 0, drawings = 0, frames = 0, tapped: [UUID] = [], dropped: [CGPoint] = []
  func paperMarkupViewControllerDidChangeMarkup(_ page: PaperMarkupViewController) { changes += 1 }
  func paperMarkupViewControllerDidChangeSelection(_ page: PaperMarkupViewController) { selections += 1 }
  func paperMarkupViewControllerDidBeginDrawing(_ page: PaperMarkupViewController) { drawings += 1 }
  func paperMarkupViewControllerDidChangeContentVisibleFrame(_ page: PaperMarkupViewController) { frames += 1 }
  func paperMarkupViewController(_ page: PaperMarkupViewController, didTapAdornmentWithID id: UUID) { tapped.append(id) }
  func paperMarkupViewController(_ page: PaperMarkupViewController, willUpdateAdornmentWithID id: UUID, toProposedAnchor anchor: MarkupAdornment.Anchor) -> MarkupAdornment.Anchor? { let at = anchor.location(in: page.markup!)!; return at.x > 300 ? nil : .canvas(location: CGPoint(x: at.x, y: (at.y / 10).rounded() * 10)) }
  func paperMarkupViewController(_ page: PaperMarkupViewController, didUpdateAdornmentWithID id: UUID, toAnchor anchor: MarkupAdornment.Anchor) { dropped.append(anchor.location(in: page.markup!)!) }
}

@main struct PaperKitTests { @MainActor static func main() { exit(UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(App.self))) } }
final class App: UIResponder, UIApplicationDelegate {
  func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool { Task { @MainActor in do { try await model() } catch { check(false, "no error: \(error)") }; Timer.scheduledTimer(withTimeInterval: 0.01, repeats: false) { _ in MainActor.assumeIsolated { self.page(); finish("PaperKit") } } }; return true }

  func model() async throws {
    var paper = PaperMarkup(bounds: CGRect(x: 0, y: 0, width: 200, height: 300)); paper.insertNewShape(configuration: ShapeConfiguration(type: .rectangle, fillColor: red), frame: CGRect(x: 10, y: 10, width: 60, height: 40)); paper.insertNewShape(configuration: ShapeConfiguration(type: .ellipse, fillColor: nil, strokeColor: blue, lineWidth: 4), frame: CGRect(x: 100, y: 10, width: 60, height: 60))
    paper.insertNewLine(configuration: ShapeConfiguration(type: .line, strokeColor: red, lineWidth: 4), from: p(20, 150), to: p(120, 100), endMarker: true); paper.insertNewTextbox(attributedText: AttributedString("Hello"), frame: CGRect(x: 10, y: 200, width: 100, height: 40))
    let picture = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20), format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).image { UIColor.green.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 20, height: 20)); UIColor.blue.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 10, height: 20)) }.cgImage!
    paper.insertNewImage(picture, frame: CGRect(x: 130, y: 200, width: 40, height: 40)); same(paper.subelements.count, 5, "elements")
    var at = await pixels(paper); same(at(30, 30), [255, 0, 0, 255], "filled"); same(at(130, 40), [0, 0, 0, 0], "an empty ellipse"); same(at(130, 10), [0, 0, 255, 255], "its line"); same(at(70, 125), [255, 0, 0, 255], "a line that goes up"); same(at(135, 220), [0, 0, 255, 255], "left half"); same(at(165, 220), [0, 255, 0, 255], "right half")
    check((200..<240).contains { y in (10..<110).contains { at($0, y)[3] > 200 && at($0, y)[0] < 50 } }, "black text"); at = await pixels(paper, dark: true); check((200..<240).contains { y in (10..<110).contains { at($0, y)[0] > 200 } }, "white in the dark")
    same(paper.featureSet.features, [.shapeFills, .shapeStrokes, .text, .images], "features"); same(paper.featureSet.shapes, [.rectangle, .ellipse, .line], "shapes"); same(paper.featureSet.lineMarkerPositions, .single, "one arrow"); same(await paper.indexableContent, "Hello", "words")

    // turned and moved
    var tall = PaperMarkup(bounds: CGRect(x: 0, y: 0, width: 100, height: 100)); tall.insertNewShape(configuration: ShapeConfiguration(type: .rectangle, fillColor: red), frame: CGRect(x: 10, y: 40, width: 80, height: 20), rotation: .pi / 2); at = await pixels(tall); same(at(50, 15)[3], 255, "turned upright"); same(at(15, 50)[3], 0, "not across"); let box = tall.contentsRenderFrame; check(close(box.minX, 40) && close(box.height, 80), "the box around: \(box)")
    tall.transformContent(CGAffineTransform(scaleX: 0.5, y: 0.5)); let small = tall.subelements[0]; check(close(small.frame.width, 40) && close(small.frame.midX, 25) && close(small.rotation, .pi / 2, 0.001), "scaled: \(small.frame)")

    // loupe
    var seen = PaperMarkup(bounds: CGRect(x: 0, y: 0, width: 100, height: 100)); seen.insertNewShape(configuration: ShapeConfiguration(type: .rectangle, fillColor: red), frame: CGRect(x: 45, y: 45, width: 10, height: 10)); at = await pixels(seen); same(at(42, 50)[3], 0, "small"); seen.subelements.append(LoupeMarkup(frame: CGRect(x: 20, y: 20, width: 60, height: 60), magnification: 3)); at = await pixels(seen); same(at(38, 50), [255, 0, 0, 255], "three times as large"); same(at(32, 50), [255, 255, 255, 255], "white around it")

    // boxes that grow with their text
    var grows = ShapeMarkup(shape: .rectangle, frame: CGRect(x: 0, y: 0, width: 60, height: 30), attributedText: AttributedString("Short"), autoresizing: [.flexibleWidth]); let before = grows.renderFrame.width; grows.attributedText = AttributedString("This is much longer text"); same(grows.frame.width, 60, "the frame stays"); check(grows.renderFrame.width > before + 60, "what is drawn grows")
    var round = ShapeMarkup(shape: .roundedRectangle(cornerRadius: 0.2), frame: CGRect(x: 0, y: 0, width: 100, height: 100)); same(round.shapeScaled, .roundedRectangle(cornerRadius: 20), "in points"); round.frame.size = CGSize(width: 200, height: 200); same(round.shapeScaled, .roundedRectangle(cornerRadius: 40), "larger")

    var talk = PaperMarkup(bounds: CGRect(x: 0, y: 0, width: 100, height: 100)); talk.insertNewShape(configuration: ShapeConfiguration(type: .chatBubble, fillColor: nil, strokeColor: red, lineWidth: 2), frame: CGRect(x: 5, y: 5, width: 90, height: 80)); at = await pixels(talk); check(3...5 ~= (0..<100).filter { at(50, $0)[3] > 128 }.count, "an outline above and below"); check((22..<35).contains { at($0, 70)[3] == 0 }, "open to its tail")

    // the set
    let first = paper.subelements.ids[0], one = paper.subelements[0]; var set = paper.subelements; same(set.append(one).inserted, false, "once"); same(set.append(one).index, 0, "where it is"); same(set.removeElement(for: first)?.elementID, first, "taken out"); same(set.count, 4, "one fewer"); same(set.insert(one, at: 2).index, 2, "put in"); same(MarkupOrderedSet.ElementID(rawValue: first.rawValue), first, "a name for it"); if case .shape(let id) = first { same(set[id]?.frame, one.frame, "by its id") } else { check(false, "a shape") }

    // saved
    var rich = AttributedString("Big"); rich.uiKit.font = .boldSystemFont(ofSize: 30); rich.uiKit.foregroundColor = .red; paper.insertNewTextbox(attributedText: rich + AttributedString(" small"), frame: CGRect(x: 0, y: 250, width: 190, height: 40)); paper.subelements.append(PKStroke(ink: PKInk(.pen, color: .blue), path: PKStrokePath(controlPoints: [0, 50, 100].map { PKStrokePoint(location: CGPoint(x: $0, y: 180), timeOffset: 0, size: CGSize(width: 6, height: 6), opacity: 1, force: 1, azimuth: 0, altitude: 1) }, creationDate: Date())))
    paper.subelements.append(LinkMarkup(url: URL(string: "https://example.com")!, frame: CGRect(x: 0, y: 0, width: 5, height: 5))); paper.backgroundColor = CGColor(srgbRed: 1, green: 1, blue: 0, alpha: 1)
    let data = try await paper.dataRepresentation(), back = try PaperMarkup(dataRepresentation: data); same(back.id, paper.id, "same paper"); same(back.subelements.ids.map(\.rawValue), paper.subelements.ids.map(\.rawValue), "same elements"); let a = await pixels(paper), b = await pixels(back); check(stride(from: 0, to: 300, by: 3).allSatisfy { y in stride(from: 0, to: 200, by: 3).allSatisfy { a($0, y) == b($0, y) } }, "looks the same"); same(a(50, 180), [0, 0, 255, 255], "a stroke"); same(a(195, 5), [255, 255, 0, 255], "the color of the paper")
    func error(_ data: Data) -> MarkupError? { do { _ = try PaperMarkup(dataRepresentation: data); return nil } catch { return error as? MarkupError } }; same(error(Data("nothing".utf8)), .incorrectFormat, "another file"); same(error(data.prefix(data.count / 2)), .malformedData, "half a file"); same(error(Data("tapsim paper 9\n".utf8)), .incompatibleFormatTooNew, "from later")
    var less = FeatureSet.latest; less.remove(.images); less.remove(.drawing); less.shapes = [.rectangle]; var few = paper; few.removeContentUnsupported(by: less); same(few.subelements.count, 4, "what fits"); check(few.featureSet.isSubset(of: less), "a subset")
  }

  func page() {
    UIView.setAnimationsEnabled(false); let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852)), ear = Hearer(); var paper = PaperMarkup(bounds: window.bounds); paper.insertNewShape(configuration: ShapeConfiguration(type: .rectangle, fillColor: red), frame: CGRect(x: 100, y: 200, width: 100, height: 80))
    let page = PaperMarkupViewController(markup: paper, supportedFeatureSet: .latest); page.delegate = ear; page.scrollConfiguration.contentInsetAdjustmentBehavior = .never; window.rootViewController = page; window.makeKeyAndVisible(); window.layoutIfNeeded(); run(0.2); let id = page.markup!.subelements.ids[0]; var frame: CGRect { page.markup!.subelements[id]!.frame }; check(page.becomeFirstResponder(), "first responder")
    
    finger([p(300, 600)]); same(page.selection, [], "nothing there"); finger([p(150, 240)]); same(page.selection, [id], "a tap selects"); same(ear.selections, 1, "told"); run(0.5)
    finger([p(150, 240), p(180, 300)]); check(close(frame.minX, 130) && close(frame.minY, 260), "moved: \(frame)"); same(ear.changes, 1, "told once"); page.undoManager?.undo(); check(close(frame.minX, 100), "undone"); page.undoManager?.redo(); check(close(frame.minX, 130), "and again")
    finger([p(230, 340), p(260, 380)]); check(close(frame.width, 130) && close(frame.height, 120) && close(frame.minX, 130), "a corner stretches: \(frame)"); finger([p(130, 320), p(150, 320)]); check(close(frame.minX, 150) && close(frame.maxX, 260), "the left side: \(frame)")
    finger([p(205, 234), p(290, 320)]); check(close(page.markup!.subelements[id]!.rotation, .pi / 2, 0.1), "turned: \(page.markup!.subelements[id]!.rotation)"); shoot(window, "paper-selected")
    page.copy(nil); page.paste(nil); same(page.markup?.subelements.count, 2, "pasted"); check(page.selection != [id], "the new one is selected"); page.delete(nil); same(page.markup?.subelements.count, 1, "deleted"); same(page.selection, [], "nothing selected")

    // drawing
    page.directTouchMode = .drawing; page.drawingTool = PKInkingTool(.pen, color: .blue, width: 6); finger([p(40, 500), p(200, 560), p(340, 500)]); same(ear.drawings, 1, "began to draw"); same(page.markup?.subelements.strokes.count, 1, "a stroke"); let stroke = page.markup!.subelements.strokes[0].renderBounds; check(close(stroke.minX, 38, 5) && close(stroke.maxX, 342, 5), "where the finger was: \(stroke)")
    page.drawingTool = PKEraserTool(.fixedWidthBitmap, width: 30); finger([p(200, 480), p(200, 620)]); same(page.markup?.subelements.strokes.count, 2, "in two pieces"); page.drawingTool = PKLassoTool(); finger([p(20, 480), p(20, 620), p(190, 620), p(190, 480), p(20, 480)]); same(page.selection.count, 1, "a loop around one"); page.selection = []; page.drawingTool = PKEraserTool(.vector); finger([p(100, 480), p(100, 620)]); same(page.markup?.subelements.strokes.count, 1, "whole strokes")
    page.directTouchMode = .selection; let picker = PKToolPicker(); picker.addObserver(page); page.pencilKitResponderState.activeToolPicker = picker; page.pencilKitResponderState.toolPickerVisibility = .visible; check(picker.isVisible, "the picker shows"); picker.selectedTool = PKInkingTool(.marker, color: .green, width: 20); finger([p(60, 100), p(300, 100)]); same(page.markup?.subelements.strokes.last?.ink.inkType, .marker, "draws while it shows"); page.pencilKitResponderState.toolPickerVisibility = .hidden; check(!picker.isVisible, "hidden"); let count = page.markup!.subelements.count; finger([p(60, 130), p(300, 130)]); same(page.markup?.subelements.count, count, "no longer draws")

    // the insert menu
    let menu = MarkupEditViewController(supportedFeatureSet: .latest, additionalActions: [UIAction(title: "Own") { _ in }]); menu.delegate = page; menu.loadViewIfNeeded(); func buttons(_ view: UIView) -> [UIButton] { (view as? UIButton).map { [$0] } ?? view.subviews.flatMap(buttons) }; let all = buttons(menu.view); func press(_ name: String) { all.first { $0.accessibilityLabel == name || $0.configuration?.title == name }?.sendActions(for: .primaryActionTriggered) }
    check(all.contains { $0.configuration?.title == "Own" }, "the app's own entry"); press("Star"); let star = page.selectedMarkup.subelements.first as? ShapeMarkup; same(star?.shape.configurationType, .star, "a star, selected"); check(close(star!.frame.midX, 196.5) && close(star!.frame.midY, 426), "in the middle: \(star!.frame)"); press("Star"); check(!close((page.selectedMarkup.subelements[0]).frame.minX, star!.frame.minX), "the next one beside it")
    press("Arrow"); same((page.selectedMarkup.subelements.first as? ShapeMarkup)?.endLineMarker, .arrow, "an arrow"); press("Text Box"); let text = page.selectedMarkup.subelements[0] as! ShapeMarkup; same(String(text.attributedText.characters), "Text", "a text box"); run(0.5)
    finger([p(text.frame.midX, text.frame.midY)]); finger([p(text.frame.midX, text.frame.midY)]); func editors(_ view: UIView) -> [UITextView] { (view as? UITextView).map { [$0] } ?? view.subviews.flatMap(editors) }; let editor = editors(page.view).first; check(editor?.isFirstResponder == true, "two taps write"); editor?.insertText("Hi"); finger([p(30, 750)]); same(page.markup!.subelements[text.id].map { String($0.attributedText.characters) }, "Hi", "written"); check(editors(page.view).isEmpty, "done"); shoot(window, "paper-menu")

    // from a button over the tools, also on an iPhone
    let plus = UIBarButtonItem(systemItem: .add); picker.accessoryItem = plus; page.pencilKitResponderState.toolPickerVisibility = .visible; page.becomeFirstResponder(); check(picker.isVisible, "the tools are back"); if let round = window.subviews.first(where: { $0.accessibilityIdentifier == "PKToolPicker" }), round.bounds.width == 80 { buttons(round)[0].sendActions(for: .primaryActionTriggered); run(0.1) }  // iOS 26 folds them into a button
    let small = MarkupEditViewController(supportedFeatureSet: .latest); small.delegate = page; small.modalPresentationStyle = .popover; small.popoverPresentationController?.barButtonItem = plus; page.present(small, animated: false); run(0.1); window.layoutIfNeeded()
    let place = small.view.convert(small.view.bounds, to: nil), panel = picker.frameObscured(in: window); check(close(place.maxY, panel.minY, 20) && place.width < 300 && place.maxX > 340, "a popover over the plus button: \(place), \(panel)"); small.dismiss(animated: false); run(0.1); page.pencilKitResponderState.toolPickerVisibility = .hidden

    // pins, zoom
    let pin = MarkupAdornment(anchor: .canvas(location: p(80, 700))); page.adornments = [pin]; same(page.adornmentFrame(for: pin.id).map { p($0.midX, $0.midY) }, p(80, 700), "a pin"); finger([p(80, 700)]); run(0.4); same(ear.tapped, [pin.id], "tapped"); finger([p(80, 700), p(150, 643)]); same(ear.dropped.count, 1, "dragged"); check([640, 650].contains(page.adornments[0].anchor.location(in: page.markup!)!.y), "where the app allows: \(page.adornments[0].anchor)")
    same(page.contentVisibleFrame, window.bounds, "all of it"); page.zoomRange = 1...4; page.contentVisibleFrame = CGRect(x: 100, y: 200, width: 196.5, height: 426); same(page.scrollConfiguration.zoomScale, 2, "twice as large"); check(close(page.contentVisibleFrame.minX, 100) && close(page.contentVisibleFrame.minY, 200), "there: \(page.contentVisibleFrame)"); check(ear.frames > 0, "told"); check(close(page.adornmentFrame(for: pin.id)!.width, 48), "a pin keeps its size"); shoot(window, "paper-zoomed"); page.scrollConfiguration.zoomScale = 1; same(page.contentVisibleFrame.width, 393, "back")
    page.isEditable = false; page.directTouchMode = .drawing; let now = page.markup!.subelements.count; finger([p(40, 300), p(200, 360)]); same(page.markup?.subelements.count, now, "only for looking")
  }
}
