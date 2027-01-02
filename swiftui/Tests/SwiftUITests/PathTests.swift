import Foundation
import Testing
@testable import SwiftUI

/// Shapes against the points that iOS 18.0 gave, from test-apps/path-probe.
@MainActor struct PathTests {
    static let apple: [String: [[Any]]] = {
        let file = URL(fileURLWithPath: #filePath).appendingPathComponent("../../../../test-apps/path-probe/reference/iphone16-ios18.0/path-probe.json").standardized
        return (try? JSONSerialization.jsonObject(with: Data(contentsOf: file))) as? [String: [[Any]]] ?? [:]
    }()
    /// Kinds and points, without the parts that have no length.
    static func parts(_ path: Path) -> [(String, [Double])] {
        var out: [(String, [Double])] = []
        path.forEach {
            func n(_ p: CGPoint...) -> [Double] { p.flatMap { [Double($0.x), Double($0.y)] } }
            switch $0 {
            case .move(let p): out.append(("M", n(p)))
            case .line(let p): out.append(("L", n(p)))
            case .quadCurve(let p, let c): out.append(("Q", n(c, p)))
            case .curve(let p, let a, let b): out.append(("C", n(a, b, p)))
            case .closeSubpath: out.append(("Z", []))
            }
        }
        return shown(out)
    }
    static func shown(_ all: [(String, [Double])]) -> [(String, [Double])] {
        var at: [Double] = [], out: [(String, [Double])] = []
        for part in all {
            let isStill = part.0 != "M" && part.0 != "Z" && zip(part.1, part.1.indices).allSatisfy { abs($0 - at[$1 % 2]) < 0.02 }
            if !isStill { out.append(part) }
            if part.1.count >= 2 { at = Array(part.1.suffix(2)) }
        }
        return out
    }
    static func difference(_ path: Path, _ name: String) -> String? {
        guard let apple = apple[name] else { return "\(name): no record" }
        let theirs = shown(apple.map { ($0[0] as! String, $0.dropFirst().map { ($0 as! NSNumber).doubleValue }) }), ours = parts(path)
        guard ours.map(\.0) == theirs.map(\.0) else { return "\(name): \(ours.map(\.0).joined()) instead of \(theirs.map(\.0).joined())" }
        let worst = zip(ours, theirs).flatMap { zip($0.1, $1.1).map { abs($0 - $1) } }.max() ?? 0
        // Apple measures the length of curves less exactly.
        return worst < (name.contains("trim") ? 0.2 : 0.01) ? nil : "\(name): \(worst) points off"
    }
    @Test func shapesMatchApple() {
        let wide = CGRect(x: 10, y: 20, width: 200, height: 100), tall = CGRect(x: 0, y: 0, width: 60, height: 90), square = CGRect(x: 0, y: 0, width: 80, height: 80)
        var problems: [String] = []
        func check(_ name: String, _ path: Path) { if let problem = Self.difference(path, name) { problems.append(problem) } }
        func trims(_ name: String, _ path: Path) {
            check(name, path)
            for (a, b) in [(0.0, 0.1), (0.0, 0.5), (0.3, 0.35), (0.9, 1.0)] { check("\(name) trim \(a) \(b)", path.trimmedPath(from: a, to: b)) }
        }
        trims("sw rectangle", Rectangle().path(in: wide))
        trims("sw circle", Circle().path(in: wide))
        trims("sw ellipse", Ellipse().path(in: wide))
        for (name, rect) in [("wide", wide), ("tall", tall), ("square", square)] {
            for (kind, style) in [("circular", RoundedCornerStyle.circular), ("continuous", .continuous)] {
                trims("sw capsule \(kind) \(name)", Capsule(style: style).path(in: rect))
                for r in [12.0, 25.0, 40.0] { trims("sw rounded \(r) \(kind) \(name)", RoundedRectangle(cornerRadius: r, style: style).path(in: rect)) }
                check("sw uneven \(kind) \(name)", UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 0, bottomTrailingRadius: 10, topTrailingRadius: 30, style: style).path(in: rect))
            }
        }
        check("sw rounded size", RoundedRectangle(cornerSize: CGSize(width: 30, height: 10), style: .circular).path(in: wide))
        check("sw arc", Path { $0.addArc(center: CGPoint(x: 50, y: 50), radius: 40, startAngle: .degrees(-90), endAngle: .degrees(180), clockwise: false) })
        #expect(problems.isEmpty, Comment(rawValue: problems.joined(separator: "\n")))
    }

    /// An endless radius rounds as far as the box allows
    @Test func endlessRadius() {
        let box = CGRect(x: 0, y: 0, width: 16, height: 16)
        #expect(RoundedRectangle(cornerRadius: .infinity).path(in: box) == RoundedRectangle(cornerRadius: 8).path(in: box))
    }
}
