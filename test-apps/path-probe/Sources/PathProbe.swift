import SwiftUI
import UIKit

// Writes Documents/path-probe.json: the points of paths that Core Graphics, UIKit and SwiftUI make, in order. Where a path
// starts and which way it goes decide how dashes fall and what a trimmed shape, such as a progress ring, shows.
typealias Element = [Any]

func elements(_ path: CGPath) -> [Element] {
    var out: [Element] = []
    path.applyWithBlock { e in
        let names: [CGPathElementType: (String, Int)] = [.moveToPoint: ("M", 1), .addLineToPoint: ("L", 1), .addQuadCurveToPoint: ("Q", 2), .addCurveToPoint: ("C", 3), .closeSubpath: ("Z", 0)]
        let (name, count) = names[e.pointee.type] ?? ("?", 0)
        out.append([name] + (0..<count).flatMap { i -> [Any] in
            let p = e.pointee.points[i]
            return [(p.x * 10000).rounded() / 10000, (p.y * 10000).rounded() / 10000]
        })
    }
    return out
}

func collect() -> [String: Any] {
    var all: [String: Any] = [:]
    let wide = CGRect(x: 10, y: 20, width: 200, height: 100), tall = CGRect(x: 0, y: 0, width: 60, height: 90), square = CGRect(x: 0, y: 0, width: 80, height: 80)
    func add(_ name: String, _ path: CGPath) { all[name] = elements(path) }
    func trims(_ name: String, _ path: Path) {
        add(name, path.cgPath)
        for (a, b) in [(0.0, 0.1), (0.0, 0.5), (0.3, 0.35), (0.9, 1.0)] { add("\(name) trim \(a) \(b)", path.trimmedPath(from: a, to: b).cgPath) }
    }
    // Core Graphics
    add("cg rect", CGPath(rect: wide, transform: nil))
    add("cg ellipse", CGPath(ellipseIn: wide, transform: nil))
    for (w, h) in [(20.0, 20.0), (30.0, 10.0), (50.0, 50.0), (100.0, 50.0), (100.0, 20.0), (0.0, 0.0)] {
        add("cg rounded \(w) \(h)", CGPath(roundedRect: wide, cornerWidth: w, cornerHeight: h, transform: nil))
    }
    let arcs = CGMutablePath()
    arcs.addArc(center: CGPoint(x: 50, y: 50), radius: 40, startAngle: 0, endAngle: .pi * 1.5, clockwise: false)
    add("cg arc", arcs)
    let tangent = CGMutablePath()
    tangent.move(to: .zero); tangent.addArc(tangent1End: CGPoint(x: 100, y: 0), tangent2End: CGPoint(x: 100, y: 100), radius: 30)
    add("cg tangent arc", tangent)
    // UIKit
    add("ui rect", UIBezierPath(rect: wide).cgPath)
    add("ui oval", UIBezierPath(ovalIn: wide).cgPath)
    add("ui arc", UIBezierPath(arcCenter: CGPoint(x: 50, y: 50), radius: 40, startAngle: -.pi / 2, endAngle: .pi, clockwise: true).cgPath)
    for r in [10.0, 20.0, 30.0, 40.0, 50.0] {
        add("ui rounded \(r)", UIBezierPath(roundedRect: wide, cornerRadius: r).cgPath)
        add("ui corners all \(r)", UIBezierPath(roundedRect: wide, byRoundingCorners: .allCorners, cornerRadii: CGSize(width: r, height: r)).cgPath)
    }
    add("ui corners top 20", UIBezierPath(roundedRect: wide, byRoundingCorners: [.topLeft, .topRight], cornerRadii: CGSize(width: 20, height: 20)).cgPath)
    add("ui corners bottom right 20", UIBezierPath(roundedRect: wide, byRoundingCorners: .bottomRight, cornerRadii: CGSize(width: 20, height: 20)).cgPath)
    // SwiftUI
    trims("sw rectangle", Rectangle().path(in: wide))
    trims("sw circle", Circle().path(in: wide))
    trims("sw ellipse", Ellipse().path(in: wide))
    for (name, rect) in [("wide", wide), ("tall", tall), ("square", square)] {
        for (kind, style) in [("circular", RoundedCornerStyle.circular), ("continuous", .continuous)] {
            trims("sw capsule \(kind) \(name)", Capsule(style: style).path(in: rect))
            for r in [12.0, 25.0, 40.0] { trims("sw rounded \(r) \(kind) \(name)", RoundedRectangle(cornerRadius: r, style: style).path(in: rect)) }
            add("sw uneven \(kind) \(name)", UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 0, bottomTrailingRadius: 10, topTrailingRadius: 30, style: style).path(in: rect).cgPath)
        }
    }
    add("sw rounded size", RoundedRectangle(cornerSize: CGSize(width: 30, height: 10), style: .circular).path(in: wide).cgPath)
    add("sw arc", Path { $0.addArc(center: CGPoint(x: 50, y: 50), radius: 40, startAngle: .degrees(-90), endAngle: .degrees(180), clockwise: false) }.cgPath)
    return all
}

@main struct PathProbe: App {
    @State private var done = "Working"
    var body: some Scene {
        WindowGroup {
            Text(done).onAppear {
                let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("path-probe.json")
                do {
                    try JSONSerialization.data(withJSONObject: collect(), options: [.sortedKeys]).write(to: file)
                    done = "Done"
                } catch { done = "\(error)" }
            }
        }
    }
}
