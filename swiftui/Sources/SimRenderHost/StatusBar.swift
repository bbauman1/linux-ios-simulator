import Foundation
@_implementationOnly import SimRender
@_implementationOnly import SimStatusBar
@_spi(Host) import SwiftUI

/// The time, signal and battery, and the bar for swiping home, over an app that has the whole screen.
@MainActor final class StatusBar {
    private let width: CGFloat, height: CGFloat, safeTop: CGFloat, safeBottom: CGFloat, version: Int, fits: Bool
    /// Which contents are light, a SimBarLook.
    private var look: Int32
    private var isHomeLight: Bool
    private var wish = StatusBarWish()
    private let name = ProcessInfo.processInfo.environment["SIM_LABEL"] ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ""
    /// Whether Info.plist names all four orientations, or none. Only such an app can be beside others on an iPad.
    private let turnsAllWays: Bool = {
        let info = Bundle.main.infoDictionary ?? [:], key = "UISupportedInterfaceOrientations"
        return ((info[key + "~ipad"] ?? info[key]) as? [String]).map { Set($0).count == 4 } ?? true
    }()
    /// The contents as they were drawn first, since working out their shapes takes longer than the layout of most frames.
    private var recorded: (picture: OpaquePointer, look: Int32)?
    /// iOS 27: whether the window has buttons of its own in place of a status bar, because it is narrower than the iPad's screen.
    private let hasWindowButtons: Bool
    var isDark: Bool
    /// A folding iPhone's bar at the side, with the time and the signals at its top.
    private let side: DeviceFold?
    init(size: CGSize, insets: EdgeInsets, version: Int, isDark: Bool, hasWindowButtons: Bool = false, fold: DeviceFold? = nil) {
        (self.isDark, self.hasWindowButtons) = (isDark, hasWindowButtons)
        side = fold.flatMap { $0.hasVerticalBar ? $0 : nil }
        (width, height, safeTop, safeBottom, self.version, look, isHomeLight) = (size.width, size.height, insets.top, insets.bottom, version, isDark ? 3 : 0, isDark)
        // A phone on its side has no status bar.
        fits = safeTop > 0 && !hasWindowButtons && (side != nil || size.height > size.width || insets.top > 20)  // an iPad's is 24 or 32
    }
    /// Whether a frame has decided already.
    private var hasLooked = false
    func update(_ new: StatusBarWish) {
        wish = new
        if let scheme = new.scheme { look = scheme == .dark ? 3 : 0 }
    }
    func draw(in context: OpaquePointer) {
        if fits, !wish.isHidden {
            if recorded?.look != look { record() }
            if let recorded { sr_context_draw_picture(context, recorded.picture) }
        }
        sim_island_draw(context, Double(width), Double(height), Double(safeTop))
        if hasWindowButtons { sim_window_buttons_draw(context, isDark) }
        if !wish.hidesHomeIndicator { sim_home_indicator_draw(context, Double(width), Double(height), Double(safeBottom), Int32(version), isHomeLight) }
    }
    private func record() {
        if let recorded { sr_release(UnsafeMutableRawPointer(recorded.picture)) }
        recorded = nil
        guard let context = sr_context_create_recording(SrSize(width: Double(width), height: side == nil ? Double(safeTop) : Double(height))) else { return }
        defer { sr_release(UnsafeMutableRawPointer(context)) }
        if let side { sim_status_side_draw(context, Double(width), Double(height), !side.isOpen, look == 3) } else {
            sim_status_bar_draw(context, Double(width), Double(safeTop), Int32(version), look | (turnsAllWays ? 4 : 0), name)
        }
        if let picture = sr_context_finish_recording(context) { recorded = (picture, look) }
    }
    isolated deinit { if let recorded { sr_release(UnsafeMutableRawPointer(recorded.picture)) } }
    /// Looks at a finished frame. True if it needs drawing again, because the contents don't stand out from the page.
    func changes(with pixels: UnsafeRawPointer, bytesPerRow: Int, scale: CGFloat) -> Bool {
        var changes = false
        if safeBottom > 0, version < 27, !wish.hidesHomeIndicator {
            let new = sim_home_indicator_wants_light(pixels, Int64(bytesPerRow), Double(scale), Double(width), Double(height), isHomeLight)
            changes = new != isHomeLight
            isHomeLight = new
        }
        guard fits, !wish.isHidden, wish.scheme == nil else { return changes }
        let new = side.map { sim_status_side_wants_light(pixels, Int64(bytesPerRow), Double(scale), Double(width), Double(height), !$0.isOpen, hasLooked ? look == 3 : isDark) ? 3 : 0 }
            ?? sim_status_bar_wants_light(pixels, Int64(bytesPerRow), Double(scale), Double(width), Double(safeTop), Int32(version), hasLooked ? look : isDark ? -2 : -1)
        defer { (look, hasLooked) = (new, true) }
        return changes || new != look
    }
}
