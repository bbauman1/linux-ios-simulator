import Foundation
import Testing
@testable import SimBuildCore

private let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/Sampler").path

/// The sample project again, as Xcode 27.2 writes projects.
private let sampler = #"""
{
  "configurations": ["Debug", "Release"], // both have the same settings unless a condition names one
  "default-configuration": "Release",
  "localizations": { "development": "en" },
  "packages": [{ "path": "Packages/Greeter" }],
  "files": [
    {
      "kind": "folder", "path": "App", "target-membership": ["Sampler"],
      "membership-exceptions": [{ "target": "Sampler", "exclusions": ["Info.plist", "Views/Excluded.swift"] }],
    },
    {
      "kind": "group", "path": "Kit",
      "children": [
        { "path": "Kit.swift", "target-membership": ["Kit/compile-sources"] },
        { "path": "helpers.c", "target-membership": [{ "build-phase": "Kit/compile-sources", "arguments": "-Wall -DKIT=1" }] },
      ],
    },
    { "kind": "group", "path": "Config", "children": [{ "path": "App.xcconfig" }] },
    { "path": "<USER:DERIVED_FILE_DIR>/Generated.swift", "target-membership": [["Sampler", "compile-sources"]] },
    { "kind": "folder", "path": "SamplerTests", "target-membership": ["SamplerTests"] },
    {
      "kind": "group", "name": "Products",
      "children": [
        { "path": "<PRODUCTS>/Sampler.app", "type": "wrapper.application" },
        {
          "path": "<PRODUCTS>/Kit.framework", "type": "wrapper.framework",
          "target-membership": ["Sampler/frameworks", { "build-phase": "Sampler/copy/Embed Frameworks", "code-sign-on-copy": true }],
        },
      ],
    },
  ],
  "targets": [
    {
      "name": "Sampler", "product-type": "application", "product": "Products/Sampler.app",
      "build-phases": [
        {
          "kind": "script", "name": "Generate code",
          "script": ["echo \"enum Generated { static let value = \\\"$(wc -w < \"$SCRIPT_INPUT_FILE_0\" | tr -d ' ') words for $PRODUCT_NAME\\\" }\" > \"$SCRIPT_OUTPUT_FILE_0\"", ""],
          "input-paths": ["$(SRCROOT)/App/Data/words.txt"], "output-paths": ["$(DERIVED_FILE_DIR)/Generated.swift"],
        },
        "compile-sources", "frameworks",
        { "kind": "copy", "name": "Embed Frameworks", "bundle-base-path": "frameworks-directory" },
      ],
      "dependencies": ["Kit"],
      "package-product-members": [{ "product-name": "Greeter", "package": "greeter", "build-phase": { "build-phase": "frameworks" } }],
      "specialized-configurations": [{ "name": "Debug", "file": "Config/App.xcconfig" }, { "name": "Release", "file": "Config/App.xcconfig" }],
      "build-settings": {
        "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME[config=Debug]": "Accent",
        "ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS[config=Debug]": "YES",
        "CURRENT_PROJECT_VERSION[config=Debug]": "3",
        "GENERATE_INFOPLIST_FILE": "YES",
        "INFOPLIST_FILE": "App/Info.plist",
        "INFOPLIST_KEY_UILaunchScreen_Generation[config=Debug]": "YES",
        "INFOPLIST_KEY_UISupportedInterfaceOrientations[config=Debug]": "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft",
        "MARKETING_VERSION": "1.2",
        "PRODUCT_NAME[config=Debug]": "$(TARGET_NAME)",
      },
    },
    {
      "name": "Kit", "product-type": "framework", "product": "Products/Kit.framework", "build-phases": ["compile-sources"],
      "build-settings": { "GENERATE_INFOPLIST_FILE": "YES", "PRODUCT_BUNDLE_IDENTIFIER": "dev.simulator.kit" },
    },
    {
      "name": "SamplerTests", "product-type": "bundle.unit-test", "build-phases": ["compile-sources"], "dependencies": ["Sampler"],
      "build-settings": {
        "BUNDLE_LOADER": "$(TEST_HOST)", "GENERATE_INFOPLIST_FILE": "YES", "PRODUCT_BUNDLE_IDENTIFIER": "dev.simulator.sampler.tests",
        "PRODUCT_NAME": "$(TARGET_NAME)", "TEST_HOST": "$(BUILT_PRODUCTS_DIR)/Sampler.app/Sampler",
      },
    },
  ],
  /* Settings of the project. */
  "build-settings": {
    "ENABLE_TESTABILITY[config=Debug]": "YES",
    "HEADER_SEARCH_PATHS[config=Debug]": ["$(inherited)", "\"$(SRCROOT)/Kit/**\""],
    "HEADER_SEARCH_PATHS[config=Release]": "$(SRCROOT)/Kit/**",
    "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
    "SDKROOT": "iphoneos",
    "SWIFT_ACTIVE_COMPILATION_CONDITIONS[config=Debug]": "DEBUG",
    "SWIFT_COMPILATION_MODE[config=Release]": "wholemodule",
    "SWIFT_OPTIMIZATION_LEVEL[config=Debug]": "-Onone",
    "SWIFT_VERSION": "5.0",
  },
}
"""#

@Suite struct JSONProjectTests {
    /// Both forms of the project must give the same targets, down to every setting, file and flag.
    @Test func readsTheSameProjectFromBothFormats() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("json-project-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let copy = folder.appendingPathComponent("Sampler")
        try FileManager.default.copyItem(at: URL(fileURLWithPath: fixture), to: copy)

        func describe() throws -> [String] {
            let options = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: folder.appendingPathComponent("out").path))
            let graph = try Workspace.load(copy.path, options: options)
            #expect(graph.diagnostics.all.isEmpty)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
            return try ["Sampler", "Kit", "SamplerTests"].map { name in
                let target = try graph.target(named: name)
                #expect(SwiftFeatures.flags(target.settings).contains("-enable-bare-slash-regex"), "Xcode's default")
                return try String(decoding: encoder.encode(TargetDescription(target)), as: UTF8.self)
                    + target.settings.names.map { "\n\($0) = \(target.settings.string($0))" }.joined()
            }
        }
        let old = try describe()
        try FileManager.default.removeItem(at: copy.appendingPathComponent("Sampler.xcodeproj/project.pbxproj"))
        try sampler.write(to: copy.appendingPathComponent("Sampler.xcodeproj/project.xcproj"), atomically: true, encoding: .utf8)
        let new = try describe()
        for (a, b) in zip(old, new) where a != b {
            let (left, right) = (a.components(separatedBy: "\n"), b.components(separatedBy: "\n"))
            Issue.record("only in pbxproj: \(left.filter { !right.contains($0) }), only in xcproj: \(right.filter { !left.contains($0) })")
        }
    }

    @Test func namesWhatItCannotRead() {
        let data = Data(#"{ "required-capabilities": ["holograms"] }"#.utf8)
        #expect { try JSONProject.read(data, directory: "/") } throws: { "\($0)".contains("holograms") }
    }

    @Test func keepsTextThatLooksLikeComments() throws {
        let data = Data(#"{ "configurations": ["Debug"], "build-settings": { "A": "https://x.test/a,}", "B": "say \"/* hi */\",]", }, }"#.utf8)
        let read = try JSONProject.read(data, directory: "/")
        let settings = read.objects.values.first { $0["isa"]?.string == "XCBuildConfiguration" }?["buildSettings"]?.dictionary
        #expect(settings?["A"]?.string == "https://x.test/a,}")
        #expect(settings?["B"]?.string == #"say "/* hi */",]"#)
    }
}
