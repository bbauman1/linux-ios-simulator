import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct AssetNameTests {
    private func images(_ node: RenderNode) -> [ImageSource] {
        var found: [ImageSource] = []
        if case .image(let source, _) = node.content { found = [source] }
        return found + node.children.flatMap(images)
    }
    /// A folder like the one that simbuild makes for a package's resources.
    private func bundle() throws -> Bundle {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("AssetNameTests-\(UUID().uuidString).bundle")
        try FileManager.default.createDirectory(at: folder.appendingPathComponent("Assets.simassets/symbols"), withIntermediateDirectories: true)
        for name in ["fountain", "flavors:sweet"] { try Data("SYM1".utf8).write(to: folder.appendingPathComponent("Assets.simassets/symbols/" + name)) }
        return try #require(Bundle(url: folder))
    }
    @Test func namesKeepTheirBundle() throws {
        let bundle = try bundle()
        defer { try? FileManager.default.removeItem(at: bundle.bundleURL) }
        let h = phone(VStack { Image("photo", bundle: bundle); Image("photo", bundle: .main); Image("photo") })
        let names = images(h.render()).compactMap { if case .named(let name) = $0 { AssetName.split(name) } else { nil } }
        #expect(names.map(\.name) == ["photo", "photo", "photo"])
        #expect(names.map(\.bundle) == [bundle.bundlePath, nil, nil])
        #expect(AssetName.label(AssetName.join("photo", bundle)) == "photo")
    }
    @Test func anAppsOwnSymbolsAreSymbols() throws {
        let bundle = try bundle()
        defer { try? FileManager.default.removeItem(at: bundle.bundleURL) }
        let h = phone(HStack { Image("fountain", bundle: bundle); Image("flavors/sweet", bundle: bundle) }.font(.system(size: 40, weight: .bold)))
        let symbols = images(h.render()).compactMap { if case .system(let request) = $0 { request } else { nil } }
        #expect(symbols.map(\.font.size) == [40, 40])
        #expect(symbols.map { AssetName.label($0.name) } == ["fountain", "flavors/sweet"])
        #expect(symbols.first?.name.hasSuffix("/Assets.simassets/symbols/fountain") == true)
    }
    @Test func aViewKnowsItsScrollView() {
        var found: [CGRect?] = []
        _ = phone(VStack(spacing: 0) {
            Color.red.frame(height: 100)
            ScrollView {
                GeometryReader { g in
                    let _ = found = [g.bounds(of: .scrollView), g.bounds(of: .scrollView(axis: .horizontal)), g.bounds(of: .named("box"))]
                    Color.blue
                }.frame(height: 40).padding(.top, 30)
            }.frame(width: 200, height: 300)
        }.coordinateSpace(.named("box"))).render()
        #expect(found.count == 3)
        guard found.count == 3 else { return }
        #expect(found[0] == CGRect(x: 0, y: -30, width: 200, height: 300))
        #expect(found[1] == nil)
        #expect(found[2]?.minY == -130)
    }
    @Test func aGradientIsAStyle() {
        let paint = Gradient(colors: [.red, .blue]).paint(in: EnvironmentValues())
        #expect(paint == AnyGradient(Gradient(colors: [.red, .blue])).paint(in: EnvironmentValues()))
        let h = phone(Text("A").clipShape(.containerRelative).background(Gradient(colors: [.red, .blue])))
        #expect(!h.render().children.isEmpty)
    }
    @Test func moreActionsAreBehindAButton() {
        let h = phone(NavigationStack {
            Text("Page").toolbar {
                ToolbarItem(placement: .primaryAction) { Button("Share") {} }.visibilityPriority(.high).axisBehavior(.verticalPreferred)
                ToolbarOverflowMenu { Button("Next Page") {} }
            }
        })
        func labels(_ e: AccessibilityElement) -> [String] { [e.label].compactMap { $0 } + e.children.flatMap(labels) }
        let all = labels(h.accessibilityTree())
        #expect(all.contains("Share") && all.contains("More") && !all.contains("Next Page"))
    }
}
