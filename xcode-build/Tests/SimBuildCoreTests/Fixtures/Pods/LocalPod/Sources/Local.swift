import Foundation

private final class Token {}
public enum Local {
    public static func sum() -> Int { Int(local_add(2, 3)) }
    public static func greeting() -> String {
        for base in [Bundle(for: Token.self), Bundle.main] {
            if let url = base.url(forResource: "LocalPodAssets", withExtension: "bundle"),
               let file = Bundle(url: url)?.url(forResource: "greeting", withExtension: "json"),
               let text = try? String(contentsOf: file, encoding: .utf8) { return text }
        }
        return "missing"
    }
}
