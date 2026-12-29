import SwiftUI

/// Views that fade, scale, slide and turn in and out, a card that grows in place, and a rolling number.
struct TransitionsPage: View {
    @State private var isShown = true
    @State private var isExpanded = false
    @State private var count = 1

    var body: some View {
        ZStack(alignment: .topLeading) {
            Tile(name: "fade", color: .blue, isShown: isShown, transition: .opacity).offset(x: 16, y: 80)
            Tile(name: "scale", color: .green, isShown: isShown, transition: .scale(scale: 0.01)).offset(x: 104, y: 80)
            Tile(name: "slide", color: .orange, isShown: isShown, transition: .offset(y: 80).combined(with: .opacity)).offset(x: 192, y: 80)
            Tile(name: "turn", color: .purple, isShown: isShown, transition: .modifier(active: Turn(degrees: 90), identity: Turn(degrees: 0)))
                .offset(x: 280, y: 80)
            PageButton(title: "Toggle", id: "toggle") {
                withAnimation(.easeInOut(duration: 0.6)) { isShown.toggle() }
            }
            .offset(x: 16, y: 210)

            RoundedRectangle(cornerRadius: isExpanded ? 40 : 16)
                .fill(.indigo)
                .frame(width: isExpanded ? 336 : 100, height: isExpanded ? 300 : 100)
                .offset(x: 16, y: 330)
            PageButton(title: "Expand", id: "expand") {
                withAnimation(.spring(duration: 0.6, bounce: 0.2)) { isExpanded.toggle() }
            }
            .offset(x: 16, y: 270)

            Text(count, format: .number)
                .font(.system(size: 48, weight: .bold).monospacedDigit())
                .contentTransition(.numericText(value: Double(count)))
                .accessibilityIdentifier("number")
                .frame(height: 60)
                .offset(x: 16, y: 660)
            PageButton(title: "Count", id: "count") {
                withAnimation(.default) { count += 1 }
            }
            .offset(x: 16, y: 730)
        }
    }
}

struct Tile: View {
    let name: String
    let color: Color
    let isShown: Bool
    let transition: AnyTransition

    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                if isShown {
                    RoundedRectangle(cornerRadius: 12).fill(color).transition(transition)
                }
            }
            .frame(width: 72, height: 72)
            Text(name).font(.system(size: 15)).frame(height: 20).accessibilityIdentifier("tile-\(name)")
        }
    }
}

struct Turn: ViewModifier {
    let degrees: Double

    func body(content: Content) -> some View {
        content.rotationEffect(.degrees(degrees)).opacity(degrees == 0 ? 1 : 0)
    }
}

struct PageButton: View {
    let title: String
    let id: String
    let action: () -> Void

    var body: some View {
        Button(action: action) { Text(title).frame(width: 86, height: 30) }
            .buttonStyle(.bordered)
            .accessibilityIdentifier(id)
    }
}
