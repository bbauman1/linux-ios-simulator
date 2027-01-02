import Foundation

/// Finds XCTest methods in Swift source, and writes the program that runs them.
///
/// On Apple platforms XCTest asks the Objective-C runtime for its tests. Linux has no such list, so it is read from the
/// source. Swift Testing finds its own tests.
public struct TestScan {
    public struct Method: Equatable {
        public var name: String
        public var isAsync: Bool
    }
    public struct Case: Equatable {
        public var name: String
        public var methods: [Method]
    }

    private struct Found { var superclass: String?; var isClass = false; var methods: [Method] = [] }
    private var types: [String: Found] = [:]
    private var order: [String] = []
    private let conditions: Set<String>
    public private(set) var usesSwiftTesting = false

    public init(conditions: Set<String> = []) { self.conditions = conditions }

    public mutating func add(_ source: String) {
        var tokens = Self.tokens(source)[...]
        if zip(tokens, tokens.dropFirst()).contains(where: { $0 == "import" && $1 == "Testing" }) { usesSwiftTesting = true }
        var scopes: [String?] = [] // The type each open brace belongs to.
        var regions: [(active: Bool, taken: Bool)] = []
        var line: [String] = [] // Modifiers and attributes before a declaration.
        func isActive() -> Bool { regions.allSatisfy(\.active) }

        while let token = tokens.popFirst() {
            switch token {
            case _ where token.hasPrefix("#if"):
                let active = holds(String(token.dropFirst(3)))
                regions.append((active, active))
                continue
            case _ where token.hasPrefix("#elseif"):
                guard let last = regions.popLast() else { continue }
                let active = !last.taken && holds(String(token.dropFirst(7)))
                regions.append((active, last.taken || active))
                continue
            case _ where token.hasPrefix("#else"):
                guard let last = regions.popLast() else { continue }
                regions.append((!last.taken, true))
                continue
            case _ where token.hasPrefix("#endif"):
                _ = regions.popLast()
                continue
            default: break
            }
            guard isActive() else { continue }
            switch token {
            case "{": scopes.append(nil); line = []
            case "}": _ = scopes.popLast(); line = []
            case ";", "\n": line = []
            case "class", "extension", "struct", "enum", "actor":
                // `import class CoreData.NSManagedObjectModel`
                if line.contains("import") { continue }
                // `class func` is a modifier, and `.class` or `class` in a protocol list is not a declaration.
                guard let name = tokens.first, name.first?.isLetter == true || name.first == "_",
                      !["func", "var", "let", "subscript"].contains(name) else { line.append(token); continue }
                tokens.removeFirst()
                var full = name
                var header: [String] = []
                while let next = tokens.first, next != "{", next != "}" { header.append(next); tokens.removeFirst() }
                guard tokens.first == "{" else { continue }
                tokens.removeFirst()
                while header.first == ".", header.count > 1 { full += "." + header[1]; header.removeFirst(2) }
                if let outer = scopes.last(where: { $0 != nil }) ?? nil { full = outer + "." + full }
                if types[full] == nil { types[full] = Found(); order.append(full) }
                if token == "class", !line.contains("private"), !line.contains("fileprivate") {
                    types[full]?.isClass = true
                    if let colon = header.firstIndex(of: ":") {
                        types[full]?.superclass = header[(colon + 1)...].first { $0 != "@unchecked" && $0 != "\n" }
                        if header[(colon + 1)...].dropFirst().first == ".", header.count > colon + 3 { types[full]?.superclass = header[colon + 3] }
                    }
                }
                scopes.append(full)
                line = []
            case "func":
                defer { line = [] }
                guard let name = tokens.first, name.hasPrefix("test"), let type = scopes.last ?? nil,
                      !line.contains(where: { ["static", "class", "private", "fileprivate"].contains($0) }) else { continue }
                var rest = tokens.dropFirst()
                guard rest.popFirst() == "(" else { continue }
                while rest.first == "\n" { rest.removeFirst() }
                guard rest.popFirst() == ")" else { continue }
                var effects: [String] = []
                while let next = rest.first, next != "{", next != "}" { effects.append(next); rest.removeFirst() }
                guard rest.first == "{", !effects.contains("->") || effects.contains("Void") else { continue }
                types[type]?.methods.append(Method(name: name, isAsync: effects.contains("async")))
            default: line.append(token)
            }
        }
    }

    /// Classes that descend from XCTestCase, with the tests they inherit.
    public var cases: [Case] {
        order.compactMap { name in
            guard types[name]?.isClass == true else { return nil }
            var methods: [Method] = []
            var next: String? = name
            var visited: Set<String> = []
            while let current = next, current != "XCTestCase" {
                guard visited.insert(current).inserted, let found = types[current] else { return nil }
                methods = found.methods + methods
                next = found.superclass
            }
            guard next == "XCTestCase" else { return nil }
            var seen: Set<String> = []
            methods = methods.filter { seen.insert($0.name).inserted }
            return methods.isEmpty ? nil : Case(name: name, methods: methods)
        }
    }

    private func holds(_ condition: String) -> Bool {
        let text = condition.trimmed
        if text.hasPrefix("!"), !text.contains("&"), !text.contains("|") { return !holds(String(text.dropFirst())) }
        if text == "false" { return false }
        // Compound conditions are assumed to hold.
        if !text.isEmpty, text.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "_" }) { return text == "true" || conditions.contains(text) }
        return true
    }

    /// Words, punctuation and whole `#if` lines, without comments and string contents.
    static func tokens(_ source: String) -> [String] {
        let text = Array(source.utf8)
        var result: [String] = []
        var i = 0
        func at(_ offset: Int) -> UInt8 { i + offset < text.count ? text[i + offset] : 0 }
        func isWord(_ c: UInt8) -> Bool { c >= 128 || c == 95 || (48...57).contains(c) || (65...90).contains(c) || (97...122).contains(c) }
        /// Skips a string that starts at `i`, including anything interpolated into it.
        func skipString() {
            var hashes = 0
            while at(0) == 35 { hashes += 1; i += 1 }
            let isLong = at(0) == 34 && at(1) == 34 && at(2) == 34
            i += isLong ? 3 : 1
            while i < text.count {
                if at(0) == 92, (0..<hashes).allSatisfy({ at(1 + $0) == 35 }) {
                    i += 1 + hashes
                    guard at(0) == 40 else { i += 1; continue }
                    var depth = 0
                    repeat {
                        if at(0) == 34 { skipString(); continue }
                        if at(0) == 40 { depth += 1 } else if at(0) == 41 { depth -= 1 }
                        i += 1
                    } while depth > 0 && i < text.count
                    continue
                }
                let quotes = isLong ? 3 : 1
                if (0..<quotes).allSatisfy({ at($0) == 34 }), (0..<hashes).allSatisfy({ at(quotes + $0) == 35 }) { i += quotes + hashes; return }
                if !isLong, at(0) == 10 { return }
                i += 1
            }
        }
        while i < text.count {
            let c = at(0)
            if c == 47, at(1) == 47 { while i < text.count, at(0) != 10 { i += 1 } }
            else if c == 47, at(1) == 42 {
                var depth = 0
                repeat {
                    if at(0) == 47, at(1) == 42 { depth += 1; i += 2 }
                    else if at(0) == 42, at(1) == 47 { depth -= 1; i += 2 }
                    else { i += 1 }
                } while depth > 0 && i < text.count
            } else if c == 34 { skipString() }
            else if c == 35 {
                var next = i
                while next < text.count, text[next] == 35 { next += 1 }
                if next < text.count, text[next] == 34 { skipString(); continue }
                var end = i + 1
                while end < text.count, isWord(text[end]) { end += 1 }
                if ["#if", "#elseif", "#else", "#endif"].contains(String(decoding: text[i..<end], as: UTF8.self)) {
                    while end < text.count, text[end] != 10, !(text[end] == 47 && end + 1 < text.count && text[end + 1] == 47) { end += 1 }
                    result.append(String(decoding: text[i..<end], as: UTF8.self))
                }
                i = max(end, i + 1)
            } else if isWord(c) || c == 96 || c == 64 {
                let start = i
                i += 1
                while i < text.count, isWord(at(0)) || at(0) == 96 { i += 1 }
                result.append(String(decoding: text[start..<i], as: UTF8.self).replacingOccurrences(of: "`", with: ""))
            } else if c == 45, at(1) == 62 { result.append("->"); i += 2 }
            else {
                if c == 10 { if result.last != "\n" { result.append("\n") } }
                else if c != 32, c != 9, c != 13 { result.append(String(UnicodeScalar(c))) }
                i += 1
            }
        }
        return result
    }

    /// A main program with two modes: `--simbuild-xctest` runs XCTest, anything else runs Swift Testing.
    /// Both exit with 69 if there is nothing to run, as Swift Testing itself does.
    ///
    /// UI tests get another XCTestCase and are run by XCTestAdditions.
    /// With `host`, the name of the app's main function, `--simbuild-in-app` runs the tests inside the app.
    public static func runner(_ cases: [Case], usesSwiftTesting: Bool, ui: Bool = false, host: String? = nil) -> String {
        var text = """
        // Written by simbuild.
        import Foundation
        \(usesSwiftTesting ? "import Testing" : "")
        import XCTest

        // As in Apple's XCTest.
        \(ui ? "typealias XCTestCase = XCUITestCase" : "extension XCTestCase: @retroactive @unchecked Sendable {}")
        extension XCTestCase {
            func fulfillment(of expectations: [XCTestExpectation], enforceOrder: Bool = false) async {
                await fulfillment(of: expectations, timeout: 1e9, enforceOrder: enforceOrder)
            }
        }

        @MainActor private func simbuildTests(_ filter: String) -> [XCTestCaseEntry] {
            \(cases.isEmpty ? "let" : "var") result: [XCTestCaseEntry] = []

        """
        for item in cases {
            text += "    do {\n        let all: [(String, (\(item.name)) -> () throws -> Void)] = [\n"
            for method in item.methods {
                // The test only ever runs in one place at a time.
                let call = method.isAsync ? "{ nonisolated(unsafe) let test = $0; return { try await test.\(method.name)() } }"
                    : "{ test in { try test.\(method.name)() } }"
                text += "            (\"\(method.name)\", \(method.isAsync ? "asyncTest(\(call))" : call)),\n"
            }
            text += """
                    ]
                    let chosen = all.filter { filter.isEmpty || "\(item.name)/\\($0.0)".contains(filter) }
                    if !chosen.isEmpty { result.append(testCase(chosen)) }
                }

            """
        }
        return text + """
            return result
        }
        \(host.map { "\n@_silgen_name(\"\($0)\") private func simbuildApp(_: Int32, _: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> Int32\n" } ?? "")
        @main @MainActor struct SimbuildTestRunner {
            static func main() {
                \(host == nil ? "run()" : """
                if XCTestHost.isInside { XCTestHost.enter(app: simbuildApp) { MainActor.assumeIsolated { run() } } }
                let arguments = Array(CommandLine.arguments.dropFirst())
                if arguments.contains("--simbuild-in-app"), let code = XCTestHost.run(arguments.filter { $0 != "--simbuild-in-app" }) { exit(code) }
                run()
                """.replacingOccurrences(of: "\n", with: "\n        "))
            }
            static func run() -> Never {
                if CommandLine.arguments.contains("--simbuild-xctest") {
                    let tests = simbuildTests(ProcessInfo.processInfo.environment["SIMBUILD_TEST_FILTER"] ?? "")
                    if tests.isEmpty { exit(69) }
                    \(ui ? "exit(XCUITestRunner.run(tests))" : "XCTMain(tests, arguments: [CommandLine.arguments[0]])")
                } else {
                    \(usesSwiftTesting ? """
                    // An asynchronous main would give the main actor to another thread on Linux. Code under test may check.
                    Task { await Testing.__swiftPMEntryPoint() as Never }
                    while true { RunLoop.main.run() }
                    """.replacingOccurrences(of: "\n", with: "\n            ") : "exit(69)")
                }
            }
        }

        """
    }
}

extension BuildGraph {
    /// The app that a target of UI tests starts: the one it names, or else the one it depends on.
    public func testedApp(of target: BuildTarget) -> BuildTarget? {
        let name = target.settings.string("TEST_TARGET_NAME"), apps = allTargets.filter { $0.kind == .application }
        if !name.isEmpty, let app = apps.first(where: { $0.name == name && $0.container == target.container }) ?? apps.first(where: { $0.name == name }) { return app }
        return target.dependencies.lazy.compactMap { self.targets[$0.id] }.first { $0.kind == .application }
    }
}

/// What a program of UI tests is told about the apps it can start. XCTestAdditions reads it.
public struct TestedApps: Encodable {
    public struct App: Encodable { public var name: String, bundleIdentifier: String, command: [String], environment: [String: String] }
    public var target: String?
    public var apps: [App] = []

    /// Each app gets a home of its own, empty at first.
    public init(_ products: [BuiltProduct], target: String?, data: String, toolchain: Toolchain) throws {
        let inherited = ProcessInfo.processInfo.environment.filter { !$0.key.hasPrefix("SIMVIEW_") && !$0.key.hasPrefix("SIMBUILD_") }
        for product in products where product.kind == .application && product.executable != nil {
            let name = product.bundleIdentifier.isEmpty ? product.moduleName : product.bundleIdentifier
            let app = try AppLauncher(product: product, dataFolder: data.appending(path: name), toolchain: toolchain)
            try app.prepareContainer(reset: true)
            apps.append(App(name: product.moduleName, bundleIdentifier: name, command: [app.executable], environment: app.environment(inherited)))
            if product.path == target { self.target = name }
        }
        if self.target == nil, apps.count == 1 { self.target = apps[0].bundleIdentifier }
    }
}

/// Puts a test program where it finds the resources of its app and of its own bundle.
public struct TestLauncher {
    public var product: BuiltProduct
    /// Resource bundles of packages, which are built beside the products.
    public var productsFolder: String
    public var hostApp: String?
    public var folder: String

    public init(product: BuiltProduct, productsFolder: String, hostApp: String?, folder: String) {
        self.product = product
        self.productsFolder = productsFolder
        self.hostApp = hostApp
        self.folder = folder
    }

    /// What Xcode sets while tests run. Apps and packages look for these to find out that they are being tested.
    public static func environment(for product: BuiltProduct) -> [String: String] {
        ["XCTestConfigurationFilePath": product.path.deletingPathExtension + ".xctestconfiguration", "XCTestBundlePath": product.path, "XCTestSessionIdentifier": UUID().uuidString]
    }

    /// A stand-in app bundle made of links. Files of the app win, so that `Bundle.main` is what the app expects.
    public func prepare() throws -> String {
        guard let executable = product.executable else { throw SimBuildError("\(product.target) has no tests") }
        let files = FileManager.default
        try? files.removeItem(atPath: folder)
        try files.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let result = folder.appending(path: executable.lastPathComponent)
        // A copy, because the program finds its bundle through its real path.
        try files.copyItem(atPath: executable, toPath: result)
        func link(_ source: String, only suffix: String = "") {
            for name in (try? files.contentsOfDirectory(atPath: source)) ?? [] where name.hasSuffix(suffix) {
                let destination = folder.appending(path: name)
                if !Files.exists(destination) {
                    try? files.createSymbolicLink(atPath: destination, withDestinationPath: source.appending(path: name))
                }
            }
        }
        if let hostApp { link(hostApp) }
        link(product.path)
        link(productsFolder, only: ".bundle")
        return result
    }
}
