import Foundation
import Testing
@testable import SimBuildCore

@Suite struct SymbolTemplateTests {
    /// A square on the baseline, 20 to 80 points wide by weight, in the places of Apple's template.
    private func template(_ groups: [(id: String, side: Double)], guides: String = "") -> String {
        let squares = groups.map { "<g id='\($0.id)' transform='matrix(1 0 0 1 100 1126)'><path d='M10 0h\($0.side)v\(-$0.side)H10Z'/></g>" }
        return "<svg xmlns='http://www.w3.org/2000/svg'><g id='Guides'><line id='Baseline-M' y1='1126'/><line id='Baseline-S' y1='1126'/>\(guides)</g><g id='Symbols'>\(squares.joined())</g></svg>"
    }
    private func read(_ text: String) throws -> SymbolTemplate? {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("symbol-\(UUID().uuidString).svg").path
        defer { try? FileManager.default.removeItem(atPath: path) }
        try text.write(toFile: path, atomically: true, encoding: .utf8)
        return SymbolTemplate(path)
    }
    private func width(_ v: SymbolTemplate.Variant) -> Double { let x = v.points.map(\.x); return x.max()! - x.min()! }

    @Test func missingWeightsLieBetweenTheOthers() throws {
        let t = try #require(try read(template([("Ultralight-S", 20), ("Regular-S", 40), ("Black-S", 80)])))
        #expect(t.variants.count == 27)
        let widths: [Double] = t.variants.map(width)
        func near(_ i: Int, _ expected: Double) -> Bool { abs(widths[i] - expected) < 0.01 }
        #expect(near(0, 20) && near(3, 40) && near(8, 80))
        #expect(Array(widths[0..<9]) == widths[0..<9].sorted())
        // Medium and large are made from small.
        #expect(near(12, 40 / 0.788) && near(21, 40 * 1.299 / 0.788))
    }
    @Test func shapesDrawnOnceAreUsedByEachWeight() throws {
        let text = """
        <svg xmlns='http://www.w3.org/2000/svg' xmlns:xlink='http://www.w3.org/1999/xlink'><defs><g id="art" fill="#000"><g><path d="M0 0h10v-10H0Z"/></g><path d="M0 0h20v-20H0Z"/></g></defs>
        <g id="Symbols"><g id="Regular-M" transform="matrix(1 0 0 1 100 1126)">
         <use xlink:href="#art" transform="matrix(2 0 0 2 0 0)"/></g></g></svg>
        """
        #expect(SymbolTemplate.withoutUses(template([("Regular-M", 40)])) == nil)
        let plain = try #require(SymbolTemplate.withoutUses(text))
        #expect(!plain.contains("<use") && plain.components(separatedBy: "M0 0h20").count == 3)
        #expect(abs(width(try #require(try read(plain)).variants[12]) - 40) < 0.01)
    }
    @Test func artworkCanBeSharedByTheWeights() throws {
        let uses = ["Regular": 2.0, "Black": 4.0].map { "<g id='\($0.key)-M' transform='matrix(1 0 0 1 100 1126)'><use xlink:href='#art' x='5' transform='matrix(\($0.value) 0 0 \($0.value) 0 0)'/></g>" }
        let t = try #require(try read("<svg xmlns='http://www.w3.org/2000/svg' xmlns:xlink='http://www.w3.org/1999/xlink'><defs><g id='art'><path d='M0 0h10v-10H0Z'/></g></defs>\(uses.joined())</svg>"))
        #expect(abs(width(t.variants[12]) - 20) < 0.01 && abs(width(t.variants[17]) - 40) < 0.01)
    }
    @Test func marginsComeFromTheGuides() throws {
        let t = try #require(try read(template([("Regular-M", 40)], guides: "<line id='left-margin' x1='104'/><line id='right-margin' x1='158'/>")))
        let regular = t.variants[12]
        #expect(abs(regular.leading - 6) < 0.01)
        #expect(abs(regular.trailing - 8) < 0.01)
        let data = t.data
        #expect(data.prefix(4) == Data("SYM1".utf8))
        // The width, margins included, of medium regular: 54 points in 64ths.
        let at = 4 + 12 * 8 + 4
        let bytes: [Int] = data[at..<at + 4].map { Int($0) }
        let width: Int = bytes[0] + bytes[1] << 8
        #expect(width == 54 * 64)
        // The outline: edges, counts, a zero, coordinates, commands. The reader is in symbols/src/simsymbols.c.
        func number(_ at: Int) -> Int { Int(data[at]) + Int(data[at + 1]) << 8 }
        let start = number(4 + 12 * 8), verbs = number(start + 8), values = number(start + 10)
        #expect(number(start + 12) == 0)
        #expect(verbs == regular.elements.count && values == regular.points.count * 2)
        #expect(data[start + 14 + values * 2] == 0)  // begins with a move
        #expect(try read("<svg xmlns='http://www.w3.org/2000/svg'><path d='M0 0h1'/></svg>") == nil)
    }
    @Test func pathsAreRead() {
        func end(_ d: String) -> SymbolTemplate.Point? { SymbolTemplate.Variant(elements: SymbolTemplate.path(d)).points.last }
        #expect(SymbolTemplate.path("M1-2.5.5.5L3,4 5 6z").count == 5)
        #expect(end("M1-2.5.5.5L3,4 5 6")?.y == 6)
        #expect(end("m1 1 2 2h1e1v-.5")?.x == 13)
        // A half circle in quarter turns, with its flags written together.
        let half = SymbolTemplate.Variant(elements: SymbolTemplate.path("M0 0a5 5 0 0110 0"))
        let top = half.points[3]
        #expect(half.elements.count == 3)
        #expect(abs(top.y + 5) < 0.001 && abs(top.x - 5) < 0.001)
        #expect(half.points.last?.x == 10)
        // A smooth curve continues the one before.
        guard case .cubic(let control, _, _)? = SymbolTemplate.path("M0 0C0 1 1 3 2 2S4 4 5 5").last else { Issue.record("no curve"); return }
        #expect(control.x == 3 && control.y == 1)
    }
}
