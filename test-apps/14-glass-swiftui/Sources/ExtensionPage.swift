import SwiftUI

/// Bands that differ in both directions, so that a mirrored and blurred copy of them can be measured.
struct Bands: View {
    var body: some View {
        Canvas { context, size in
            let colors: [Color] = [.red, .yellow, .green, .blue, .purple, .orange]
            for row in 0...Int(size.height / 24) {
                for column in 0...Int(size.width / 67) {
                    let rect = CGRect(x: CGFloat(column) * 67, y: CGFloat(row) * 24, width: 67, height: 24)
                    context.fill(Path(rect), with: .color(colors[(row + column * 2) % 6].opacity(row % 2 == 0 ? 1 : 0.5)))
                }
            }
            for x in stride(from: 100, to: size.width, by: 200) {
                for y in [20, size.height - 20] { context.fill(Path(ellipseIn: CGRect(x: x - 14, y: y - 14, width: 28, height: 28)), with: .color(.black)) }
            }
        }
    }
}

/// `backgroundExtensionEffect`: what a view shows in the safe area around it.
struct ExtensionPage: View {
    /// Also has a safe area at the left side.
    var hasSide = false

    var body: some View {
        Bands()
            .backgroundExtensionEffect()
            .overlay { Text("Sharp").font(.title.bold()).padding().background(.white) }
            .safeAreaInset(edge: .leading, spacing: 0) { if hasSide { Color.clear.frame(width: 80) } }
    }
}

/// The usual place for it: a picture at the top of a page that scrolls.
struct HeroPage: View {
    /// The page itself also begins at the edge of the screen, so nothing is left to extend into.
    var goesUnder = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    Bands().frame(height: 240)
                        .backgroundExtensionEffect()
                        .overlay(alignment: .bottomLeading) { Text("Hero").font(.largeTitle.bold()).padding() }
                    ForEach(0..<20) { Text("Row \($0)").frame(maxWidth: .infinity, minHeight: 50) }
                }
            }
            .ignoresSafeArea(edges: goesUnder ? .top : [])
            .navigationTitle("Hero")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Share", systemImage: "square.and.arrow.up") {} }
        }
    }
}

/// Letters at the side of a list that jump to its sections.
struct IndexPage: View {
    var isPlain = false

    var body: some View {
        NavigationStack {
            let list = List(Array("ABCDEFGH").map(String.init), id: \.self) { letter in
                Section(letter) {
                    ForEach(1..<6) { Text("Row \(letter)\($0)") }
                }
                .sectionIndexLabel(letter)
            }
            .listSectionIndexVisibility(.visible)
            .navigationTitle("Index")
            .navigationBarTitleDisplayMode(.inline)
            if isPlain { list.listStyle(.plain) } else { list }
        }
    }
}
