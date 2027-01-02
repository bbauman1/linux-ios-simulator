import Foundation
import Testing
@testable import SimBuildCore

/// As in Xcode, a target finds a header that is only in the project's navigator, in any folder.
@Test func targetsFindHeadersOfTheProject() throws {
    let folder = NSTemporaryDirectory() + "headers-" + UUID().uuidString
    defer { try? FileManager.default.removeItem(atPath: folder) }
    try FileManager.default.createDirectory(atPath: folder + "/App.xcodeproj", withIntermediateDirectories: true)
    try """
    // !$*UTF8*$!
    { archiveVersion = 1; objectVersion = 50; rootObject = P; objects = {
      P = { isa = PBXProject; buildConfigurationList = L; mainGroup = G; targets = (T); };
      G = { isa = PBXGroup; sourceTree = "<group>"; children = (V, S, Y); };
      Y = { isa = PBXFileSystemSynchronizedRootGroup; path = Synced; sourceTree = "<group>"; exceptions = (X); };
      X = { isa = PBXFileSystemSynchronizedBuildFileExceptionSet; target = T; membershipExceptions = ("Inner/Bar+Private.h"); };
      V = { isa = PBXGroup; path = Vendor; sourceTree = "<group>"; children = (H); };
      H = { isa = PBXFileReference; lastKnownFileType = sourcecode.c.h; path = Effects.h; sourceTree = "<group>"; };
      S = { isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = App.swift; sourceTree = "<group>"; };
      T = { isa = PBXNativeTarget; name = App; productType = "com.apple.product-type.application"; buildConfigurationList = L; buildPhases = (B); fileSystemSynchronizedGroups = (Y); };
      B = { isa = PBXSourcesBuildPhase; files = (F); };
      F = { isa = PBXBuildFile; fileRef = S; };
      L = { isa = XCConfigurationList; buildConfigurations = (C); defaultConfigurationName = Debug; };
      C = { isa = XCBuildConfiguration; name = Debug; buildSettings = { SDKROOT = iphoneos; }; };
    }; }
    """.write(toFile: folder + "/App.xcodeproj/project.pbxproj", atomically: true, encoding: .utf8)
    try Files.writeIfChanged("", to: folder + "/Synced/Inner/Bar+Private.h")
    try Files.writeIfChanged("", to: folder + "/Synced/Bar.h")
    let graph = try Workspace.load(folder, options: LoadOptions(locations: BuildLocations(root: folder + "/out"), toolchain: Toolchain(), readPackages: false))
    let target = try #require(graph.allTargets.first { $0.name == "App" })
    #expect(target.headers.map(\.path.lastPathComponent) == ["Bar.h"])
    #expect(target.projectHeaders.map(\.lastPathComponent) == ["Bar.h", "Bar+Private.h", "Effects.h"])  // also the one that the target leaves out
    #expect(target.projectHeaders.last?.hasSuffix("/Vendor/Effects.h") == true)
}

/// A tool for the Mac that a script of the app runs is built, and goes where Xcode puts what is for the Mac. One that no script runs isn't.
@Test func toolsThatScriptsRunAreBuilt() throws {
    let folder = NSTemporaryDirectory() + "tools-" + UUID().uuidString
    defer { try? FileManager.default.removeItem(atPath: folder) }
    try Files.writeIfChanged("print(1)\n", to: folder + "/main.swift")
    try Files.writeIfChanged("@main struct App { static func main() {} }\n", to: folder + "/App.swift")
    try Files.writeIfChanged("""
    // !$*UTF8*$!
    { archiveVersion = 1; objectVersion = 50; rootObject = P; objects = {
      P = { isa = PBXProject; buildConfigurationList = L; mainGroup = G; targets = (T, M, N); };
      G = { isa = PBXGroup; sourceTree = "<group>"; children = (S, MS); };
      S = { isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = App.swift; sourceTree = "<group>"; };
      MS = { isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = main.swift; sourceTree = "<group>"; };
      T = { isa = PBXNativeTarget; name = App; productType = "com.apple.product-type.application"; buildConfigurationList = L; buildPhases = (B, R); dependencies = (DM, DN); };
      B = { isa = PBXSourcesBuildPhase; files = (F); };
      F = { isa = PBXBuildFile; fileRef = S; };
      R = { isa = PBXShellScriptBuildPhase; name = Make; shellPath = /bin/sh; inputPaths = ("$(BUILD_DIR)/$(CONFIGURATION)/Maker"); outputPaths = ("$(DERIVED_FILE_DIR)/made.txt"); shellScript = ("$SCRIPT_INPUT_FILE_0 > $SCRIPT_OUTPUT_FILE_0", ""); };
      DM = { isa = PBXTargetDependency; target = M; };
      DN = { isa = PBXTargetDependency; target = N; };
      M = { isa = PBXNativeTarget; name = Maker; productType = "com.apple.product-type.tool"; buildConfigurationList = ML; buildPhases = (MB); };
      N = { isa = PBXNativeTarget; name = Checker; productType = "com.apple.product-type.tool"; buildConfigurationList = ML; buildPhases = (MB); };
      MB = { isa = PBXSourcesBuildPhase; files = (MF); };
      MF = { isa = PBXBuildFile; fileRef = MS; };
      L = { isa = XCConfigurationList; buildConfigurations = (C); defaultConfigurationName = Debug; };
      C = { isa = XCBuildConfiguration; name = Debug; buildSettings = { SDKROOT = iphoneos; OTHER_LDFLAGS = "-liconv -lc++"; PRODUCT_BUNDLE_IDENTIFIER = "$(MY_IDENTIFIER)"; GENERATE_INFOPLIST_FILE = YES; PRODUCT_NAME = "$(TARGET_NAME)"; }; };
      ML = { isa = XCConfigurationList; buildConfigurations = (MC); defaultConfigurationName = Debug; };
      MC = { isa = XCBuildConfiguration; name = Debug; buildSettings = { SDKROOT = macosx; SUPPORTED_PLATFORMS = macosx; PRODUCT_NAME = "$(TARGET_NAME)"; }; };
    }; }
    """, to: folder + "/App.xcodeproj/project.pbxproj")
    let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "build", folder, "--target", "App", "-o", folder + "/out"])
    #expect(result.status == 0, "\(result.output) \(result.errors)")
    #expect(FileManager.default.fileExists(atPath: folder + "/out/Products/Debug/Maker") && !FileManager.default.fileExists(atPath: folder + "/out/Products/Debug/Checker"))
    #expect(NSDictionary(contentsOfFile: folder + "/out/Products/Debug-iphonesimulator/App.app/Info.plist")?["CFBundleIdentifier"] as? String == "tapsim.App")
    #expect(Files.allFiles(folder + "/out").first { $0.hasSuffix("/made.txt") }.flatMap(readText) == "1\n")
}
