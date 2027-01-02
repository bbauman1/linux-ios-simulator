import SwiftUI

/// Rows that change while they come and go at the edges of scroll views. `-row 2.5` starts that many rows down, so each still shows one known place.
struct ScrolledPage: View {
    private let row = UserDefaults.standard.double(forKey: "row")

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Column(name: "interactive", row: row) { $0.scrollTransition { view, phase in view.opacity(phase.isIdentity ? 1 : 0.2).scaleEffect(1 - abs(phase.value) * 0.5) } }
            Column(name: "eased", row: row) { $0.scrollTransition(.interactive(timingCurve: .easeIn)) { view, phase in view.offset(x: phase.value * 40) } }
            Column(name: "threshold", row: row) { $0.scrollTransition(.interactive.threshold(.visible(0.5))) { view, phase in view.offset(x: phase.value * 40) } }
            Column(name: "centered", row: row) { $0.scrollTransition(.interactive.threshold(.centered)) { view, phase in view.offset(x: phase.value * 40) } }
        }
        .padding(.leading, 16)
        .padding(.top, 80)
    }
}

/// Twelve rows of 80 points in a window of 400.
private struct Column<Row: View>: View {
    let name: String
    let row: Double
    @ViewBuilder let change: (AnyView) -> Row

    var body: some View {
        VStack(spacing: 8) {
            Text(name).font(.system(size: 13))
            ScrollViewReader { reader in
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(0..<12) { index in
                            change(AnyView(Text("\(index)").foregroundStyle(.white).frame(width: 78, height: 72).background(index.isMultiple(of: 2) ? .blue : .teal)))
                                .frame(height: 80)
                        }
                    }
                    // A mark at the wanted place, to scroll to.
                    .overlay(alignment: .top) { VStack(spacing: 0) { Color.clear.frame(width: 1, height: row * 80); Color.clear.frame(width: 1, height: 1).id("mark"); Spacer(minLength: 0) } }
                }
                .scrollIndicators(.hidden)
                .frame(width: 82, height: 400)
                .border(.gray)
                .onAppear { reader.scrollTo("mark", anchor: .top) }
            }
        }
    }
}
