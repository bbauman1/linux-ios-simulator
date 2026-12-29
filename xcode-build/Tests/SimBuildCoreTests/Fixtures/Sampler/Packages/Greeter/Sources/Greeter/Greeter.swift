import CGreeter
import Foundation

public enum Greeter {
    public static func greet(_ name: String) -> String {
        let url = Bundle.module.url(forResource: "greeting", withExtension: "txt")!
        let greeting = try! String(contentsOf: url, encoding: .utf8).trimmingCharacters(in: .newlines)
        #if ON_IOS && !ON_LINUX
        return "\(greeting) \(name) \(greeter_version())"
        #else
        return "built for the wrong platform"
        #endif
    }
}
