import CoreFoundation
import CoreGraphics
import Foundation

// What a person chose under Settings > Accessibility > Subtitles & Captioning. SIM_CAPTIONS=on|off|automatic says whether to show captions, and
// SIM_CAPTION_STYLE names one of the styles below, or describes one: "size=2,color=FFFF00,background=000000,opacity=0.5,font=casual,edge=dropShadow".
// What an app changes is kept in its Library folder.

private struct Style {
  var size = 1.0, color = "FFFFFF", background = "000000", opacity = 0.0, window = "000000", windowOpacity = 0.0, corners = 0.0, font = MACaptionAppearanceFontStyle.default, edge = MACaptionAppearanceTextEdgeStyle.none
  /// Settings that a person made win over what a film says about its captions. Without them the film decides.
  var isOwn = false
  static let all: [(id: String, name: String, style: Style)] = [
    ("transparent", "Transparent Background", Style(opacity: 0.5)), ("large", "Large Text", Style(size: 1.5, opacity: 0.5, isOwn: true)), ("classic", "Classic", Style(opacity: 1, font: .monospacedWithoutSerif, isOwn: true)), ("outline", "Outline Text", Style(edge: .uniform, isOwn: true)),
  ]
  static let fonts: [String: MACaptionAppearanceFontStyle] = ["default": .default, "monospacedWithSerif": .monospacedWithSerif, "proportionalWithSerif": .proportionalWithSerif, "monospacedWithoutSerif": .monospacedWithoutSerif, "proportionalWithoutSerif": .proportionalWithoutSerif, "casual": .casual, "cursive": .cursive, "smallCapital": .smallCapital]
  static let edges: [String: MACaptionAppearanceTextEdgeStyle] = ["none": .none, "raised": .raised, "depressed": .depressed, "uniform": .uniform, "dropShadow": .dropShadow]
  init(size: Double = 1, opacity: Double = 0, font: MACaptionAppearanceFontStyle = .default, edge: MACaptionAppearanceTextEdgeStyle = .none, isOwn: Bool = false) { self.size = size; self.opacity = opacity; self.font = font; self.edge = edge; self.isOwn = isOwn }
  init(_ text: String) {
    isOwn = true
    for one in text.split(separator: ",") {
      let parts = one.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }; guard parts.count == 2 else { continue }; let v = parts[1]
      switch parts[0] { case "size": size = Double(v) ?? 1; case "color": color = v; case "background": background = v; case "opacity": opacity = Double(v) ?? 0; case "window": window = v; case "windowOpacity": windowOpacity = Double(v) ?? 0; case "corners": corners = Double(v) ?? 0; case "font": font = Self.fonts[v] ?? .default; case "edge": edge = Self.edges[v] ?? .none; default: break }
    }
  }
}
private final class Choices: @unchecked Sendable {
  static let shared = Choices()
  private let lock = NSRecursiveLock(), file = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Preferences/captions.json"), given = ProcessInfo.processInfo.environment["SIM_CAPTION_STYLE"]
  private struct Saved: Codable { var display: Int?, languages: [String]?, profile: String? }
  private var saved: Saved, borrowed: String?
  private init() { saved = (try? JSONDecoder().decode(Saved.self, from: Data(contentsOf: file))) ?? Saved() }
  private func keep() { try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true); try? JSONEncoder().encode(saved).write(to: file); NotificationCenter.default.post(name: Notification.Name("\(kMACaptionAppearanceSettingsChangedNotification)"), object: nil) }
  var display: MACaptionAppearanceDisplayType {
    get { lock.withLock { if let kept = saved.display.flatMap({ MACaptionAppearanceDisplayType(rawValue: CFIndex($0)) }) { return kept }; switch ProcessInfo.processInfo.environment["SIM_CAPTIONS"] { case "on": return .alwaysOn; case "off": return .forcedOnly; default: return .automatic } } }
    set { lock.withLock { saved.display = Int(newValue.rawValue) }; keep() }
  }
  var languages: [String] { lock.withLock { saved.languages ?? [] } }
  func add(_ language: String) { lock.withLock { saved.languages = [language] + languages.filter { $0 != language } }; keep() }
  var profile: String { lock.withLock { borrowed ?? saved.profile ?? (given.map { given in Style.all.first { $0.id == given || $0.name == given }?.id ?? "own" } ?? "transparent") } }
  func choose(_ id: String) { guard profiles.contains(id) else { return }; lock.withLock { saved.profile = id }; keep() }
  func borrow(_ id: String, _ work: () -> Void) { lock.withLock { let old = borrowed; borrowed = id; work(); borrowed = old } }
  var profiles: [String] { Style.all.map(\.id) + (given.map { $0.contains("=") } == true ? ["own"] : []) }
  func style(_ domain: MACaptionAppearanceDomain) -> Style { domain == .default ? Style.all[0].style : profile == "own" ? Style(given ?? "") : Style.all.first { $0.id == profile }?.style ?? Style.all[0].style }
}
private func answer<T>(_ domain: MACaptionAppearanceDomain, _ behavior: UnsafeMutablePointer<MACaptionAppearanceBehavior>?, _ value: (Style) -> T) -> T { let style = Choices.shared.style(domain); behavior?.pointee = style.isOwn ? .useValue : .useContentIfAvailable; return value(style) }
private func color(_ hex: String) -> Unmanaged<CGColor> { let v = UInt32(hex, radix: 16) ?? 0; return .passRetained(CGColor(red: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)) }

public func MACaptionAppearanceGetDisplayType(_ domain: MACaptionAppearanceDomain) -> MACaptionAppearanceDisplayType { domain == .default ? .automatic : Choices.shared.display }
public func MACaptionAppearanceSetDisplayType(_ domain: MACaptionAppearanceDomain, _ displayType: MACaptionAppearanceDisplayType) { if domain != .default { Choices.shared.display = displayType } }
public func MACaptionAppearanceAddSelectedLanguage(_ domain: MACaptionAppearanceDomain, _ language: CFString) -> Bool { guard domain != .default, !"\(language)".isEmpty else { return false }; Choices.shared.add("\(language)"); return true }
/// The language added last comes first.
public func MACaptionAppearanceCopySelectedLanguages(_ domain: MACaptionAppearanceDomain) -> Unmanaged<CFArray> { .passRetained(NSArray(array: domain == .default ? [] : Choices.shared.languages)) }
public func MACaptionAppearanceCopyPreferredCaptioningMediaCharacteristics(_ domain: MACaptionAppearanceDomain) -> Unmanaged<CFArray> { .passRetained(NSArray(array: MACaptionAppearanceGetDisplayType(domain) == .alwaysOn ? ["public.accessibility.transcribes-spoken-dialog", "public.accessibility.describes-music-and-sound"] : [])) }
public func MACaptionAppearanceCopyForegroundColor(_ domain: MACaptionAppearanceDomain, _ behavior: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> Unmanaged<CGColor> { color(answer(domain, behavior, \.color)) }
public func MACaptionAppearanceCopyBackgroundColor(_ domain: MACaptionAppearanceDomain, _ behavior: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> Unmanaged<CGColor> { color(answer(domain, behavior, \.background)) }
public func MACaptionAppearanceCopyWindowColor(_ domain: MACaptionAppearanceDomain, _ behavior: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> Unmanaged<CGColor> { color(answer(domain, behavior, \.window)) }
public func MACaptionAppearanceGetForegroundOpacity(_ domain: MACaptionAppearanceDomain, _ behavior: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> CGFloat { answer(domain, behavior) { _ in 1 } }
public func MACaptionAppearanceGetBackgroundOpacity(_ domain: MACaptionAppearanceDomain, _ behavior: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> CGFloat { answer(domain, behavior) { CGFloat($0.opacity) } }
public func MACaptionAppearanceGetWindowOpacity(_ domain: MACaptionAppearanceDomain, _ behavior: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> CGFloat { answer(domain, behavior) { CGFloat($0.windowOpacity) } }
public func MACaptionAppearanceGetWindowRoundedCornerRadius(_ domain: MACaptionAppearanceDomain, _ behavior: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> CGFloat { answer(domain, behavior) { CGFloat($0.corners) } }
public func MACaptionAppearanceGetRelativeCharacterSize(_ domain: MACaptionAppearanceDomain, _ behavior: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> CGFloat { answer(domain, behavior) { CGFloat($0.size) } }
public func MACaptionAppearanceGetTextEdgeStyle(_ domain: MACaptionAppearanceDomain, _ behavior: UnsafeMutablePointer<MACaptionAppearanceBehavior>?) -> MACaptionAppearanceTextEdgeStyle { answer(domain, behavior, \.edge) }
public func MACaptionAppearanceIsCustomized(_ domain: MACaptionAppearanceDomain) -> Bool { Choices.shared.style(domain).isOwn }
public func MACaptionAppearanceCopyProfileIDs() -> CFArray { NSArray(array: Choices.shared.profiles) }
public func MACaptionAppearanceCopyActiveProfileID() -> CFString { Choices.shared.profile as NSString }
public func MACaptionAppearanceSetActiveProfileID(_ profileID: CFString) { Choices.shared.choose("\(profileID)") }
public func MACaptionAppearanceCopyProfileName(_ profileID: CFString) -> CFString { (Style.all.first { $0.id == "\(profileID)" }?.name ?? "Custom") as NSString }
/// While `block` runs, all functions answer as if that style were chosen.
public func MACaptionAppearanceExecuteBlockForProfileID(_ profileID: CFString, _ block: () -> Void) { Choices.shared.borrow("\(profileID)", block) }
public func MAAudibleMediaCopyPreferredCharacteristics() -> Unmanaged<CFArray> { .passRetained(NSArray(array: ProcessInfo.processInfo.environment["SIM_AUDIO_DESCRIPTIONS"] == "1" ? ["public.accessibility.describes-video"] : [])) }
