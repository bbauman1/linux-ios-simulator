import SwiftUI

@main
struct EffectsApp: App {
    private let page = UserDefaults.standard.string(forKey: "page") ?? "once"

    var body: some Scene {
        WindowGroup {
            EffectsPage(page: page)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .ignoresSafeArea()
        }
    }
}

/// Twelve symbols in a grid. The button starts all of them, and the bar at the top turns black in the same moment,
/// so a clip shows when time zero was.
struct EffectsPage: View {
    let page: String
    @State private var plays = 0
    @State private var isOn = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle().fill(isOn ? Color.black : Color.gray.opacity(0.2))
                .frame(width: 361, height: 16).offset(x: 16, y: 64)
                .transaction { $0.animation = nil }
            ForEach(0..<12, id: \.self) { index in
                VStack(spacing: 4) {
                    cell(index).font(.system(size: 52)).frame(width: 113, height: 104)
                    Text(name(index)).font(.system(size: 12)).frame(height: 16)
                }
                .offset(x: 16 + CGFloat(index % 3) * 124, y: 96 + CGFloat(index / 3) * 150)
            }
            Button { plays += 1; isOn.toggle() } label: { Text("Play").frame(width: 86, height: 30) }
                .buttonStyle(.bordered).accessibilityIdentifier("play")
                .offset(x: 16, y: 720)
        }
    }

    private func name(_ index: Int) -> String { (EffectNames.pages[page] ?? EffectNames.pages["once"]!)[index] }

    @ViewBuilder private func cell(_ index: Int) -> some View {
        switch page {
        case "loop": LoopCell(index: index, isOn: isOn)
        case "change": ChangeCell(index: index, isOn: isOn)
        case "draw": DrawCell(index: index, isOn: isOn)
        default: OnceCell(index: index, plays: plays)
        }
    }
}
