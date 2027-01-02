import Foundation
import Testing
@testable import SimBuildCore

@Suite struct BuildRuleTests {
    private let project = #"""
    // !$*UTF8*$!
    { archiveVersion = 1; objectVersion = 56; rootObject = P; objects = {
      P = {isa = PBXProject; buildConfigurationList = L; mainGroup = G; targets = (T); };
      L = {isa = XCConfigurationList; buildConfigurations = (C); defaultConfigurationName = Debug; };
      C = {isa = XCBuildConfiguration; name = Debug; buildSettings = {SDKROOT = iphoneos; PRODUCT_NAME = Rules; GENERATE_INFOPLIST_FILE = YES; }; };
      G = {isa = PBXGroup; children = (F1, F2, F3, F4); sourceTree = "<group>"; };
      F1 = {isa = PBXFileReference; path = main.swift; sourceTree = "<group>"; };
      F2 = {isa = PBXFileReference; path = Colors.words; sourceTree = "<group>"; };
      F3 = {isa = PBXFileReference; path = Warm.ci.metal; sourceTree = "<group>"; };
      F4 = {isa = PBXFileReference; path = Plain.metal; sourceTree = "<group>"; };
      B1 = {isa = PBXBuildFile; fileRef = F1; }; B2 = {isa = PBXBuildFile; fileRef = F2; };
      B3 = {isa = PBXBuildFile; fileRef = F3; }; B4 = {isa = PBXBuildFile; fileRef = F4; };
      S = {isa = PBXSourcesBuildPhase; files = (B1, B2, B3, B4); };
      R1 = {isa = PBXBuildRule; compilerSpec = com.apple.compilers.proxy.script; filePatterns = "*.words"; fileType = pattern.proxy; inputFiles = ();
            outputFiles = ("$(DERIVED_FILE_DIR)/$(INPUT_FILE_BASE).swift"); script = "echo \"let words = \\\"$(cat \"$INPUT_FILE_PATH\")\\\"\" > \"$SCRIPT_OUTPUT_FILE_0\""; };
      R2 = {isa = PBXBuildRule; compilerSpec = com.apple.compilers.proxy.script; filePatterns = "*.ci.metal"; fileType = pattern.proxy; inputFiles = ();
            outputFiles = ("$(DERIVED_FILE_DIR)/$(INPUT_FILE_BASE).air"); script = "xcrun metal -c $MTL_HEADER_SEARCH_PATHS -fcikernel \"${INPUT_FILE_PATH}\" -o \"${SCRIPT_OUTPUT_FILE_0}\"\n"; };
      R3 = {isa = PBXBuildRule; compilerSpec = com.apple.compilers.proxy.script; filePatterns = "*.ci.air"; fileType = pattern.proxy; inputFiles = ();
            outputFiles = ("$(METAL_LIBRARY_OUTPUT_DIR)/$(INPUT_FILE_BASE).metallib"); script = "/usr/bin/xcrun metallib -cikernel \"${INPUT_FILE_PATH}\" -o \"${SCRIPT_OUTPUT_FILE_0}\"\n"; };
      R4 = {isa = PBXBuildRule; compilerSpec = com.apple.compilers.proxy.script; filePatterns = "*.plist"; fileType = pattern.proxy; inputFiles = ();
            outputFiles = ("$(DERIVED_FILE_DIR)/x"); script = "plutil -lint \"$INPUT_FILE_PATH\""; };
      T = {isa = PBXNativeTarget; name = Rules; productType = "com.apple.product-type.application"; buildConfigurationList = L; buildPhases = (S); buildRules = (R1, R2, R3, R4); dependencies = (); };
    }; }
    """#

    @Test func givesFilesToTheProjectsScripts() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("rules-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.createDirectory(atPath: folder + "/Rules.xcodeproj", withIntermediateDirectories: true)
        for (name, text) in ["Rules.xcodeproj/project.pbxproj": project, "main.swift": "print(words)", "Colors.words": "red green", "Warm.ci.metal": "", "Plain.metal": ""] {
            try text.write(toFile: folder + "/" + name, atomically: true, encoding: .utf8)
        }
        var tools = Toolchain()
        tools.metalCompiler = ["/bin/metalc"]
        let load = LoadOptions(locations: BuildLocations(root: folder + "/out"), toolchain: tools, readPackages: false)
        let graph = try Workspace.load(folder + "/Rules.xcodeproj", options: load)
        let target = try #require(graph.targets["Rules/Rules"])
        let plan = try Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild")).plan(targets: [target.id])
        func task(_ name: String) throws -> BuildTask { try #require(plan.tasks.first { $0.description == name }, "\(name) in \(plan.tasks.map(\.description))") }

        // The made Swift file is compiled, the kernels' library lands in the app, and other shaders go the usual way.
        let words = try task("Process Colors.words for Rules")
        let source = try #require(words.outputs.first { $0.hasSuffix("/Colors.swift") })
        #expect(target.sources.contains { $0.path == source })
        let air = try #require(task("Process Warm.ci.metal for Rules").outputs.first { $0.hasSuffix("/Warm.ci.air") })
        let library = try task("Process Warm.ci.air for Rules")
        #expect(library.inputs.contains(air) && library.outputs.contains { $0.hasSuffix("/Rules.app/Warm.ci.metallib") })
        #expect(try task("Compile Metal shaders of Rules").command.last == folder + "/Plain.metal")
        #expect(plan.diagnostics.contains { $0.message.contains("the build rule for *.plist was not run; it uses plutil") })

        let last = library.command, place = try #require(last.firstIndex(of: "--spec")).advanced(by: 1)
        #expect(try String(contentsOfFile: last[place].replacingOccurrences(of: ".json", with: ".sh"), encoding: .utf8).hasPrefix("xcrun metallib"))

        // The first script, as the build runs it
        let command = words.command, spec = try #require(command.firstIndex(of: "--spec")).advanced(by: 1)
        try ToolSteps.runScript(spec: command[spec], stamp: folder + "/stamp")
        #expect(try String(contentsOfFile: source, encoding: .utf8) == "let words = \"red green\"\n")
    }

    @Test func standsInForAppleMetalTools() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("metal-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.createDirectory(atPath: folder + "/Headers", withIntermediateDirectories: true)
        for name in ["A.ci.metal", "B.ci.metal"] { try "".write(toFile: folder + "/" + name, atomically: true, encoding: .utf8) }
        func command(_ text: String) throws -> [String]? { try MetalTools.command(splitWords(text), compiler: ["metalc"], directory: folder) }
        #expect(try command("-sdk iphoneos metal -c Headers -fcikernel A.ci.metal -o A.air") == nil)
        #expect(try command("metal -c -DFAST=1 -gline-tables-only B.ci.metal -o B.air") == nil)
        #expect(try command("metallib --cikernel A.air B.air -o All.metallib") == ["metalc", "-I", folder + "/Headers", "-fcikernel", "-D", "FAST=1", "-o", folder + "/All.metallib", folder + "/A.ci.metal", folder + "/B.ci.metal"])
        #expect(try command("metal A.ci.metal -o A.metallib") == ["metalc", "-o", folder + "/A.metallib", folder + "/A.ci.metal"])
        #expect(throws: SimBuildError.self) { try command("actool x") }
        #expect(throws: SimBuildError.self) { try command("metallib A.ci.metal") }
        #expect(MacTools.used(in: "xcrun -sdk iphoneos metal -c a.metal") == [] && MacTools.used(in: "xcrun actool x") == ["xcrun", "actool"])
    }
}
