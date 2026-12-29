// Shows how explicit alignment guides inside a stack move the stack's background and overlay.
// Cases E and F are controls: a guide directly on a text, and a custom alignment inside case A's stacks.
// Launch arguments: -case A|B|C|D|E|F, and -guide 1 to add an outer alignmentGuide that logs what the stack reports.
// The log goes to standard output and to Documents/log.txt.
import SwiftUI

@main
struct AlignmentProbeApp: App {
    var body: some Scene {
        WindowGroup { Page(name: UserDefaults.standard.string(forKey: "case") ?? "A", logs: UserDefaults.standard.bool(forKey: "guide")) }
    }
}

struct Page: View {
    let name: String
    let logs: Bool

    var body: some View {
        // The stack around the case asks for the guide, so that its closure runs.
        if !logs {
            content
        } else if name == "D" {
            ZStack(alignment: .leading) {
                content
                    .alignmentGuide(VerticalAlignment.center) { d in
                        log("vertical center explicit \(d[explicit: VerticalAlignment.center] as Any) height \(d.height)")
                        return d[VerticalAlignment.center]
                    }
                    .alignmentGuide(HorizontalAlignment.leading) { d in
                        log("horizontal leading explicit \(d[explicit: HorizontalAlignment.leading] as Any) width \(d.width)")
                        return d[HorizontalAlignment.leading]
                    }
            }
        } else {
            ZStack {
                content.alignmentGuide(VerticalAlignment.center) { d in
                    if name == "F" { log("custom explicit \(d[explicit: .marker] as Any)") }
                    log("vertical center explicit \(d[explicit: VerticalAlignment.center] as Any) height \(d.height)")
                    return d[VerticalAlignment.center]
                }
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch name {
        case "B": GuideOnText().overlay(alignment: .center) { Color.red.frame(width: 20, height: 20) }
        case "C": GuideOnStack().overlay(alignment: .center) { Color.red.frame(width: 20, height: 20) }
        case "D":
            VStack(alignment: .trailing) {
                Text("wide text here").alignmentGuide(.leading) { _ in 30 }
                Text("b")
            }
            .overlay(alignment: .leading) { Color.red.frame(width: 10, height: 10) }
        case "E": Text("x").alignmentGuide(VerticalAlignment.center) { $0[.bottom] }.overlay(alignment: .center) { Color.red.frame(width: 5, height: 5) }
        case "F":
            VStack(spacing: 0) {
                HStack {
                    Text("Score")
                    Text("x").alignmentGuide(.marker) { $0[.bottom] }
                }
                GeometryReader { _ in Color.clear }
            }
            .overlay(alignment: Alignment(horizontal: .center, vertical: .marker)) { Color.red.frame(width: 20, height: 20) }
        default: GuideOnText().background(Rectangle().fill(.gray))
        }
    }
}

extension VerticalAlignment {
    private enum Marker: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[.top] }
    }
    static let marker = VerticalAlignment(Marker.self)
}

struct GuideOnText: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Score")
                Text("x").alignmentGuide(VerticalAlignment.center) { $0[.bottom] }
            }
            GeometryReader { _ in Color.clear }
        }
    }
}

struct GuideOnStack: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Score")
                Text("x")
            }
            .alignmentGuide(VerticalAlignment.center) { $0[.bottom] }
            GeometryReader { _ in Color.clear }
        }
    }
}

private func log(_ line: String) {
    print(line)
    let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("log.txt")
    let old = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
    try? (old + line + "\n").write(to: file, atomically: true, encoding: .utf8)
}
