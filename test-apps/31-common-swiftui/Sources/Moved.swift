import SwiftUI

private struct Shake: GeometryEffect {
    var amount: CGFloat
    var animatableData: CGFloat { get { amount } set { amount = newValue } }
    func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(CGAffineTransform(translationX: amount, y: size.height / 2)) }
}

private struct Sized: AnimatableModifier {
    var size: CGFloat
    var animatableData: CGFloat { get { size } set { size = newValue } }
    func body(content: Content) -> some View { content.font(.system(size: size)) }
}

/// Places a view reports after it was moved, and effects that depend on places.
struct MovedPage: View {
    private func place(_ name: String) -> some View {
        GeometryReader { g in
            let r = g.frame(in: .global)
            Text("\(name) \(Int(r.minX.rounded())) \(Int(r.minY.rounded())) \(Int(r.width.rounded())) \(Int(r.height.rounded()))").font(.system(size: 10)).fixedSize()
        }
        .frame(width: 130, height: 20).background(.yellow)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            place("plain")
            place("offset").offset(x: 30, y: 5)
            place("effect").modifier(Shake(amount: 40))
            place("ignored").modifier(Shake(amount: 40).ignoredByLayout())
            place("visual").visualEffect { content, g in content.offset(x: g.size.width / 2).opacity(0.5) }
            place("position").position(x: 200, y: 10).frame(height: 20)
            Text("Modifier").modifier(Sized(size: 24))
            Text("Flipped").flipsForRightToLeftLayoutDirection(true).environment(\.layoutDirection, .rightToLeft)
            HStack { Text("Right"); Image(systemName: "chevron.forward"); Text("left") }.environment(\.layoutDirection, .rightToLeft)
            Text("Padding").padding(.leading, 40).background(.mint).environment(\.layoutDirection, .rightToLeft)
            Text(LocalizedStringKey("Some **bold** and `code`"))
            Text("upper Case").textCase(.uppercase)
            Text("Tracking").tracking(4) + Text(" kerning").kerning(4) + Text(" up").baselineOffset(6)
            Text(Date(timeIntervalSince1970: 0), format: .dateTime.year().month(.wide))
        }
        .padding()
    }
}
