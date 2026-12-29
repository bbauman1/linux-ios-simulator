import Foundation
@_implementationOnly import SimRender
@_spi(Host) import SwiftUI

/// SwiftUI views inside something that already has a window, such as a UIKit view. The owner gives the time, sends touches to
/// `host`, and calls `draw` from its own drawing. `host.onNeedsUpdate` says when that is needed again; while `isAnimating`,
/// every frame needs it.
@_spi(Host) @MainActor public final class EmbeddedHost {
    public let host: ViewHost
    private let text: RenderTextEngine, scale: CGFloat, assetFolder: URL?
    private var assets: AssetCatalog, drawing: Drawing
    private let animator = Animator()
    /// `assetFolder` is the app's `.xcassets` folder. Left out, it is the one in `SIM_ASSETS`.
    public init(size: CGSize, safeAreaInsets: EdgeInsets = EdgeInsets(), scale: CGFloat, isDark: Bool, assetFolder: URL? = nil, rootView: some View) {
        let folder = assetFolder ?? ProcessInfo.processInfo.environment["SIM_ASSETS"].map { URL(fileURLWithPath: $0) }
        let text = RenderTextEngine(scale: scale), assets = AssetCatalog(folder: folder, scale: scale, isDark: isDark), box = AssetBox(assets)
        (self.text, self.scale, self.assetFolder, self.assets, self.box) = (text, scale, folder, assets, box)
        drawing = Drawing(text: text, assets: assets)
        SwiftUI.Color.lookUp = { [box] name, isDark in MainActor.assumeIsolated { box.assets.color(name, isDark: isDark) } }
        host = ViewHost(size: size, safeAreaInsets: safeAreaInsets, textEngine: text, environment: launchValues(isDark: isDark), imageSize: { [box] in box.assets.size($0) },
                        symbolMetrics: { [scale] in Symbols.metrics($0, scale: scale) }, hasSymbol: Symbols.exists, rootView: rootView)
        host.playsAnimatedValues = true
    }
    private let box: AssetBox
    private final class AssetBox { var assets: AssetCatalog; init(_ assets: AssetCatalog) { self.assets = assets } }

    public func setAppearance(isDark: Bool) {
        assets = AssetCatalog(folder: assetFolder, scale: scale, isDark: isDark)
        box.assets = assets
        drawing = Drawing(text: text, assets: assets)
        host.updateEnvironment { $0.colorScheme = isDark ? .dark : .light }
    }
    public var isAnimating: Bool { animator.isAnimating || host.isAdvancing }
    /// Draws the views as they look at `time` into a simrender context, with their top left corner at `origin`. The time is
    /// in seconds on the clock that touches use.
    public func draw(in context: OpaquePointer, at origin: CGPoint = .zero, time: Double) {
        host.advance(to: time)
        if host.needsUpdate || !hasDrawn {
            hasDrawn = true
            let tree = host.render(at: time)
            animator.update(tree, animation: host.animation, at: time)
        }
        sr_context_save(context)
        sr_context_translate(context, Double(origin.x), Double(origin.y))
        drawing.draw(animator.frame(at: time), in: context)
        sr_context_restore(context)
    }
    private var hasDrawn = false
}
