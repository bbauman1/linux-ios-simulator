import Foundation
import Testing
@testable import SimBuildCore

@Suite struct ObjCToolchainTests {
    private let folder = NSTemporaryDirectory() + "objc-toolchain-" + UUID().uuidString

    private func toolchain(fetch: [String] = []) -> Toolchain {
        var result = Toolchain()
        result.objcToolchain = folder + "/toolchain.json"
        result.fetchObjcToolchain = fetch
        return result
    }
    private func graph(_ fixture: String) throws -> (BuildGraph, [String]) {
        let path = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path + "/Fixtures/" + fixture
        let graph = try Workspace.load(path, options: LoadOptions(locations: BuildLocations(root: folder + "/out"), readPackages: false))
        return (graph, graph.allTargets.filter { $0.kind == .application }.map(\.id))
    }

    @Test func seesObjectiveCWithoutImports() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        func isObjectiveC(_ text: String) throws -> Bool {
            try text.write(toFile: folder + "/a.m", atomically: true, encoding: .utf8)
            return Toolchain.isObjectiveC(folder + "/a.m")
        }
        #expect(try isObjectiveC("#import \"Runtime.h\"\nUIView *make(id class) {\n  return [[class alloc] init];\n}"))
        #expect(try !isObjectiveC("#include \"numbers.h\"\nint UI_COUNT = 1 * 2;\nint a[4];"))
    }

    @Test func objectiveCNeedsTheOtherCompiler() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let (graph, roots) = try graph("HelloObjC")
        #expect(!roots.isEmpty)
        #expect(throws: SimBuildError.self) { try toolchain().forObjectiveC(graph: graph, roots: roots) }
        #expect(throws: SimBuildError.self) { try toolchain(fetch: ["false"]).forObjectiveC(graph: graph, roots: roots) }
        // The command may have a lot to say, but only its file counts.
        let fetch = ["sh", "-c", "mkdir -p \"$0\"; echo '{\"objcInterop\": true, \"swiftc\": \"other\"}' > \"$0/toolchain.json\"", folder]
        #expect(try toolchain(fetch: fetch).forObjectiveC(graph: graph, roots: roots)?.swiftc == "other")
        let other = try #require(try toolchain().forObjectiveC(graph: graph, roots: roots))
        #expect(try other.forObjectiveC(graph: graph, roots: roots) == nil)
        #expect(try Toolchain().forObjectiveC(graph: graph, roots: roots) == nil)
    }

    /// A time limit ends simbuild with SIGTERM. The setup that it started writes into .sim, so it has to end too.
    @Test func stoppingTakesTheSetupAlong() throws {
        let built = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path
        let program = try #require(try FileManager.default.destinationOfSymbolicLink(atPath: "/proc/self/exe") as String?).deletingLastPathComponent + "/simbuild"
        try #require(FileManager.default.isExecutableFile(atPath: program))
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(atPath: folder) }
        // The setup has a program of its own running, as the compiler is for the real one.
        let setup = "sleep 60 & echo $! > '\(folder)/started.new'; mv '\(folder)/started.new' '\(folder)/started'; wait"
        let settings: [String: Any] = ["objcToolchain": folder + "/objc.json", "fetchObjcToolchain": ["bash", "-c", setup]]
        try JSONSerialization.data(withJSONObject: settings).write(to: URL(fileURLWithPath: folder + "/toolchain.json"))
        let process = Process()
        process.executableURL = URL(fileURLWithPath: program)
        process.arguments = ["build", built + "/Fixtures/HelloObjC", "-o", folder + "/out", "--toolchain", folder + "/toolchain.json"]
        process.standardOutput = FileHandle.nullDevice; process.standardError = FileHandle.nullDevice
        try process.run()
        func wait(_ seconds: Double, until done: () -> Bool) -> Bool {
            let end = Date(timeIntervalSinceNow: seconds)
            while !done() { if Date() > end { return false }; usleep(50_000) }
            return true
        }
        #expect(wait(30) { FileManager.default.fileExists(atPath: folder + "/started") })
        let sleeper = try #require(pid_t(try String(contentsOfFile: folder + "/started", encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)))
        process.terminate()
        #expect(wait(10) { !process.isRunning })
        #expect(process.terminationReason == .uncaughtSignal)
        #expect(wait(5) { kill(sleeper, 0) != 0 })
        kill(sleeper, SIGTERM)
    }

    @Test func swiftAndCDoNot() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        for (name, text) in [("a.swift", "@objc class A {}"), ("b.c", "int b;"), ("empty.m", "// Makes Xcode link this\nint c;\n"),
                             ("mesh.mm", "#include <vector>\n#import \"Mesh.h\"\nstd::vector<int> d;\n")] {
            try text.write(toFile: folder + "/" + name, atomically: true, encoding: .utf8)
        }
        let (loaded, roots) = try self.graph("HelloObjC")
        let target = try #require(loaded.targets[roots[0]])
        target.sources = ["a.swift", "b.c", "empty.m", "mesh.mm"].map { SourceFile(path: folder + "/" + $0) }
        target.dependencies = []
        #expect(Toolchain.objectiveC(in: loaded, roots: roots) == nil)
        // Swift that needs Objective-C's messages
        try "let rows = form.mutableArrayValue(forKey: \"rows\")".write(toFile: folder + "/a.swift", atomically: true, encoding: .utf8)
        #expect(Toolchain.objectiveC(in: loaded, roots: roots)?.file == folder + "/a.swift")
        // A subclass that stock Swift's Foundation doesn't allow, but not a mere use of the class
        try "// class B: NSRegularExpression\nfunc match(_ a: NSRegularExpression, in b: String) {}".write(toFile: folder + "/a.swift", atomically: true, encoding: .utf8)
        #expect(Toolchain.objectiveC(in: loaded, roots: roots) == nil)
        try "public final class Own: NSRegularExpression, @unchecked Sendable {}".write(toFile: folder + "/a.swift", atomically: true, encoding: .utf8)
        #expect(Toolchain.objectiveC(in: loaded, roots: roots)?.file == folder + "/a.swift")
        try "let rows = 1".write(toFile: folder + "/a.swift", atomically: true, encoding: .utf8)
        // Functions that only send messages, as in SQLite.swift
        try "int d(int c) { NSString * key = [NSString new]; return [key length]; }".write(toFile: folder + "/c.m", atomically: true, encoding: .utf8)
        target.sources.append(SourceFile(path: folder + "/c.m"))
        #expect(Toolchain.objectiveC(in: loaded, roots: roots)?.file == folder + "/c.m")
        // A file with only functions, which send messages
        target.sources.removeLast()
        try "#import <Foundation/Foundation.h>\nint d(void) { return 1; }".write(toFile: folder + "/d.m", atomically: true, encoding: .utf8)
        target.sources.append(SourceFile(path: folder + "/d.m"))
        #expect(Toolchain.objectiveC(in: loaded, roots: roots)?.file == folder + "/d.m")
        // C++ with blocks, and a function that catches exceptions, as in AudioKitEX
        target.sources.removeLast()
        try "#import <AudioToolbox/AudioToolbox.h>\nstruct Gain { float g; };\nAURenderObserver watch() { return ^(auto a, auto b, auto c, auto d) {}; }".write(toFile: folder + "/e.mm", atomically: true, encoding: .utf8)
        try "void attempt(void (^a)(void), void (^b)(NSException *)) { @try { a(); } @catch (NSException *e) { b(e); } }".write(toFile: folder + "/f.m", atomically: true, encoding: .utf8)
        target.sources += ["e.mm", "f.m"].map { SourceFile(path: folder + "/" + $0) }
        #expect(Toolchain.objectiveC(in: loaded, roots: roots) == nil)
        try "void say(NSException *e) { log([e reason]); }".write(toFile: folder + "/f.m", atomically: true, encoding: .utf8)
        #expect(Toolchain.objectiveC(in: loaded, roots: roots)?.file == folder + "/f.m")
    }

    /// Zavala's only Objective-C is the protocol of its Mac part, in the header that its bridging header imports.
    @Test func aProtocolInABridgingHeaderNeedsIt() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        func write(_ text: String, _ name: String) throws { try text.write(toFile: folder + "/" + name, atomically: true, encoding: .utf8) }
        try write("let a = 1", "a.swift")
        try write("// @protocol in words\n#include \"Part.h\"\n", "Bridge.h")
        try write("int part(void);\n", "Part.h")
        let (loaded, roots) = try self.graph("HelloObjC"), old = try #require(loaded.targets[roots[0]])
        let table = SettingsTable(["SRCROOT": folder, "SWIFT_OBJC_BRIDGING_HEADER": "Bridge.h"])
        let target = BuildTarget(id: old.id, name: old.name, kind: old.kind, container: old.container, settings: SettingsScope(context: old.settings.context, layers: [table]))
        target.sources = [SourceFile(path: folder + "/a.swift")]
        loaded.targets[old.id] = target
        #expect(Toolchain.objectiveC(in: loaded, roots: roots) == nil)
        try write("#import <Foundation/Foundation.h>\n@protocol Part <NSObject>\n- (void)start;\n@end\n", "Part.h")
        #expect(Toolchain.objectiveC(in: loaded, roots: roots)?.file == folder + "/Part.h")
    }
}
