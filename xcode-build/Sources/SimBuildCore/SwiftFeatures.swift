import Foundation

/// Build settings that turn into Swift compiler flags. The names and defaults follow the open
/// source swift-build project's Swift.xcspec.
enum SwiftFeatures {
    private static let upcoming: [(setting: String, feature: String, includedInSwift6: Bool, approachable: Bool)] = [
        ("CONCISE_MAGIC_FILE", "ConciseMagicFile", true, false),
        ("FORWARD_TRAILING_CLOSURES", "ForwardTrailingClosures", true, false),
        ("DEPRECATE_APPLICATION_MAIN", "DeprecateApplicationMain", true, false),
        ("IMPORT_OBJC_FORWARD_DECLS", "ImportObjcForwardDeclarations", true, false),
        ("DISABLE_OUTWARD_ACTOR_ISOLATION", "DisableOutwardActorInference", true, true),
        ("ISOLATED_DEFAULT_VALUES", "IsolatedDefaultValues", true, false),
        ("GLOBAL_CONCURRENCY", "GlobalConcurrency", true, false),
        ("INFER_SENDABLE_FROM_CAPTURES", "InferSendableFromCaptures", true, true),
        ("IMPLICIT_OPEN_EXISTENTIALS", "ImplicitOpenExistentials", true, false),
        ("REGION_BASED_ISOLATION", "RegionBasedIsolation", true, false),
        ("DYNAMIC_ACTOR_ISOLATION", "DynamicActorIsolation", true, false),
        ("NONFROZEN_ENUM_EXHAUSTIVITY", "NonfrozenEnumExhaustivity", true, false),
        ("GLOBAL_ACTOR_ISOLATED_TYPES_USABILITY", "GlobalActorIsolatedTypesUsability", true, true),
        ("INTERNAL_IMPORTS_BY_DEFAULT", "InternalImportsByDefault", false, false),
        ("MEMBER_IMPORT_VISIBILITY", "MemberImportVisibility", false, false),
        ("EXISTENTIAL_ANY", "ExistentialAny", false, false),
        ("INFER_ISOLATED_CONFORMANCES", "InferIsolatedConformances", false, true),
        ("NONISOLATED_NONSENDING_BY_DEFAULT", "NonisolatedNonsendingByDefault", false, true),
    ]

    static func flags(_ settings: SettingsScope) -> [String] {
        var result: [String] = []
        let isSwift6 = settings.string("SWIFT_VERSION").hasPrefix("6")
        let approachable = settings.bool("SWIFT_APPROACHABLE_CONCURRENCY")
        for item in upcoming where !(isSwift6 && item.includedInSwift6) {
            let value = settings.string("SWIFT_UPCOMING_FEATURE_" + item.setting)
            if value.uppercased() == "MIGRATE" { result += ["-enable-upcoming-feature", item.feature + ":migrate"] }
            else if value.uppercased() == "YES" || (value.isEmpty && approachable && item.approachable) {
                result += ["-enable-upcoming-feature", item.feature]
            }
        }
        let concurrency = settings.string("SWIFT_STRICT_CONCURRENCY")
        if !concurrency.isEmpty, !isSwift6 { result.append("-strict-concurrency=" + concurrency) }
        if settings.string("SWIFT_DEFAULT_ACTOR_ISOLATION") == "MainActor" { result += ["-default-isolation", "MainActor"] }
        if settings.string("SWIFT_OBJC_INTEROP_MODE") == "objcxx" { result.append("-cxx-interoperability-mode=default") }
        if settings.bool("SWIFT_STRICT_MEMORY_SAFETY") { result.append("-strict-memory-safety") }
        // On unless a project turns it off, as in Xcode
        if settings.string("SWIFT_ENABLE_BARE_SLASH_REGEX").isEmpty || settings.bool("SWIFT_ENABLE_BARE_SLASH_REGEX"), !isSwift6 { result.append("-enable-bare-slash-regex") }
        result += ["-enable-experimental-feature", "AnyAppleOSAvailability"]  // Xcode 27's compiler knows `anyAppleOS` without it
        return result
    }
}

enum Templates {
    static func moduleMap(_ name: String, umbrella: String, isFolder: Bool, framework: Bool, swiftHeader: String?, first: String? = nil, headers: [String] = []) -> String {
        // Clang reads an umbrella header before all others, whatever the order here. So with a header that has to come first, all are listed.
        let main = headers.isEmpty ? "umbrella \(isFolder ? "" : "header ")\"\(umbrella)\"" : ([umbrella] + headers).map { "header \"\($0)\"" }.joined(separator: "\n  ")
        var text = """
        \(framework ? "framework " : "")module \(name) {
        \(first.map { "  header \"\($0)\"\n" } ?? "")  \(main)
          export *
        \(framework ? "  module * { export * }\n" : "")}

        """
        if let swiftHeader {
            text += """

            module \(name).Swift {
              header "\(swiftHeader)"
              requires objc
            }

            """
        }
        return text
    }

    /// The bytes of `.embedInCode` resources, as SwiftPM offers them.
    static func embedded(_ files: [String]) -> String {
        "struct PackageResources {\n" + files.map { path in
            "    static let \(c99Identifier(path.lastPathComponent)): [UInt8] = [\((FileManager.default.contents(atPath: path) ?? Data()).map(String.init).joined(separator: ","))]\n"
        }.joined() + "}\n"
    }

    /// `Bundle.module`, which SwiftPM would otherwise generate.
    /// The same for the Objective-C code of a package.
    static func objcBundleAccessor(_ name: String) -> (header: String, source: String) {
        let function = c99Identifier(name) + "_SWIFTPM_MODULE_BUNDLE"
        return ("""
        #pragma once
        #ifdef __OBJC__
        #import <Foundation/Foundation.h>
        #ifdef __cplusplus
        extern "C"
        #endif
        NSBundle *\(function)(void);
        #define SWIFTPM_MODULE_BUNDLE \(function)()
        #endif

        """, """
        #import <Foundation/Foundation.h>

        NSBundle *\(function)(void) {
          static NSBundle *bundle;
          static dispatch_once_t once;
          dispatch_once(&once, ^{
            NSBundle *main = [NSBundle mainBundle];
            for (NSString *place in @[ main.resourcePath ?: @"", main.bundlePath ?: @"", main.executablePath.stringByDeletingLastPathComponent ?: @"" ]) {
              NSString *path = [place stringByAppendingPathComponent:@\(swiftLiteral(name + ".bundle"))];
              if ([[NSFileManager defaultManager] fileExistsAtPath:path]) { bundle = [NSBundle bundleWithPath:path]; break; }
            }
          });
          return bundle;
        }

        """)
    }

    static func bundleAccessor(_ name: String) -> String {
        """
        import Foundation

        private final class BundleFinder {}

        extension Foundation.Bundle {
            /// Resources of this package target.
            nonisolated static let module: Bundle = {
                let name = \(swiftLiteral(name + ".bundle"))
                let places = [Bundle.main.resourceURL, Bundle(for: BundleFinder.self).resourceURL, Bundle.main.bundleURL,
                              Bundle.main.executableURL?.deletingLastPathComponent()]
                for place in places {
                    if let url = place?.appendingPathComponent(name), let bundle = Bundle(url: url) as Bundle? { return bundle }
                }
                fatalError("cannot find \\(name)")
            }()
        }

        """
    }
}
