import Foundation

public struct BuildLocations: Sendable {
    public var root: String
    public init(root: String) { self.root = standardize(root) }
    public var products: String { root.appending(path: "Products") }
    public var intermediates: String { root.appending(path: "Intermediates") }
    public var packages: String { root.appending(path: "SourcePackages") }
    public func products(_ configuration: String) -> String {
        products.appending(path: "\(configuration)-iphonesimulator")
    }
}

/// The part of Xcode's defaults that project settings, scripts and Info.plist files refer to.
enum DefaultSettings {
    static let scalars: Set<String> = [
        "SRCROOT", "SOURCE_ROOT", "PROJECT_DIR", "PROJECT_FILE_PATH", "PROJECT_NAME", "TARGET_NAME", "TARGETNAME",
        "PRODUCT_NAME", "BUILD_DIR", "BUILD_ROOT", "SYMROOT", "OBJROOT", "BUILT_PRODUCTS_DIR", "TARGET_BUILD_DIR",
        "CONFIGURATION_BUILD_DIR", "CONFIGURATION_TEMP_DIR", "TARGET_TEMP_DIR", "TEMP_DIR", "DERIVED_FILE_DIR",
        "DERIVED_SOURCES_DIR", "DERIVED_DATA_DIR", "WRAPPER_NAME", "EXECUTABLE_NAME", "EXECUTABLE_PATH",
        "FULL_PRODUCT_NAME", "CONTENTS_FOLDER_PATH", "INFOPLIST_FILE", "INFOPLIST_PATH",
        "UNLOCALIZED_RESOURCES_FOLDER_PATH", "FRAMEWORKS_FOLDER_PATH", "PLUGINS_FOLDER_PATH", "CODESIGNING_FOLDER_PATH",
        "PODS_ROOT", "PODS_BUILD_DIR", "PODS_CONFIGURATION_BUILD_DIR", "PODS_TARGET_SRCROOT", "SWIFT_OBJC_BRIDGING_HEADER",
        "MODULEMAP_FILE", "HOME", "METAL_LIBRARY_OUTPUT_DIR",
    ]

    static func platform(_ context: SettingsContext) -> SettingsTable {
        SettingsTable([
            "ACTION": "build",
            "ALWAYS_SEARCH_USER_PATHS": "NO",
            "CLANG_ENABLE_MODULES": "YES",
            "CLANG_ENABLE_OBJC_ARC": "NO",
            "CURRENT_PROJECT_VERSION": "",
            "DEVELOPMENT_LANGUAGE": "en",
            "ENABLE_BITCODE": "NO",
            "GCC_OPTIMIZATION_LEVEL": "s",
            "INFOPLIST_EXPAND_BUILD_SETTINGS": "YES",
            "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
            "RECOMMENDED_IPHONEOS_DEPLOYMENT_TARGET": "17.0",
            "PRODUCT_NAME": "$(TARGET_NAME)",
            "PRODUCT_MODULE_NAME": "$(PRODUCT_NAME:c99extidentifier)",
            "SWIFT_MODULE_NAME": "$(PRODUCT_MODULE_NAME)",
            "SWIFT_OBJC_INTERFACE_HEADER_NAME": "$(SWIFT_MODULE_NAME)-Swift.h",
            "SWIFT_OPTIMIZATION_LEVEL": "-O",
            "SWIFT_VERSION": "5.0",
            "SWIFT_ENABLE_BARE_SLASH_REGEX": "YES",
            "TARGETED_DEVICE_FAMILY": "1,2",
            "USE_HEADERMAP": "YES",
            "USER": "simbuild",
        ])
    }

    static func product(_ kind: ProductKind) -> SettingsTable {
        var values: [String: String] = [:]
        switch kind {
        case .application:
            values["WRAPPER_EXTENSION"] = "app"
            values["PRODUCT_BUNDLE_PACKAGE_TYPE"] = "APPL"
        case .appExtension:
            values["WRAPPER_EXTENSION"] = "appex"
            values["PRODUCT_BUNDLE_PACKAGE_TYPE"] = "XPC!"
        case .framework, .staticFramework:
            values["WRAPPER_EXTENSION"] = "framework"
            values["PRODUCT_BUNDLE_PACKAGE_TYPE"] = "FMWK"
            values["DEFINES_MODULE"] = "YES"
        case .unitTestBundle, .uiTestBundle:
            values["WRAPPER_EXTENSION"] = "xctest"
            values["PRODUCT_BUNDLE_PACKAGE_TYPE"] = "BNDL"
        case .bundle:
            values["WRAPPER_EXTENSION"] = "bundle"
            values["PRODUCT_BUNDLE_PACKAGE_TYPE"] = "BNDL"
        case .staticLibrary:
            values["EXECUTABLE_PREFIX"] = "lib"
            values["EXECUTABLE_SUFFIX"] = ".a"
        case .dynamicLibrary:
            values["EXECUTABLE_PREFIX"] = "lib"
            values["EXECUTABLE_SUFFIX"] = ".so"
        default: break
        }
        values["EXECUTABLE_NAME"] = "$(EXECUTABLE_PREFIX)$(PRODUCT_NAME)$(EXECUTABLE_SUFFIX)"
        if kind.isWrapper {
            values["WRAPPER_NAME"] = "$(PRODUCT_NAME).$(WRAPPER_EXTENSION)"
            values["FULL_PRODUCT_NAME"] = "$(WRAPPER_NAME)"
            values["CONTENTS_FOLDER_PATH"] = "$(WRAPPER_NAME)"
            values["EXECUTABLE_FOLDER_PATH"] = "$(CONTENTS_FOLDER_PATH)"
            values["EXECUTABLE_PATH"] = "$(CONTENTS_FOLDER_PATH)/$(EXECUTABLE_NAME)"
            values["UNLOCALIZED_RESOURCES_FOLDER_PATH"] = "$(CONTENTS_FOLDER_PATH)"
            values["FRAMEWORKS_FOLDER_PATH"] = "$(CONTENTS_FOLDER_PATH)/Frameworks"
            values["PLUGINS_FOLDER_PATH"] = "$(CONTENTS_FOLDER_PATH)/PlugIns"
            values["INFOPLIST_PATH"] = "$(CONTENTS_FOLDER_PATH)/Info.plist"
            values["PUBLIC_HEADERS_FOLDER_PATH"] = "$(CONTENTS_FOLDER_PATH)/Headers"
            values["PRIVATE_HEADERS_FOLDER_PATH"] = "$(CONTENTS_FOLDER_PATH)/PrivateHeaders"
            values["CODESIGNING_FOLDER_PATH"] = "$(TARGET_BUILD_DIR)/$(WRAPPER_NAME)"
        } else {
            values["FULL_PRODUCT_NAME"] = "$(EXECUTABLE_NAME)"
            values["EXECUTABLE_PATH"] = "$(EXECUTABLE_NAME)"
        }
        return SettingsTable(values)
    }

    static func locations(_ locations: BuildLocations, container: String, sourceRoot: String,
                          target: String, context: SettingsContext) -> SettingsTable {
        let project = container.lastPathComponent.deletingPathExtension
        return SettingsTable([
            "BUILD_DIR": locations.products,
            "BUILD_ROOT": locations.products,
            "SYMROOT": locations.products,
            "OBJROOT": locations.intermediates,
            "DERIVED_DATA_DIR": locations.root,
            "CONFIGURATION_BUILD_DIR": "$(BUILD_DIR)/$(CONFIGURATION)$(EFFECTIVE_PLATFORM_NAME)",
            "BUILT_PRODUCTS_DIR": "$(CONFIGURATION_BUILD_DIR)",
            "TARGET_BUILD_DIR": "$(CONFIGURATION_BUILD_DIR)",
            "PROJECT_TEMP_DIR": "$(OBJROOT)/$(PROJECT_NAME).build",
            "CONFIGURATION_TEMP_DIR": "$(PROJECT_TEMP_DIR)/$(CONFIGURATION)$(EFFECTIVE_PLATFORM_NAME)",
            "TARGET_TEMP_DIR": "$(CONFIGURATION_TEMP_DIR)/$(TARGET_NAME).build",
            "TEMP_DIR": "$(TARGET_TEMP_DIR)",
            "DERIVED_FILE_DIR": "$(TARGET_TEMP_DIR)/DerivedSources",
            "DERIVED_SOURCES_DIR": "$(DERIVED_FILE_DIR)",
            "METAL_LIBRARY_OUTPUT_DIR": "$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)",
            "SHARED_DERIVED_FILE_DIR": "$(CONFIGURATION_BUILD_DIR)/DerivedSources",
            "PROJECT_NAME": project,
            "PROJECT": "$(PROJECT_NAME)",
            "PROJECT_DIR": sourceRoot,
            "PROJECT_FILE_PATH": container,
            "SRCROOT": sourceRoot,
            "SOURCE_ROOT": sourceRoot,
            "TARGET_NAME": target,
            "TARGETNAME": target,
            "CONFIGURATION": context.configuration,
        ])
    }

    /// Applied above the project's own values: every target is built for the simulator, whatever
    /// device SDK the project names.
    static func applyPlatformOverrides(to scope: SettingsScope) {
        let deployment = scope.string("IPHONEOS_DEPLOYMENT_TARGET")
        for (name, value) in [
            "SDKROOT": "iphonesimulator",
            "SDK_NAME": "iphonesimulator",
            "PLATFORM_NAME": "iphonesimulator",
            "EFFECTIVE_PLATFORM_NAME": "-iphonesimulator",
            "SUPPORTED_PLATFORMS": "iphonesimulator iphoneos",
            "SWIFT_PLATFORM_TARGET_PREFIX": "ios",
            "LLVM_TARGET_TRIPLE_SUFFIX": "-simulator",
            "LLVM_TARGET_TRIPLE_OS_VERSION": "ios\(deployment)",
            "PLATFORM_FAMILY_NAME": "iOS",
            "DEPLOYMENT_TARGET_SETTING_NAME": "IPHONEOS_DEPLOYMENT_TARGET",
            "ARCHS": scope.context.arch,
            "NATIVE_ARCH": scope.context.arch,
            "CURRENT_ARCH": scope.context.arch,
            "CURRENT_VARIANT": "normal",
            "BUILD_VARIANTS": "normal",
            "CODE_SIGNING_ALLOWED": "NO",
            "CODE_SIGNING_REQUIRED": "NO",
        ] { scope.set(name, value) }
    }
}
