import CarPlay
import MediaPlayer
import UIKit

@MainActor final class Car: NSObject, CPTemplateApplicationSceneDelegate, CPInterfaceControllerDelegate, CPTabBarTemplateDelegate, @preconcurrency CPNowPlayingTemplateObserver {
  var log: [String] = [], interface: CPInterfaceController?
  func templateApplicationScene(_ scene: CPTemplateApplicationScene, didConnect controller: CPInterfaceController) { interface = controller; controller.delegate = self; log.append("connected") }
  func templateApplicationScene(_ scene: CPTemplateApplicationScene, didDisconnectInterfaceController controller: CPInterfaceController) { log.append("gone") }
  func templateDidAppear(_ template: CPTemplate, animated: Bool) { log.append("shows \(type(of: template))") }
  func tabBarTemplate(_ tabs: CPTabBarTemplate, didSelect template: CPTemplate) { log.append("tab \(template.tabTitle ?? "")") }
  func nowPlayingTemplateUpNextButtonTapped(_ t: CPNowPlayingTemplate) { log.append("up next") }
  func nowPlayingTemplateAlbumArtistButtonTapped(_ t: CPNowPlayingTemplate) { log.append("artist") }
}
@MainActor func run(_ seconds: Double = 0.05) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
@MainActor func every(_ view: UIView) -> [UIView] { [view] + view.subviews.flatMap(every) }
@MainActor func words() -> [String] { every(CarScreen.shared!.view).compactMap { ($0 as? UILabel)?.text }.filter { !$0.isEmpty } }
/// Taps the button with this label, as a finger would. There is no UIApplication here to do so.
@MainActor func tap(_ label: String, line: Int = #line) {
  guard let v = every(CarScreen.shared!.view).last(where: { $0 is UIControl && $0.accessibilityLabel == label }) as? UIControl else { check(false, "no button \(label) among \(words())", line: line); return }
  _ = v.accessibilityActivate(); run()
}
@MainActor func save(_ name: String) {
  guard let folder = ProcessInfo.processInfo.environment["PICTURES"], let window = CarScreen.shared?.view.window else { return }
  window.layoutIfNeeded(); run()
  try? UIGraphicsImageRenderer(bounds: CGRect(x: 0, y: window.bounds.midY - 130, width: window.bounds.width, height: 260)).image { window.layer.render(in: $0.cgContext) }.pngData()?.write(to: URL(fileURLWithPath: "\(folder)/car-\(name).png"))
}
@MainActor func cover(_ color: UIColor) -> UIImage { UIGraphicsImageRenderer(size: CGSize(width: 110, height: 110)).image { color.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 110, height: 110)); UIColor.white.setFill(); $0.cgContext.fillEllipse(in: CGRect(x: 30, y: 30, width: 50, height: 50)) } }

@main struct CarPlayTests {
  @MainActor static func main() {
    let car = Car(); CarScreen.connect(car); same(car.log, ["connected"], "the app hears of the car"); let screen = car.interface!
    // A list in a tab bar
    var chosen: [String] = []
    let songs = (1...12).map { n in let item = CPListItem(text: "Song \(n)", detailText: "Band \(n)", image: cover([.systemRed, .systemBlue, .systemGreen][n % 3])); item.handler = { chosen.append(($0 as! CPListItem).text!); $1() }; return item }
    songs[1].isPlaying = true; songs[2].playbackProgress = 0.4; songs[3].accessoryType = .disclosureIndicator; songs[4].isEnabled = false
    let list = CPListTemplate(title: "Songs", sections: [CPListSection(items: songs, header: "Recent", sectionIndexTitle: nil)]); list.tabTitle = "Listen"; list.tabImage = UIImage(systemName: "music.note")
    let empty = CPListTemplate(title: "Downloads", sections: []); empty.tabTitle = "Downloads"; empty.tabImage = UIImage(systemName: "arrow.down.circle"); empty.emptyViewTitleVariants = ["No Downloads"]; empty.emptyViewSubtitleVariants = ["Songs you download appear here."]
    let tabs = CPTabBarTemplate(templates: [list, empty]); tabs.delegate = car
    screen.setRootTemplate(tabs, animated: false, completion: nil); run()
    check(words().contains("Song 1") && words().contains("Band 12") && words().contains("Recent"), "the list is drawn"); save("list")
    tap("Song 3"); same(chosen, ["Song 3"], "chosen"); tap("Song 5"); same(chosen.count, 1, "one that is off")
    songs[0].setText("Changed"); run(); check(words().contains("Changed"), "drawn again")
    tap("Downloads"); check(car.log.last == "tab Downloads" && words().contains("No Downloads"), "the other tab"); save("empty")
    // Grid, pushed on it, and back
    let grid = CPGridTemplate(title: "Stations", gridButtons: ["Rock", "Jazz", "News", "Talk", "Pop"].map { name in CPGridButton(titleVariants: [name], image: cover(.systemPurple)) { _ in chosen.append(name) } })
    grid.trailingNavigationBarButtons = [CPBarButton(title: "Edit") { _ in chosen.append("edit") }]
    screen.pushTemplate(grid, animated: true, completion: nil); run(); same(screen.templates.count, 2, "pushed"); tap("Jazz"); tap("Edit"); same(chosen.suffix(2), ["Jazz", "edit"], "buttons"); save("grid")
    tap("Back"); check(screen.topTemplate === tabs, "back")
    // Information, with an alert on it
    let place = CPInformationTemplate(title: "Order", layout: .twoColumn, items: [CPInformationItem(title: "Pick up", detail: "10 min"), CPInformationItem(title: "Price", detail: "$4.50"), CPInformationItem(title: "Where", detail: "12 Main Street")], actions: [CPTextButton(title: "Order", textStyle: .confirm) { _ in chosen.append("order") }, CPTextButton(title: "Cancel", textStyle: .cancel)])
    screen.pushTemplate(place, animated: true, completion: nil); run(); check(words().contains("12 Main Street"), "information"); tap("Order"); same(chosen.last, "order", "action"); save("information")
    let alert = CPAlertTemplate(titleVariants: ["Order this?"], actions: [CPAlertAction(title: "Yes", style: .default) { _ in chosen.append("yes"); screen.dismissTemplate(animated: true, completion: nil) }, CPAlertAction(title: "No", style: .cancel) { _ in }])
    screen.presentTemplate(alert, animated: true, completion: nil); run(); check(screen.presentedTemplate === alert && words().contains("Order this?"), "alert"); save("alert"); tap("Yes"); check(chosen.last == "yes" && screen.presentedTemplate == nil, "answered")
    // Playing
    screen.popToRootTemplate(animated: false, completion: nil)
    let playing = CPNowPlayingTemplate.shared; playing.add(car); playing.isUpNextButtonEnabled = true; playing.isAlbumArtistButtonEnabled = true
    playing.updateNowPlayingButtons([CPNowPlayingShuffleButton { _ in chosen.append("shuffle") }, CPNowPlayingPlaybackRateButton { _ in chosen.append("rate") }, CPNowPlayingRepeatButton { _ in }])
    MPNowPlayingInfoCenter.default().nowPlayingInfo = [MPMediaItemPropertyTitle: "Morning", MPMediaItemPropertyArtist: "The Trees", MPMediaItemPropertyPlaybackDuration: 200.0, MPNowPlayingInfoPropertyElapsedPlaybackTime: 65.0, MPNowPlayingInfoPropertyPlaybackRate: 1.0, MPMediaItemPropertyArtwork: MPMediaItemArtwork(boundsSize: CGSize(width: 110, height: 110)) { _ in cover(.systemOrange) }]
    _ = MPRemoteCommandCenter.shared().pauseCommand.addTarget { _ in chosen.append("pause"); return .success }
    screen.pushTemplate(playing, animated: true, completion: nil); run()
    check(words().contains("Morning") && words().contains("1:05") && words().contains("-2:15"), "what plays: \(words())"); save("playing")
    tap("Pause"); same(chosen.last, "pause", "the app's own command"); tap("Up Next"); same(car.log.last, "up next", "up next"); tap("The Trees"); same(car.log.last, "artist", "artist")
    CarScreen.disconnect(); check(CarScreen.shared == nil, "unplugged")
    finish("CarPlay")
  }
}
