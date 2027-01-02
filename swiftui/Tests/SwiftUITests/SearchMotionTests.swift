import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

private struct Songs: View {
    @State private var text = ""
    var body: some View {
        NavigationStack { List { Text("Song 1") }.listStyle(.plain).navigationTitle("Music").searchable(text: $text, prompt: "Songs") }
    }
}
/// Where a text is drawn, and how visible it is.
@MainActor private func place(_ node: RenderNode, _ text: String, _ at: CGPoint = .zero) -> (origin: CGPoint, opacity: Double)? {
    let at = CGPoint(x: at.x + node.frame.minX, y: at.y + node.frame.minY)
    if case .text(let drawn) = node.content, "\(drawn)".contains(text) { return (at, node.opacity) }
    for child in node.children { if let found = place(child, text, at) { return (found.origin, found.opacity * node.opacity) } }
    return nil
}
@Suite @MainActor struct SearchMotionTests {
    /// Measured on iOS 18.0: 0.3 seconds, ease in-out. The title is gone at once, and Cancel comes in beside the field.
    @Test func searchOpensAsOnIOS() throws {
        let h = phone(Songs(), ios: 18), player = Player(h)
        player.commit(at: 0)
        #expect(h.tap(h.element(label: "Search")))
        player.commit(at: 0)
        let start = player.animator.frame(at: 0), half = player.animator.frame(at: 0.15), end = player.animator.frame(at: 0.35)
        let rows = try [start, half, end].map { try #require(place($0, "Song 1")).origin.y }
        #expect(rows[0] - rows[2] > 60 && abs((rows[0] - rows[1]) / (rows[0] - rows[2]) - 0.5) < 0.03)
        #expect((place(half, "Music")?.opacity ?? 0) < 0.01)
        let cancel = try [half, end].map { try #require(place($0, "Cancel")) }, fields = try [half, end].map { try #require(place($0, "Songs")).origin.y }
        #expect(abs(cancel[0].origin.x - cancel[1].origin.x - 32) < 2 && abs(cancel[0].opacity - 0.5) < 0.05)
        #expect(abs((cancel[0].origin.y - fields[0]) - (cancel[1].origin.y - fields[1])) < 0.5)
    }
}
private struct Arriving: View {
    @State private var isHere = false
    var body: some View {
        VStack {
            Color.clear.frame(width: 200, height: 1)
            Button("Go") { withAnimation(.linear(duration: 1)) { isHere.toggle() } }
            if isHere { Text("Guest").transition(.offset(x: 100).combined(with: .opacity.animation(.linear(duration: 0.5).delay(1)))) }
        }
    }
}
extension SearchMotionTests {
    /// The text arrives with the change, and only then starts to show. It goes the same way.
    @Test func partsOfATransitionKeepTheirAnimations() throws {
        let h = phone(Arriving(), ios: 18), player = Player(h)
        func go() { player.commit(at: 0); h.tap(h.element(label: "Go")); player.commit(at: 0) }
        func guest(_ time: Double) -> (origin: CGPoint, opacity: Double)? { place(player.animator.frame(at: time), "Guest") }
        go()
        let half = try #require(guest(0.5)), later = try #require(guest(1.25)), end = try #require(guest(2))
        #expect(abs(half.origin.x - end.origin.x - 50) < 1 && half.opacity < 0.01)
        #expect(abs(later.origin.x - end.origin.x) < 1 && abs(later.opacity - 0.5) < 0.02 && end.opacity == 1)
    }
}
private struct EditedSongs: View {
    var body: some View {
        NavigationStack {
            List { ForEach(0..<3, id: \.self) { Text("Song \($0)") }.onDelete { _ in } }.navigationTitle("Music").toolbar { EditButton() }
        }
    }
}
extension SearchMotionTests {
    /// Measured on iOS 18.0: the button changes at once, and the rows take their time.
    @Test func editTurnsIntoDoneAtOnce() throws {
        let h = phone(EditedSongs(), ios: 18), player = Player(h)
        player.commit(at: 0)
        #expect(h.tap(h.element(label: "Edit")))
        player.commit(at: 0)
        let start = player.animator.frame(at: 0.02), end = player.animator.frame(at: 1)
        let done = try [start, end].map { try #require(place($0, "Done")) }, rows = try [start, end].map { try #require(place($0, "Song 1")) }
        #expect(abs(done[0].origin.x - done[1].origin.x) < 0.1 && done[0].opacity > 0.99)
        #expect(place(start, "Edit") == nil)
        #expect(rows[1].origin.x - rows[0].origin.x > 20)
    }
}
private struct EmptySongs: View {
    var body: some View { VStack { Text("None"); List { ForEach(0..<0, id: \.self) { Text("Song \($0)") } } } }
}
extension SearchMotionTests {
    @Test func aListWithoutRowsIsAsWideAsTheScreen() throws {
        let h = phone(EmptySongs(), ios: 18)
        func width(_ e: AccessibilityElement) -> Double? { e.role == "scrollView" ? e.frame[2] : (e.children ?? []).lazy.compactMap(width).first }
        #expect(width(h.accessibilityTree()) == Double(h.size.width))
    }
}
private struct SongsBelow: View {
    let isLarge: Bool, hasHeader: Bool, isBelow: Bool
    var body: some View {
        NavigationStack {
            VStack {
                if isBelow { Text("Above") }
                List { if hasHeader { Section("Header") { Text("Song") } } else { Text("Song") } }
            }
            .navigationTitle("Music").navigationBarTitleDisplayMode(isLarge ? .large : .inline)
        }
    }
}
extension SearchMotionTests {
    /// Measured on iOS 18.0 and 27.2 (pages list-below of test app 18): the distance from the list's top to the first row.
    @Test func listsBelowOtherViewsStartAsWithoutABar() throws {
        func scroll(_ e: AccessibilityElement) -> Double? { e.role == "scrollView" ? e.frame[1] : e.children.lazy.compactMap(scroll).first }
        for (ios, large, header, distance) in [(18, true, false, 35), (18, true, true, 38.7), (18, false, false, 35), (18, false, true, 38.7), (27, true, false, 0), (27, false, false, 35)] as [(Int, Bool, Bool, Double)] {
            let h = phone(SongsBelow(isLarge: large, hasHeader: header, isBelow: true), ios: ios)
            let top = try #require(scroll(h.accessibilityTree())), row = try #require(h.element(label: "Song"))
            #expect(abs(row.frame[1] - top - distance) < 1, "\(ios) \(large) \(header)")
        }
    }
}
extension SearchMotionTests {
    /// Measured on a List (page edit-refresh of test app 18). iOS 18.0: 0.3 seconds, ease in-out. iOS 27.2: a spring with angular frequency 21.
    @Test func rowsMakeRoomForEditingAsOnIOS() throws {
        for (ios, part) in [(18, 0.5), (27, 1 - (1 + 21 * 0.15) * exp(-21 * 0.15))] {
            let h = phone(EditedSongs(), ios: ios), player = Player(h)
            player.commit(at: 0)
            let before = try #require(place(h.tree, "Song 1")).origin.x
            #expect(h.tap(h.element(label: "Edit")))
            player.commit(at: 0)
            let x = try [0.15, 2].map { try #require(place(player.animator.frame(at: $0), "Song 1")).origin.x }
            #expect(abs(x[1] - before - 40) < 0.1, "\(ios)")
            #expect(abs((x[0] - before) / (x[1] - before) - part) < 0.03, "\(ios)")
        }
    }
}
