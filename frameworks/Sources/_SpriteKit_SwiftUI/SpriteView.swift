@_exported import SpriteKit
@_exported import SwiftUI
import _SwiftUI_UIKit

/// Shows a scene in SwiftUI.
@preconcurrency @MainActor public struct SpriteView: View {
  public struct Options: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let shouldCullNonVisibleNodes = Options(rawValue: 1), allowsTransparency = Options(rawValue: 2), ignoresSiblingOrder = Options(rawValue: 4)
  }
  public struct DebugOptions: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let showsFPS = DebugOptions(rawValue: 1), showsNodeCount = DebugOptions(rawValue: 2), showsDrawCount = DebugOptions(rawValue: 4)
    public static let showsQuadCount = DebugOptions(rawValue: 8), showsPhysics = DebugOptions(rawValue: 16), showsFields = DebugOptions(rawValue: 32)
  }
  let scene: SKScene, transition: SKTransition?, isPaused: Bool, frames: Int, options: Options, debug: DebugOptions, shouldRender: (TimeInterval) -> Bool
  public init(scene: SKScene, transition: SKTransition? = nil, isPaused: Bool = false, preferredFramesPerSecond: Int = 60, options: Options = [.shouldCullNonVisibleNodes], debugOptions: DebugOptions = [], shouldRender: @escaping (TimeInterval) -> Bool = { _ in true }) {
    (self.scene, self.transition, self.isPaused, frames, self.options, debug, self.shouldRender) = (scene, transition, isPaused, preferredFramesPerSecond, options, debugOptions, shouldRender)
  }
  public init(scene: SKScene, transition: SKTransition? = nil, isPaused: Bool = false, preferredFramesPerSecond: Int = 60, options: Options = [.shouldCullNonVisibleNodes], shouldRender: @escaping (TimeInterval) -> Bool) {
    self.init(scene: scene, transition: transition, isPaused: isPaused, preferredFramesPerSecond: preferredFramesPerSecond, options: options, debugOptions: [], shouldRender: shouldRender)
  }
  public var body: some View { Page(settings: self) }
}
private final class Asker: NSObject, SKViewDelegate {
  var ask: (TimeInterval) -> Bool = { _ in true }
  func view(_ view: SKView, shouldRenderAtTime time: TimeInterval) -> Bool { ask(time) }
}
/// Shows its scene once it has a size, because scenes measure the view in didMove(to:).
private final class Stage: SKView {
  private var waiting: (scene: SKScene, transition: SKTransition?)?
  func show(_ scene: SKScene, _ transition: SKTransition?) {
    waiting = (scene, transition)
    showNext()
  }
  private func showNext() {
    guard let (scene, transition) = waiting, bounds.width > 0, bounds.height > 0 else { return }
    waiting = nil
    guard scene !== self.scene else { return }
    if let transition, self.scene != nil { presentScene(scene, transition: transition) } else { presentScene(scene) }
  }
  override func layoutSubviews() { super.layoutSubviews(); showNext() }
  func clear() { waiting = nil; presentScene(nil) }
}
private struct Page: UIViewRepresentable {
  let settings: SpriteView
  func makeCoordinator() -> Asker { Asker() }
  func makeUIView(context: Context) -> Stage {
    let view = Stage()
    view.delegate = context.coordinator
    return view
  }
  func updateUIView(_ view: Stage, context: Context) {
    context.coordinator.ask = settings.shouldRender
    view.isPaused = settings.isPaused; view.preferredFramesPerSecond = settings.frames
    view.allowsTransparency = settings.options.contains(.allowsTransparency); view.ignoresSiblingOrder = settings.options.contains(.ignoresSiblingOrder)
    let debug = settings.debug
    view.showsFPS = debug.contains(.showsFPS); view.showsNodeCount = debug.contains(.showsNodeCount); view.showsDrawCount = debug.contains(.showsDrawCount)
    view.showsQuadCount = debug.contains(.showsQuadCount); view.showsPhysics = debug.contains(.showsPhysics); view.showsFields = debug.contains(.showsFields)
    view.show(settings.scene, settings.transition)
  }
  static func dismantleUIView(_ view: Stage, coordinator: Asker) { view.clear() }
}
