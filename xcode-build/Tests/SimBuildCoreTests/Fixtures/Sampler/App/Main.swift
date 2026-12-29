import Foundation
import Greeter
import Kit

@main
enum Sampler {
    static func main() {
        var lines: [String] = []
        #if os(iOS) && targetEnvironment(simulator)
        lines.append("platform: iOS simulator")
        #elseif os(Linux)
        lines.append("platform: Linux")
        #endif
        #if DEBUG_FLAG && BASE_FLAG && !DEVICE_ONLY
        lines.append("conditions: ok")
        #endif
        lines.append("kit: \(Kit.name) \(triple(14))")
        lines.append("package: \(Greeter.greet("Linux"))")
        lines.append("generated: \(Generated.value)")
        lines.append("view: \(RowView().title)")
        let info = Bundle.main.infoDictionary ?? [:]
        lines.append("bundle: \(info["CFBundleIdentifier"] as? String ?? "none") \(info["CFBundleShortVersionString"] as? String ?? "none")")
        let text = Bundle.main.url(forResource: "words", withExtension: "txt").flatMap { try? String(contentsOf: $0, encoding: .utf8) }
        lines.append("resource: \(text?.trimmingCharacters(in: .newlines) ?? "none")")
        lines.append("string: \(NSLocalizedString("hello", comment: ""))")
        lines.append("catalog: \(NSLocalizedString("Done", tableName: "Counts", comment: ""))")
        print(lines.joined(separator: "\n"))
    }
}
