import SwiftUI

/// Glass that comes and goes in the ways apps write it: a row that arrives as a whole, pieces inside a clip, and two different
/// views that share one ID. Each toggle opens its own group.
struct FlowPage: View {
    @State private var isRowOpen = false
    @State private var isCardOpen = false
    @State private var isButtonRowOpen = false
    @State private var isFarOpen = false
    @Namespace private var namespace

    var body: some View {
        StripedPage {
            // A row above its toggle. Every piece is clipped to its circle, outside of the glass.
            GlassEffectContainer(spacing: 20) {
                VStack(spacing: 16) {
                    if isRowOpen {
                        HStack(spacing: 16) {
                            ForEach(["folder", "photo", "pencil"], id: \.self) { piece($0).glassEffectID($0, in: namespace) }
                        }
                    }
                    Button { withAnimation { isRowOpen.toggle() } } label: { piece(isRowOpen ? "xmark" : "plus") }
                        .buttonStyle(.plain)
                        .glassEffectID("row", in: namespace)
                        .accessibilityIdentifier("row")
                }
            }
            .frame(width: 240, height: 150, alignment: .bottom)
            .offset(x: 81, y: 70)

            // A round button that turns into a card. Both have the same ID.
            GlassEffectContainer(spacing: 20) {
                if isCardOpen {
                    VStack(spacing: 12) {
                        Text("Card").font(.headline)
                        Button("Close") { withAnimation { isCardOpen = false } }.accessibilityIdentifier("close")
                    }
                    .frame(width: 280, height: 150)
                    .glassEffect(.regular, in: .rect(cornerRadius: 32))
                    .glassEffectID("card", in: namespace)
                } else {
                    Button { withAnimation { isCardOpen = true } } label: { Image(systemName: "photo").frame(width: 60, height: 60) }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive())
                        .glassEffectID("card", in: namespace)
                        .accessibilityIdentifier("card")
                }
            }
            .frame(width: 280, height: 150, alignment: .bottomTrailing)
            .offset(x: 61, y: 260)

            // Buttons in the glass style, beside their toggle.
            GlassEffectContainer(spacing: 20) {
                HStack(spacing: 12) {
                    Button("More") { withAnimation { isButtonRowOpen.toggle() } }
                        .buttonStyle(.glass)
                        .glassEffectID("more", in: namespace)
                        .accessibilityIdentifier("more")
                    if isButtonRowOpen {
                        HStack(spacing: 12) {
                            Button("One") {}.buttonStyle(.glass).glassEffectID("one", in: namespace)
                            Button("Two") {}.buttonStyle(.glass).glassEffectID("two", in: namespace)
                        }
                    }
                }
            }
            .frame(width: 300, height: 60, alignment: .leading)
            .offset(x: 40, y: 460)

            // A row further away than the container's spacing.
            GlassEffectContainer(spacing: 20) {
                HStack(spacing: 60) {
                    Button { withAnimation { isFarOpen.toggle() } } label: { Image(systemName: "plus").frame(width: 60, height: 60) }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive())
                        .glassEffectID("far", in: namespace)
                        .accessibilityIdentifier("far")
                    if isFarOpen {
                        HStack(spacing: 60) {
                            ForEach(["folder", "pencil"], id: \.self) { symbol in
                                Image(systemName: symbol).frame(width: 60, height: 60).glassEffect().glassEffectID("far-\(symbol)", in: namespace)
                            }
                        }
                    }
                }
            }
            .frame(width: 320, height: 60, alignment: .leading)
            .offset(x: 40, y: 580)
        }
    }

    private func piece(_ symbol: String) -> some View {
        Image(systemName: symbol).font(.title2)
            .frame(width: 60, height: 60)
            .contentShape(Circle())
            .glassEffect(.clear.interactive())
            .clipShape(Circle())
    }
}

/// Small glass that comes out of wider glass: moved away by an offset, right below it, and the latter with an own transition.
struct FlowOffsetPage: View {
    @State private var open: Set<Int> = []
    @Namespace private var namespace

    var body: some View {
        StripedPage {
            example(0, size: 100, gap: 8, spacing: 40, offset: 40, isSet: false).offset(y: 70)
            example(1, size: 60, gap: 12, spacing: 20, offset: 0, isSet: false).offset(y: 360)
            example(2, size: 60, gap: 12, spacing: 20, offset: 0, isSet: true).offset(y: 520)
        }
    }

    private func example(_ index: Int, size: CGFloat, gap: CGFloat, spacing: CGFloat, offset: CGFloat, isSet: Bool) -> some View {
        GlassEffectContainer(spacing: spacing) {
            VStack(spacing: gap) {
                Button { withAnimation(.linear(duration: 1)) { open.formSymmetricDifference([index]) } } label: { Text("Open").frame(width: 200, height: size) }
                    .buttonStyle(.plain)
                    .glassEffect()
                    .glassEffectID("wide \(index)", in: namespace)
                    .modifier(OwnTransition(isSet: isSet))
                    .accessibilityIdentifier("wide\(index)")
                if open.contains(index) {
                    Image(systemName: "star").frame(width: size, height: size)
                        .glassEffect()
                        .glassEffectID("round \(index)", in: namespace)
                        .modifier(OwnTransition(isSet: isSet))
                        .offset(y: offset)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }
}

private struct OwnTransition: ViewModifier {
    let isSet: Bool
    func body(content: Content) -> some View {
        if isSet { content.glassEffectTransition(.matchedGeometry) } else { content }
    }
}
