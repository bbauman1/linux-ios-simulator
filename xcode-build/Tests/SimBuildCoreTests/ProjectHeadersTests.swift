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
      G = { isa = PBXGroup; sourceTree = "<group>"; children = (V, S); };
      V = { isa = PBXGroup; path = Vendor; sourceTree = "<group>"; children = (H); };
      H = { isa = PBXFileReference; lastKnownFileType = sourcecode.c.h; path = Effects.h; sourceTree = "<group>"; };
      S = { isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = App.swift; sourceTree = "<group>"; };
      T = { isa = PBXNativeTarget; name = App; productType = "com.apple.product-type.application"; buildConfigurationList = L; buildPhases = (B); };
      B = { isa = PBXSourcesBuildPhase; files = (F); };
      F = { isa = PBXBuildFile; fileRef = S; };
      L = { isa = XCConfigurationList; buildConfigurations = (C); defaultConfigurationName = Debug; };
      C = { isa = XCBuildConfiguration; name = Debug; buildSettings = { SDKROOT = iphoneos; }; };
    }; }
    """.write(toFile: folder + "/App.xcodeproj/project.pbxproj", atomically: true, encoding: .utf8)
    let graph = try Workspace.load(folder, options: LoadOptions(locations: BuildLocations(root: folder + "/out"), toolchain: Toolchain(), readPackages: false))
    let target = try #require(graph.allTargets.first { $0.name == "App" })
    #expect(target.headers.isEmpty && target.projectHeaders.map(\.lastPathComponent) == ["Effects.h"])
    #expect(target.projectHeaders.first?.hasSuffix("/Vendor/Effects.h") == true)
}
