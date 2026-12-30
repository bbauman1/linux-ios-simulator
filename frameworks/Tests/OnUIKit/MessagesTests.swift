import ImageIO
import Messages
import Social
import UIKit
import UniformTypeIdentifiers

@MainActor func spin(until done: () -> Bool) { let end = Date() + 5; while !done(), Date() < end { RunLoop.main.run(until: Date() + 0.01) } }
@MainActor func picture(_ color: UIColor, side: Int = 40) -> CGImage { let format = UIGraphicsImageRendererFormat(); format.scale = 1; return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { color.setFill(); $0.fill(CGRect(x: 0, y: 0, width: side, height: side)) }.cgImage! }

final class App: MSMessagesAppViewController {
  var events: [String] = []
  override func didBecomeActive(with conversation: MSConversation) { events.append("active") }
  override func willResignActive(with conversation: MSConversation) { events.append("resign") }
  override func didStartSending(_ message: MSMessage, conversation: MSConversation) { events.append("sent \(message.summaryText ?? "")") }
  override func didCancelSending(_ message: MSMessage, conversation: MSConversation) { events.append("cancel") }
  override func didReceive(_ message: MSMessage, conversation: MSConversation) { events.append("received") }
  override func didTransition(to style: MSMessagesAppPresentationStyle) { events.append(style == .expanded ? "expanded" : "compact") }
}
final class Browser: MSStickerBrowserViewController {
  var stickers: [MSSticker] = []
  override func numberOfStickers(in stickerBrowserView: MSStickerBrowserView) -> Int { stickers.count }
  override func stickerBrowserView(_ stickerBrowserView: MSStickerBrowserView, stickerAt index: Int) -> MSSticker { stickers[index] }
}
final class Share: SLComposeServiceViewController {
  let album = SLComposeSheetConfigurationItem()
  override func isContentValid() -> Bool { !contentText.isEmpty }
  override func configurationItems() -> [Any]! { album.title = "Album"; album.value = "Trips"; return [album] }
}

@main struct Tests {
  @MainActor static func main() {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString); try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let still = folder.appendingPathComponent("a.png"), moving = folder.appendingPathComponent("b.gif"), big = folder.appendingPathComponent("c.png"), text = folder.appendingPathComponent("d.png")
    try! UIImage(cgImage: picture(.red)).pngData()!.write(to: still); try! Data(count: 600 * 1024).write(to: big); try! Data("hello".utf8).write(to: text)
    let gif = CGImageDestinationCreateWithURL(moving as CFURL, UTType.gif.identifier as CFString, 3, nil)!
    for color in [UIColor.red, .green, .blue] { CGImageDestinationAddImage(gif, picture(color), [kCGImagePropertyGIFDictionary as String: [kCGImagePropertyGIFDelayTime as String: 0.2]] as CFDictionary) }
    check(CGImageDestinationFinalize(gif), "a GIF")
    func code(_ url: URL) -> Int? { do { _ = try MSSticker(contentsOfFileURL: url, localizedDescription: ""); return nil } catch { return (error as NSError).code } }
    same(code(still), nil, "a PNG is a sticker"); same(code(folder.appendingPathComponent("none.png")), MSMessageErrorCode.fileNotFound.rawValue, "a file that isn't there")
    same(code(big), MSMessageErrorCode.stickerFileImproperFileSize.rawValue, "a file that is too large"); same(code(text), MSMessageErrorCode.stickerFileImproperFileFormat.rawValue, "a file that is no picture")
    same(code(URL(string: "https://example.com/a.png")!), MSMessageErrorCode.improperFileURL.rawValue, "a web address")
    let sticker = try! MSSticker(contentsOfFileURL: still, localizedDescription: "A square"), dance = try! MSSticker(contentsOfFileURL: moving, localizedDescription: "A dance")
    let view = MSStickerView(frame: CGRect(x: 0, y: 0, width: 50, height: 50), sticker: dance)
    same((view.animationDuration * 10).rounded(), 6, "the length of the animation"); check(!view.isAnimating(), "still at first"); view.startAnimating(); check(view.isAnimating(), "then it moves"); view.stopAnimating(); check(!view.isAnimating(), "and stops")
    view.sticker = sticker; view.startAnimating(); check(!view.isAnimating(), "a still one doesn't move"); same(view.accessibilityLabel, "A square", "its description")

    let browser = Browser(stickerSize: .regular); browser.stickers = Array(repeating: sticker, count: 7); browser.view.frame = CGRect(x: 0, y: 0, width: 320, height: 300); browser.view.layoutIfNeeded(); browser.stickerBrowserView.layoutIfNeeded()
    let cells = browser.stickerBrowserView.subviews.flatMap(\.subviews).filter { $0 is MSStickerView }.map(\.frame)
    same(cells.count, 7, "seven stickers"); same(Set(cells.map(\.minX)).count, 3, "three next to each other"); same(Set(cells.map(\.minY)).count, 3, "in three rows")

    let app = App(), conversation = MSConversation(); app._begin(conversation); check(app.activeConversation === conversation, "the conversation")
    let session = MSSession(), message = MSMessage(session: session), layout = MSMessageTemplateLayout(); layout.caption = "A move"; message.layout = layout; message.summaryText = "one"; message.url = URL(string: "?move=e4")
    var answers: [Bool] = []; conversation.insert(message) { answers.append($0 == nil) }; layout.caption = "changed"
    conversation.insert(sticker) { answers.append($0 == nil) }; conversation.sendAttachment(folder.appendingPathComponent("none")) { answers.append($0 == nil) }
    let long = MSMessage(); long.url = URL(string: "?" + String(repeating: "a", count: 6000)); conversation.insert(long) { answers.append(($0 as NSError?)?.code == MSMessageErrorCode.urlExceedsMaxSize.rawValue) }
    spin { answers.count == 4 }; same(answers, [true, true, false, true], "what each insert says"); same(conversation._draft.count, 2, "waits in the text field")
    conversation._send(); same(conversation._sent.count, 2, "sent"); same(conversation._draft.count, 0, "an empty text field")
    if case .message(let sent)? = conversation._sent.first { same((sent.layout as? MSMessageTemplateLayout)?.caption, "A move", "as it was when it was inserted"); check(sent.session === session, "its session"); same(sent.senderParticipantIdentifier, conversation.localParticipantIdentifier, "its sender") } else { check(false, "a message") }
    conversation._receive(MSMessage(session: session)); app.requestPresentationStyle(.expanded); same(app.presentationStyle, .expanded, "a larger app"); app.dismiss(); check(app.activeConversation == nil, "no conversation after it")
    same(app.events, ["active", "sent one", "received", "expanded", "resign"], "what the app hears")

    let share = Share(), window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844)); window.rootViewController = share; window.makeKeyAndVisible(); share.placeholder = "Say something"; spin { false || share.view.window != nil }; share.view.layoutIfNeeded()
    func button(_ view: UIView) -> UILabel? { (view as? UILabel)?.text == "Trips" ? view as? UILabel : view.subviews.lazy.compactMap(button).first }
    check(button(share.view) != nil, "a row of the share sheet"); share.album.value = "Home"; check(button(share.view) == nil, "a row follows its value")
    share.textView.text = "Hello"; same(share.contentText, "Hello", "the text"); check(share.isContentValid(), "can be posted")
    let get = SLRequest(forServiceType: SLServiceTypeTwitter, requestMethod: .GET, url: URL(string: "https://example.com/a?x=1"), parameters: ["q": "a b+c"])!.preparedURLRequest()!
    same(get.url?.absoluteString, "https://example.com/a?x=1&q=a%20b%2Bc", "a request's address")
    let post = SLRequest(forServiceType: SLServiceTypeTwitter, requestMethod: .POST, url: URL(string: "https://example.com/a"), parameters: ["q": "1"])!; post.addMultipartData(Data("file".utf8), withName: "f", type: "text/plain", filename: "f.txt")
    let body = String(decoding: post.preparedURLRequest()!.httpBody!, as: UTF8.self); check(body.contains("filename=\"f.txt\"") && body.contains("name=\"q\""), "a request with a file")
    check(!SLComposeViewController.isAvailable(forServiceType: SLServiceTypeTwitter), "no service"); finish("Messages and Social")
  }
}
