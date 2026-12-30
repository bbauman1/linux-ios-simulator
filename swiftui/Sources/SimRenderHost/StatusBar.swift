import Foundation
@_implementationOnly import SimRender
@_implementationOnly import SimStatusBar
@_spi(Host) import SwiftUI

/// The time, signal and battery over an app that has the whole screen.
@MainActor final class StatusBar {
    private let width: CGFloat, safeTop: CGFloat, version: Int, fits: Bool
    /// Whether the contents are light.
    private var isLight: Bool
    private var wish = StatusBarWish()
    init(size: CGSize, safeTop: CGFloat, version: Int, isDark: Bool) {
        (width, self.safeTop, self.version, isLight) = (size.width, safeTop, version, isDark)
        // A phone on its side has no status bar.
        fits = safeTop > 0 && (size.height > size.width || min(size.width, size.height) >= 700)
    }
    func update(_ new: StatusBarWish) {
        wish = new
        if let scheme = new.scheme { isLight = scheme == .dark }
    }
    func draw(in context: OpaquePointer) {
        if fits, !wish.isHidden { sim_status_bar_draw(context, Double(width), Double(safeTop), Int32(version), isLight) }
    }
    /// Looks at a finished frame. True if it needs drawing again, because the contents don't stand out from the page.
    func changes(with pixels: UnsafeRawPointer, bytesPerRow: Int, scale: CGFloat) -> Bool {
        guard fits, !wish.isHidden, wish.scheme == nil else { return false }
        let new = sim_status_bar_wants_light(pixels, Int64(bytesPerRow), Double(scale), Double(width), Double(safeTop), isLight)
        defer { isLight = new }
        return new != isLight
    }
}
