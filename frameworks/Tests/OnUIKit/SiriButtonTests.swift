import IntentsUI

@MainActor final class Page: UIViewController, INUIAddVoiceShortcutButtonDelegate, INUIAddVoiceShortcutViewControllerDelegate {
  var sheet: UIViewController?, added: INVoiceShortcut?
  func present(_ controller: INUIAddVoiceShortcutViewController, for button: INUIAddVoiceShortcutButton) { controller.delegate = self; sheet = controller }
  func present(_ controller: INUIEditVoiceShortcutViewController, for button: INUIAddVoiceShortcutButton) { sheet = controller }
  func addVoiceShortcutViewController(_ controller: INUIAddVoiceShortcutViewController, didFinishWith voiceShortcut: INVoiceShortcut?, error: (any Error)?) { added = voiceShortcut }
  func addVoiceShortcutViewControllerDidCancel(_ controller: INUIAddVoiceShortcutViewController) {}
}
func buttons(_ view: UIView) -> [UIButton] { view.subviews.flatMap { ($0 as? UIButton).map { [$0] } ?? buttons($0) } }

@main struct Main {
  @MainActor static func main() async throws {
    let page = Page(), activity = NSUserActivity(activityType: "com.example.order"); activity.title = "Order"; activity.suggestedInvocationPhrase = "Order coffee"
    let button = INUIAddVoiceShortcutButton(style: .black); button.delegate = page; button.shortcut = INShortcut(userActivity: activity)
    same(button.title(for: .normal), "Add to Siri", "a new shortcut"); button.sendActions(for: .touchUpInside)
    let sheet = page.sheet as? INUIAddVoiceShortcutViewController; check(sheet != nil, "the button hands over its sheet"); sheet?.loadViewIfNeeded()
    buttons(sheet!.view).first { $0.title(for: .normal) == "Add to Siri" }?.sendActions(for: .touchUpInside)
    same(page.added?.invocationPhrase, "Order coffee", "added with the suggested phrase")
    let again = INUIAddVoiceShortcutButton(style: .automatic); again.delegate = page; again.shortcut = INShortcut(userActivity: activity)
    for _ in 0..<50 where again.title(for: .normal) != "Added to Siri" { try await Task.sleep(for: .milliseconds(20)) }
    same(again.title(for: .normal), "Added to Siri", "the next button knows"); again.sendActions(for: .touchUpInside); check(page.sheet is INUIEditVoiceShortcutViewController, "and edits it")

    let picture = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 3)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 4, height: 3)) }
    let back: CGSize? = await withCheckedContinuation { done in INImage(uiImage: picture).fetchUIImage { image in done.resume(returning: image?.size) } }
    check(back.map { $0.width / $0.height == 4.0 / 3 } ?? false, "a picture comes back"); let star: Bool = await withCheckedContinuation { done in INImage.systemImageNamed("star").fetchUIImage { image in done.resume(returning: image != nil) } }; check(star, "a symbol")
    finish("Siri button")
  }
}
