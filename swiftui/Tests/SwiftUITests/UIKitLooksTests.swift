import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

/// Colors set with `UITabBar.appearance()` and the like reach SwiftUI's own bars and controls.
@MainActor @Suite struct UIKitLooksTests {
    private func colors(_ node: RenderNode, _ y: CGFloat = 0) -> [(y: CGFloat, height: CGFloat, color: Color.Resolved)] {
        var all: [(y: CGFloat, height: CGFloat, color: Color.Resolved)] = []
        if case .shape(_, .color(let c), _) = node.content { all.append((y + node.frame.minY, node.frame.height, c)) }
        return all + node.children.flatMap { colors($0, y + node.frame.minY) }
    }
    private func has(_ h: ViewHost, _ color: Color, at y: ClosedRange<CGFloat>) -> Bool {
        let wanted = color.resolve(in: EnvironmentValues())
        return colors(h.render()).contains { y.contains($0.y) && $0.color == wanted }
    }
    private func tabs(_ change: (inout UIKitLooks) -> Void) -> ViewHost {
        var looks = UIKitLooks()
        change(&looks)
        return phone(TabView { NavigationStack { Text("Page").navigationTitle("Title").navigationBarTitleDisplayMode(.inline) }.tabItem { Label("One", systemImage: "star") } }.environment(\.uikitLooks, looks))
    }
    @Test func bars() {
        let plain = tabs { _ in }
        #expect(!has(plain, .mint, at: 0...900) && !has(plain, .brown, at: 0...900))
        // With nothing below the bar it shows the look for that, if there is one.
        #expect(!has(tabs { $0.tabBar.fill = .mint }, .mint, at: 0...900))
        #expect(has(tabs { $0.tabBarAtEdge = .init(fill: .mint) }, .mint, at: 700...800))
        #expect(has(tabs { $0.navigationBarAtEdge = .init(fill: .brown) }, .brown, at: 0...60))
    }
    @Test func controls() {
        var looks = UIKitLooks()
        (looks.segmentFill, looks.segmentsFill, looks.currentPageDot, looks.pageDot) = (.mint, .brown, .indigo, .cyan)
        (looks.segmentTitle, looks.selectedSegmentTitle) = (.red, .white)
        let h = phone(VStack {
            Picker("Kind", selection: .constant(1)) { Text("A").tag(1); Text("B").tag(2) }.pickerStyle(.segmented)
            TabView { Text("1"); Text("2") }.tabViewStyle(.page)
        }.environment(\.uikitLooks, looks))
        for color in [Color.mint, .brown, .indigo, .cyan] { #expect(has(h, color, at: 0...900), "\(color)") }
        var titles: [String: Color.Resolved] = [:]
        func walk(_ node: RenderNode) {
            if case .text(let text) = node.content { for run in text.runs { if case .color(let c) = run.paint { titles[run.string] = c } } }
            if node.opacity > 0 { node.children.forEach(walk) }
        }
        walk(h.render())
        let env = EnvironmentValues()
        #expect(titles["A"] == Color.white.resolve(in: env) && titles["B"] == Color.red.resolve(in: env))
    }
}
