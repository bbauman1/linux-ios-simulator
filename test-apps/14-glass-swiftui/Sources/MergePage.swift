import SwiftUI

/// A button that opens into three more. All four share a glass container, so their shapes flow out of each other.
struct MergePage: View {
    @State private var isOpen = false
    @Namespace private var namespace

    var body: some View {
        StripedPage {
            GlassEffectContainer(spacing: 24) {
                VStack(spacing: 16) {
                    if isOpen {
                        ForEach(Array(["folder", "photo", "pencil"].enumerated()), id: \.element) { index, symbol in
                            Image(systemName: symbol)
                                .frame(width: 60, height: 60)
                                .glassEffect(.regular.interactive(), in: .capsule)
                                .glassEffectID(symbol, in: namespace)
                                .accessibilityIdentifier("extra-\(2 - index)")
                        }
                    }
                    Button {
                        withAnimation(.spring(duration: 0.6, bounce: 0.2)) { isOpen.toggle() }
                    } label: {
                        Image(systemName: "plus").rotationEffect(.degrees(isOpen ? 45 : 0)).frame(width: 60, height: 60)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .glassEffectID("toggle", in: namespace)
                    .accessibilityLabel("Toggle")
                    .accessibilityIdentifier("toggle")
                }
            }
            .frame(width: 80, height: 360, alignment: .bottom)
            .offset(x: 38, y: 288)
        }
    }
}
