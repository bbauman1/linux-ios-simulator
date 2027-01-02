#!/bin/bash
# Writes <.sim folder>/toolchain.json, which tells simbuild where everything is. The paths in it are absolute, so it is
# written where the folder will be used: by setup.sh, or by install.sh for a ready-made package.
set -euo pipefail
sim=$(realpath "$1")
fonts=$sim/fonts; [ -d "$fonts" ] || fonts=$sim/build/rendering/fonts
headers=$(dirname "$sim")/xcode-build/runtime/umbrella-headers
support=$(dirname "$sim")/xcode-build/runtime/compiled-libraries/support.c
metal=$(dirname "$sim")/objc-frameworks/metal/metalc
# modules/uikit has a copy of SwiftUI and the frameworks.
# GRDB is built as for Linux, but with its publishers. So it sees Combine and nothing else of the simulator.
mkdir -p "$sim/modules/combine"; ln -sfn ../uikit/Combine.swiftmodule "$sim/modules/combine/Combine.swiftmodule"
cat > "$sim/toolchain.json" <<JSON
{
  "swiftc": "$sim/swift/usr/bin/swiftc",
  "hostSwift": "$sim/swift/usr/bin/swift",
  "hostSwiftc": "$sim/swift/usr/bin/swiftc",
  "moduleSearchPaths": ["$sim/modules/uikit", "$sim/modules/os"],
  "librarySearchPaths": ["$sim/modules/uikit", "$sim/modules/os"],
  "implicitImports": ["FoundationNetworking", "FoundationXML", "CoreFoundation", "CoreGraphics", "os_lock", "FoundationAdditions", "_CombineNames", "Security"],
  "foundationSources": ["$sim/modules/uikit/shadow/FoundationShadow.swift"],
  "headerSearchPaths": ["$headers", "$sim/modules/uikit", "$sim/modules/uikit/darwin/headers"],
  "linuxPackages": ["async-http-client", "async-kit", "console-kit", "grdb.swift", "multipart-kit", "opencombine", "routing-kit", "swift-atomics", "swift-log", "swift-nio", "swift-nio-extras", "swift-nio-http2", "swift-nio-ssl", "swift-nio-transport-services", "swift-numerics", "swift-system", "vapor", "websocket-kit", "xctest-dynamic-overlay", "zipfoundation"],
  "linuxPackageModulePaths": { "grdb.swift": ["$sim/modules/combine"] },
  "pluralStrings": false,
  "objcToolchain": "$sim/objc/toolchain.json",
  "fetchObjcToolchain": ["$(dirname "$sim")/scripts/get-objc-compiler.sh", "$sim"],
  "bazelReader": ["python3", "-I", "$(dirname "$sim")/scripts/read-bazel.py"],
  "xcodeGen": ["$(dirname "$sim")/scripts/get-xcodegen.sh", "$sim"],
  "runtimeLibraryPaths": ["$sim/foundation", "$sim/render/lib", "$sim/symbols/lib", "$sim/swift/usr/lib/swift/linux", "$sim/gnustep/lib"],
  "modulePathsWhenImported": {
    "Darwin": ["$sim/modules/uikit/darwin/include"], "MachO": ["$sim/modules/uikit/darwin/include"],
    "ObjectiveC": ["$sim/modules/uikit/objectivec/include"]
  },
  "swiftFlags": ["-D", "TAPSIM", "-enable-experimental-feature", "SymbolLinkageMarkers", "-Xfrontend", "-enable-cross-import-overlays",
    "-plugin-path", "$sim/foundation/plugins", "-plugin-path", "$sim/modules/uikit/plugins", "-plugin-path", "$sim/modules/swiftui/plugins"],
  "sourceRewriter": ["$sim/modules/uikit/simrewrite", "--selectors", "$sim/modules/uikit/selectors.json"],
  "metalCompiler": ["env", "CLANG=$sim/swift/usr/bin/clang", "CLANGXX=$sim/swift/usr/bin/clang++", "python3", "-I", "$metal"],
  "compiledLibrarySupport": "$support",
  "environment": {
    "TAPSIM_METALC": "$metal",
    "TAPSIM_CLANG": "$sim/swift/usr/bin/clang",
    "SWIFTUI_HOST": "$sim/modules/swiftui/libSimRenderHost.so",
    "SIMRENDER_FONT_PATH": "/usr/share/fonts:$fonts"
  }
}
JSON
