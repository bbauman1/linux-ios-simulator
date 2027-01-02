import SwiftUI

/// A card that flies from a grid to a large place, a marker that slides between names, and the newer ways to come and go.
struct MatchedPage: View {
    @Namespace private var space
    @State private var isOpen = false
    @State private var chosen = 0
    @State private var isShown = true

    var body: some View {
        ZStack(alignment: .topLeading) {
            if isOpen {
                RoundedRectangle(cornerRadius: 32).fill(.indigo)
                    .matchedGeometryEffect(id: "card", in: space)
                    .frame(width: 340, height: 240)
                    .offset(x: 16, y: 70)
            } else {
                RoundedRectangle(cornerRadius: 12).fill(.orange)
                    .matchedGeometryEffect(id: "card", in: space)
                    .frame(width: 90, height: 90)
                    .offset(x: 266, y: 220)
            }
            HStack(spacing: 24) {
                ForEach(0..<3) { index in
                    Text(["One", "Second", "Third one"][index])
                        .font(.system(size: 17))
                        .padding(.vertical, 8)
                        .overlay(alignment: .bottom) {
                            if chosen == index { Rectangle().fill(.red).frame(height: 3).matchedGeometryEffect(id: "marker", in: space) }
                        }
                }
            }
            .offset(x: 16, y: 340)
            Coming(name: "blur", color: .blue, isShown: isShown, transition: AnyTransition(.blurReplace)).offset(x: 16, y: 420)
            Coming(name: "blur up", color: .green, isShown: isShown, transition: AnyTransition(.blurReplace(.upUp))).offset(x: 104, y: 420)
            Coming(name: "push", color: .pink, isShown: isShown, transition: .push(from: .leading)).offset(x: 192, y: 420)
            Coming(name: "uneven", color: .purple, isShown: isShown, transition: .asymmetric(insertion: .move(edge: .bottom), removal: .scale)).offset(x: 280, y: 420)
            PageButton(title: "Card", id: "card") { withAnimation(.spring(duration: 0.6, bounce: 0.2)) { isOpen.toggle() } }.offset(x: 16, y: 640)
            PageButton(title: "Marker", id: "marker") { withAnimation(.easeInOut(duration: 0.5)) { chosen = (chosen + 2) % 3 } }.offset(x: 126, y: 640)
            PageButton(title: "Tiles", id: "tiles") { withAnimation(.easeInOut(duration: 0.8)) { isShown.toggle() } }.offset(x: 236, y: 640)
        }
    }
}

private struct Coming: View {
    let name: String
    let color: Color
    let isShown: Bool
    let transition: AnyTransition

    var body: some View {
        VStack(spacing: 40) {
            ZStack {
                if isShown { Text(name).font(.system(size: 15)).foregroundStyle(.white).frame(width: 72, height: 72).background(color).transition(transition) }
            }
            .frame(width: 72, height: 72)
            Text(name).font(.system(size: 13)).frame(height: 16)
        }
    }
}
