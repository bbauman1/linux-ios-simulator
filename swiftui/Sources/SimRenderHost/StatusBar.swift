import Foundation
@_implementationOnly import SimRender
@_implementationOnly import SimStatusBar
@_spi(Host) import SwiftUI

/// The time, signal and battery, and the bar for swiping home, over an app that has the whole screen.
@MainActor final class StatusBar {
    private let width: CGFloat, height: CGFloat, safeTop: CGFloat, safeBottom: CGFloat, version: Int, fits: Bool
    /// Whether the contents are light.
    private var isLight: Bool, isHomeLight: Bool
    private var wish = StatusBarWish()
    private let name = ProcessInfo.processInfo.environment["SIM_LABEL"] ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ""
    init(size: CGSize, insets: EdgeInsets, version: Int, isDark: Bool) {
        (width, height, safeTop, safeBottom, self.version, isLight, isHomeLight) = (size.width, size.height, insets.top, insets.bottom, version, isDark, isDark)
        // A phone on its side has no status bar.
        fits = safeTop > 0 && (size.height > size.width || min(size.width, size.height) >= 700)
    }
    func update(_ new: StatusBarWish) {
        wish = new
        if let scheme = new.scheme { isLight = scheme == .dark }
    }
    func draw(in context: OpaquePointer) {
        if fits, !wish.isHidden { sim_status_bar_draw(context, Double(width), Double(safeTop), Int32(version), isLight, name) }
        if !wish.hidesHomeIndicator { sim_home_indicator_draw(context, Double(width), Double(height), Double(safeBottom), Int32(version), isHomeLight) }
    }
    /// Looks at a finished frame. True if it needs drawing again, because the contents don't stand out from the page.
    func changes(with pixels: UnsafeRawPointer, bytesPerRow: Int, scale: CGFloat) -> Bool {
        var changes = false
        if safeBottom > 0, version < 27, !wish.hidesHomeIndicator {
            let new = sim_home_indicator_wants_light(pixels, Int64(bytesPerRow), Double(scale), Double(width), Double(height), isHomeLight)
            changes = new != isHomeLight
            isHomeLight = new
        }
        guard fits, !wish.isHidden, wish.scheme == nil else { return changes }
        let new = sim_status_bar_wants_light(pixels, Int64(bytesPerRow), Double(scale), Double(width), Double(safeTop), isLight)
        defer { isLight = new }
        return changes || new != isLight
    }
}
