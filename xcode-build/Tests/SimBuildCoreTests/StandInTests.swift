import XCTest
@testable import SimBuildCore

final class StandInTests: XCTestCase {
    private let interface = """
        // swift-interface-format-version: 1.0
        import Foundation
        @_exported import Kit
        import Swift
        public enum Mode : Swift.Int {
          case on, off
          public init?(rawValue: Swift.Int)
          public typealias RawValue = Swift.Int
          public var rawValue: Swift.Int {
            get
          }
        }
        public struct Point : Swift.Equatable {
          public let x: Swift.Double
          public var note: Swift.String?
          public init(x: Swift.Double, note: Swift.String? = nil)
          public static func == (a: Kit.Point, b: Kit.Point) -> Swift.Bool
          public func moved(by x: Swift.Double) -> Kit.Point
        }
        @_hasMissingDesignatedInitializers final public class File : Swift.Equatable {
          @objc deinit
          public static func == (lhs: Kit.File, rhs: Kit.File) -> Swift.Bool
          final public let point: Kit.Point
          final public func names() async throws -> [Swift.String]
          final public func count(of mode: Kit.Mode, _ f: (Swift.Int) -> Swift.Bool) -> Swift.Int
          final public func close()
          final public var mode: Kit.Mode {
            get
            set
          }
          public static let main: Kit.File
        }
        final public class Log {
          public init(warn: @escaping (Swift.String) -> Swift.Void = { message in
              Swift.print(message)
            }, info: @escaping () -> Swift.Void = {
            })
          public static var shared: Kit.Log
        }
        public protocol Source {
          var name: Swift.String { get }
          func read() throws -> Kit.File
        }
        extension Kit.Mode : Swift.Hashable {}
        extension Kit.Source {
          public func twice() -> Kit.Point
          @inlinable public func plain() -> Swift.Int {
            return 2
          }
        }
        """

    func testEnumsThatHeadersAnnounce() {
        let enums = ForwardEnums.definitions(from: """
            @objc public enum KitLevel : Swift.UInt {
              @objc(kKitLevelNone) case none = 0
              @objc(kKitLevelDebug) case debug = 3
              case warning
              public init?(rawValue: Swift.UInt)
              public var rawValue: Swift.UInt {
                get
              }
            }
            @objc(KITMode) public enum Mode : Swift.Int {
              case on
            }
            public enum Plain : Swift.Int {
              case one
            }
            """, module: "Kit")
        XCTAssertEqual(enums.keys.sorted(), ["KITMode", "KitLevel"])
        XCTAssertTrue(enums["KitLevel"]!.hasSuffix(" KitLevel : NSUInteger { kKitLevelNone = 0, kKitLevelDebug = 3, KitLevelWarning = 4 };\n#endif\n"), enums["KitLevel"]!)
        XCTAssertTrue(enums["KITMode"]!.contains("language=\"Swift\", defined_in=\"Kit\""))
        let header = "typedef NS_ENUM(NSUInteger,\n    KitLevel); // in Swift\ntypedef NS_ENUM(NSInteger, Other);\n- (void)set:(enum KitLevel)level;"
        XCTAssertEqual(ForwardEnums.defined(in: header, enums, module: "Kit"),
                       header.replacingOccurrences(of: "KitLevel);", with: "KitLevel);\n#ifndef SIM_SWIFT_DEFINES_ENUMS_OF_Kit\n\(enums["KitLevel"]!)\n#endif\n"))
    }

    func testWhatHeadersAskFor() {
        let headers = """
            #define KIT_NO_INIT \\
                +(instancetype)new NS_UNAVAILABLE; \\
                -(instancetype)init NS_UNAVAILABLE;
            @protocol Later;
            @protocol Writable <NSObject>
            KIT_NO_INIT
            - (NSDictionary *)written;
            @end
            @protocol Relaxed <NSObject>
            @optional
            - (void)rest;
            @end
            NS_SWIFT_NAME(Event)
            #if KIT_2
            @interface KitEvent : NSObject
            #else
            @interface KitEvent : NSObject <Writable>
            #endif
            - (instancetype)init NS_DESIGNATED_INITIALIZER;
            @end
            """
        var superclasses = ["KitEvent": "NSObject"]
        let demands = HeaderDemands(in: headers, superclasses: &superclasses)
        XCTAssertEqual(superclasses["Event"], "KitEvent")
        XCTAssertEqual(demands.protocols, ["Writable"])
        XCTAssertEqual(demands.classes, ["KitEvent", "Event"])
        let text = SwiftInterface.sources(from: """
            import Foundation
            @_hasMissingDesignatedInitializers public class Deal : Kit.Event {
              @objc override dynamic public init(level: Swift.Int)
            }
            extension Kit.Deal : Kit.Relaxed {
            }
            extension Kit.Note : Kit.Writable {
            }
            @_hasMissingDesignatedInitializers final public class Note : ObjectiveC.NSObject {
              final public var id: Kit.Deal
              convenience public init(text: Swift.String)
            }
            extension Kit.Note {
              final public func sent(to name: Swift.String) -> Kit.Event
              final public func failure() -> Foundation.NSError
            }
            """, module: "Kit", hasHeaders: true, superclasses: superclasses, demands: demands)
        for part in ["public required init() { _standIn(\"Deal\") }", "init(_noValues: Swift.Void) { _standIn(\"Note\") }", "extension Kit.Deal : Kit.Relaxed",
                     "-> Kit.Event { _empty(Kit.Event.self) }", "{ Foundation.NSError(domain: \"Kit\", code: 0) }"] {
            XCTAssertTrue(text.contains(part), "\(part) is not in\n\(text)")
        }
        XCTAssertFalse(text.contains("Kit.Writable"))
    }

    func testInterfaceBecomesSources() throws {
        let text = SwiftInterface.sources(from: interface, module: "Kit", hasHeaders: false)
        func has(_ part: String, line: UInt = #line) { XCTAssertTrue(text.contains(part), "\(part) is not in\n\(text)", line: line) }
        has("public init(x: Swift.Double, note: Swift.String? = nil) { self.x = x; self.note = note }")
        has("names() async throws -> [Swift.String] { throw _StandInError() }")
        has("(Swift.Int) -> Swift.Bool) -> Swift.Int { 0 }")
        has("func close() {  }")
        has("= { message in\nSwift.print(message)\n}, info:")
        has("static var shared: Kit.Log")
        has("get { .on }")
        has("{ lhs === rhs }")
        has("func twice() -> Kit.Point { Kit.Point(x: 0) }")
        has("func moved(by x: Swift.Double) -> Kit.Point { self }")
        has("func read() throws -> Kit.File\n")
        has("return 2")
        has("extension Kit.Mode : Swift.Hashable {\n}")
        has("static let main: Kit.File = { _standIn(\"File.main\") }()")
        for gone in ["rawValue", "deinit", "== (a:", "import Kit"] { XCTAssertFalse(text.contains(gone), gone) }
    }

    /// Apps hold on to such objects in constants, so making one must work.
    func testObjectsThatAppsKeep() {
        let text = SwiftInterface.sources(from: """
            @_hasMissingDesignatedInitializers final public class Counts {
              public static let shared: Kit.Counts
              final public func start()
            }
            open class Word {
              required public init(handle: Swift.UInt64)
              convenience public init(_ name: Swift.String)
            }
            open class Form {
              convenience public init()
              @available(*, unavailable, message: "Use init() instead.") required public init(page: Swift.Int)
            }
            final public class Labeled<T> : Swift.Sendable where T : Swift.Sendable {
              public init(_ name: Swift.String, subMetric: T) throws
              final public subscript(label: Swift.String) -> T {
                get
              }
              final public func count() throws -> Swift.Int
            }
            """, module: "Kit", hasHeaders: false)
        for part in ["static let shared: Kit.Counts = Kit.Counts()", "init(_ name: Swift.String) { self.init(handle: 0) }", "init() { self.init(page: 0) }", "\n  required public init(page: Swift.Int)", "private let _kept: T", "subMetric: T) throws { self._kept = subMetric }",
                     "get { _kept }", "throws -> Swift.Int { throw _StandInError() }"] { XCTAssertTrue(text.contains(part), "\(part) is not in\n\(text)") }
    }

    /// Properties with wrappers, setters that name their value, and initializers that UIKit asks for
    func testViewsAndWrappedProperties() {
        let text = SwiftInterface.sources(from: """
            import UIKit
            public class Base : UIKit.UIView {
              @objc override dynamic public init(frame: CoreFoundation.CGRect)
            }
            public class Child : Kit.Base {
              public init(level: Swift.Int)
              @objc required dynamic public init?(coder aDecoder: Foundation.NSCoder)
              @objc @Kit.Flag public var isOn: Swift.Bool {
                @objc get
                @objc set(newValue)
              }
            }
            public class Plain : ObjectiveC.NSObject {
              public init(level: Swift.Int)
            }
            @propertyWrapper public struct Flag {
              public var wrappedValue: Swift.Bool
              public init()
            }
            """, module: "Kit", hasHeaders: false)
        XCTAssertEqual(text.components(separatedBy: "public required init?(coder: Foundation.NSCoder) { return nil }").count, 2, text)
        XCTAssertFalse(text.contains("@Kit.Flag"), text)
        XCTAssertTrue(text.contains("@objc set(newValue) {}"), text)
    }

    /// Headers about Mach's threads are left out, and the classes in the others answer with nothing.
    func testSourceThatNeedsAppleKernel() throws {
        let folder = NSTemporaryDirectory().appending(path: "stand-in-\(UUID().uuidString)"); defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("#import <Foundation/Foundation.h>\n#include <mach/mach.h>\n@interface Reporter : NSObject\n- (BOOL)start;\n@end\n", to: folder.appending(path: "include/Reporter.h"))
        try Files.writeIfChanged("#include <mach-o/loader.h>\nint which(void);\n", to: folder.appending(path: "include/Threads.h"))
        try Files.writeIfChanged("#include <dlfcn.h>\n#include <mach-o/dyld.h>\nint find(Dl_info *const info);\n", to: folder.appending(path: "include/Images.h"))
        let library = try XCTUnwrap(StandIn(module: "Crash", publicHeaders: folder.appending(path: "include")))
        try library.write(to: folder.appending(path: "out"))
        XCTAssertEqual(Files.walk(folder.appending(path: "out"), skip: { _ in false }).sorted(), ["Crash-ObjC.m", "include/Crash-Kernel.h", "include/Images.h", "include/Reporter.h"])
        XCTAssertTrue(try String(contentsOfFile: folder.appending(path: "out/include/Reporter.h"), encoding: .utf8).contains("#include \"Crash-Kernel.h\""))
        let code = try XCTUnwrap(library.files["Crash-ObjC.m"])
        XCTAssertTrue(code.contains("#import \"Reporter.h\"") && !code.contains("Threads.h") && code.contains("@implementation Reporter\n- (BOOL)start"))
    }

    func testMethodsAnswerWithNothing() {
        var methods = HeaderMethods()
        methods.read("""
            typedef void (^Done)(BOOL accepted); // - (void)notAMethod;
            @protocol Sender, Receiver;
            @protocol Sender <NSObject>
            - (void)send:(NSString *)text done:(nullable void (^)(NSError *_Nullable error))done NS_SWIFT_NAME(send(_:done:));
            + (Class<Receiver>)receiver;
            @optional
            - (BOOL)canSend;
            @end
            @interface Thing<Kind> : NSObject
            - (Kind)kind;
            @end
            @interface Base : NSObject {
              int count;
            }
            - (BOOL)canSend;
            - (instancetype)init NS_UNAVAILABLE;
            - (instancetype)initWithName:(nonnull NSString *)name;
            + (nonnull instancetype)shared;
            @property(class, nonatomic, getter=isOn) BOOL on;
            @property(class, nonatomic, readonly, nullable) Base *main NS_SWIFT_NAME(primary);
            @property(nonatomic) BOOL stored;
            #if TARGET_OS_OSX
            - (NSWindow *)window;
            #endif
            - (CGRect)frameOf:(int)a
                          and:(int)b;
            - (NSArray<NSString *> *)names;
            - (NSString *)description;
            - (void)log:(NSString *)format, ... NS_FORMAT_FUNCTION(1, 2);
            @end
            @interface Child : Base <Sender>
            @end
            @interface Base (More)
            - (void)more;
            @end
            @interface NSString (More)
            - (void)never;
            @end
            """)
        XCTAssertEqual(methods.body(of: "Base"), """
            - (BOOL)canSend { return (BOOL){0}; }
            - (instancetype)initWithName:(nonnull NSString *)name { return [(id)self _standInInit]; }
            + (nonnull instancetype)shared { return [[self alloc] _standInInit]; }
            + (BOOL)isOn { return (BOOL){0}; }
            + (void)setOn:(BOOL)value {}
            + (Base *)main { return 0; }
            - (CGRect)frameOf:(int)a and:(int)b { return (CGRect){0}; }
            - (NSArray<NSString *> *)names { return 0; }
            - (void)log:(NSString *)format, ... {}

            """)
        XCTAssertEqual(methods.body(of: "Child"), """
            - (void)send:(NSString *)text done:(nullable void (^)(NSError *_Nullable error))done {}
            + (Class<Receiver>)receiver { return 0; }

            """)
        XCTAssertEqual(methods.body(of: "Thing"), "")
        XCTAssertEqual(methods.categories(of: ["Base", "Child"]), "@implementation Base (More)\n- (void)more {}\n@end\n")
    }

    func testFrameworkWithHeaders() throws {
        let folder = NSTemporaryDirectory().appending(path: "stand-in-\(getpid())"), root = folder.appending(path: "Kit.xcframework/ios-arm64_x86_64-simulator/Kit.framework")
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("framework module Kit { umbrella header \"Kit.h\" }", to: root.appending(path: "Modules/module.modulemap"))
        try Files.writeIfChanged("#import <Kit/Thing.h>\nextern NSString * const KitName;", to: root.appending(path: "Headers/Kit.h"))
        try Files.writeIfChanged("#import <KitCore/Base.h>\n@interface Thing : NSObject\n@end\n@interface NSString (Thing)\n@end", to: root.appending(path: "Headers/Thing.h"))
        try Files.writeIfChanged("", to: root.appending(path: "Headers/Kit-Swift.h"))
        let library = try XCTUnwrap(StandIn(xcframework: folder.appending(path: "Kit.xcframework")))
        try library.write(to: folder.appending(path: "out"))
        XCTAssertEqual(StandIn.imports(in: folder.appending(path: "out")).filter { $0 != "Foundation" && $0 != "UIKit" }, ["Kit", "KitCore"])
        let code = try XCTUnwrap(readText(folder.appending(path: "out/Kit-ObjC.m")))
        XCTAssertTrue(code.contains("#import <Kit/Kit.h>") && code.contains("@implementation Thing") && !code.contains("@implementation NSString") && code.contains("KitName = @\"KitName\""), code)
        XCTAssertTrue(Files.exists(folder.appending(path: "out/include/Kit/Thing.h")))
        XCTAssertFalse(Files.exists(folder.appending(path: "out/include/Kit/Kit-Swift.h")))
        XCTAssertFalse(library.hasSwift)
    }

    /// A library in C whose framework has headers, but no module
    func testFrameworkOfCWithoutModule() throws {
        let folder = NSTemporaryDirectory().appending(path: "stand-in-c-\(getpid())"), root = folder.appending(path: "kit.xcframework/ios-arm64_x86_64-simulator/kit.framework")
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("typedef struct Kit Kit;\nextern Kit *kit_make(int size);\n", to: root.appending(path: "Headers/kit.h"))
        try Files.writeIfChanged("#include <string>\nnamespace kit { std::string name(); }\n", to: root.appending(path: "Headers/kit_cxx.h"))
        var library = try XCTUnwrap(StandIn(xcframework: folder.appending(path: "kit.xcframework")))
        try library.write(to: folder.appending(path: "out"))
        let code = try XCTUnwrap(readText(folder.appending(path: "out/kit-ObjC.m")))
        XCTAssertTrue(code.contains("#import <kit/kit.h>") && !code.contains("kit_cxx.h") && code.contains("kit_make(int size) {"), code)
        XCTAssertTrue(Files.exists(folder.appending(path: "out/include/kit/kit_cxx.h")))
        // Its makers have the same library for Linux.
        library.use(linuxLibrary: "/libkit.so", missing: "int kit_extra;")
        XCTAssertEqual(library.files.keys.sorted(), ["include/module.modulemap", "kit-Linux.c"])
    }

    /// A framework whose own header says nothing: with a file of Objective-C, other targets still find its module and its Swift classes.
    func testFrameworkOfSwiftWithAnEmptyHeader() throws {
        let folder = NSTemporaryDirectory().appending(path: "stand-in-swift-\(getpid())"), root = folder.appending(path: "Kit.xcframework/ios-arm64_x86_64-simulator/Kit.framework")
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("framework module Kit { umbrella header \"Kit.h\" }", to: root.appending(path: "Modules/module.modulemap"))
        try Files.writeIfChanged("// Nothing\n", to: root.appending(path: "Headers/Kit.h"))
        try Files.writeIfChanged("import Swift\npublic func one() -> Swift.Int\n", to: root.appending(path: "Modules/Kit.swiftmodule/x86_64-apple-ios-simulator.swiftinterface"))
        let library = try XCTUnwrap(StandIn(xcframework: folder.appending(path: "Kit.xcframework")))
        try library.write(to: folder.appending(path: "out"))
        XCTAssertTrue(library.hasSwift && library.headers != nil)
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.appending(path: "out"))
        XCTAssertEqual(files.filter { $0.hasSuffix(".m") }.count, 1, "\(files)")
        XCTAssertTrue(files.contains("Kit.swift") && files.contains("include"), "\(files)")
    }

    /// WebRTC writes its headers like this.
    func testNamesThroughMacros() {
        let found = StandIn.objectiveC(in: "@interface KIT_TYPE (Server) : KIT_TYPE(Base) <KIT_TYPE(Shared)>\n@end\n@interface KIT (More)\n@end\nKIT_EXTERN NSString* const KitName;")
        XCTAssertEqual(found.classes, ["Server"]); XCTAssertEqual(found.superclasses, ["Server": "Base"]); XCTAssertEqual(found.constants, ["KitName"])
        let code = StandIn.definitions(in: """
            #ifndef KIT_H
            #define KIT_H
            KIT_EXTERN BOOL KitStart(NSString* path);  // starts
            KIT_EXTERN NSArray<KIT_TYPE(Server) *>*
                KitServers(void);
            extern void KitRun(void (^work)(int), ...) KIT_DEPRECATED;
            extern const double KitRate;
            extern NSInteger const KitCode;
            extern double KitVersionNumber;
            KIT_EXTERN NSNotificationName const KitLevelChanged NS_SWIFT_NAME(LevelChanged);
            extern "C" void KitC(void);
            static inline int KitInline(void) { return 1; }
            #if KIT_NEW
            extern void KitNew(void);
            #endif
            #endif
            """)
        XCTAssertEqual(code, ["KitStart": "BOOL KitStart(NSString* path) { return (BOOL){0}; }", "KitServers": "NSArray<Server *>* KitServers(void) { return (NSArray<Server *>*){0}; }",
                              "KitRun": "void KitRun(void (^work)(int), ...) {}", "KitRate": "const double KitRate = {0};", "KitCode": "NSInteger const KitCode = {0};", "KitLevelChanged": "NSNotificationName const KitLevelChanged = {0};"])
    }

    /// Facebook's headers give constants a second name for Swift, on the next line.
    func testConstantsWithSwiftNames() {
        let header = """
            typedef NSString *KitEvent NS_TYPED_EXTENSIBLE_ENUM;
            FOUNDATION_EXPORT NSNotificationName const KitDidChangeNotification
            NS_SWIFT_NAME(KitDidChange);
            FOUNDATION_EXPORT KitEvent const KitEventOpened NS_SWIFT_NAME(KitEvent.opened);
            FOUNDATION_EXPORT NSString *const KitKey NS_SWIFT_NAME(key);
            FOUNDATION_EXPORT NSInteger const KitLimit NS_SWIFT_NAME(limit);
            FOUNDATION_EXPORT void KitLog(NSString *text) NS_SWIFT_NAME(log(_:));
            """
        XCTAssertEqual(StandIn.withTexts(StandIn.definitions(in: header), in: header), [
            "KitDidChangeNotification": "NSNotificationName const KitDidChangeNotification = @\"KitDidChangeNotification\";",
            "KitEventOpened": "KitEvent const KitEventOpened = @\"KitEventOpened\";", "KitKey": "NSString *const KitKey = @\"KitKey\";",
            "KitLimit": "NSInteger const KitLimit = {0};", "KitLog": "void KitLog(NSString *text) {}"])
    }

    func testTextsWithoutConst() {
        XCTAssertEqual(StandIn.texts(named: ["KitOne", "KitTwo"], in: "extern NSString *KitOne;\nextern NSString * const KitTwo;"),
                       "NSString *KitOne = @\"KitOne\";\nNSString *const KitTwo = @\"KitTwo\";\n")
    }

    func testMarksForTheLinkerMayBeMissing() {
        XCTAssertEqual(StandIn.withWeakMarks("#define KEEP(NAME) \\\n  extern char Kept_ ## NAME; \\\n  extern char Other;"),
                       "#define KEEP(NAME) \\\n  extern char __attribute__((weak)) Kept_ ## NAME; \\\n  extern char Other;")
    }

    /// FFmpeg's folders of headers also have some for Windows, which its module leaves out.
    func testHeadersThatAModuleLeavesOut() throws {
        let folder = NSTemporaryDirectory().appending(path: "stand-in-out-\(getpid())"), root = folder.appending(path: "Codec.xcframework/ios-arm64_x86_64-simulator/Codec.framework")
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("framework module Codec [system] {\n    umbrella \".\"\n    exclude header \"d3d.h\"\n    export *\n}\n", to: root.appending(path: "Modules/module.modulemap"))
        for name in ["codec.h", "d3d.h"] { try Files.writeIfChanged("int \(name.dropLast(2))(void);\n", to: root.appending(path: "Headers/\(name)")) }
        let library = try XCTUnwrap(StandIn(xcframework: folder.appending(path: "Codec.xcframework")))
        XCTAssertEqual(library.files["include/module.modulemap"], "module Codec {\n  umbrella \"Codec\"\n  exclude header \"Codec/d3d.h\"\n  export *\n  module * { export * }\n}\n")
    }

    func testMethodsOfClassesNamedThroughMacros() {
        var methods = HeaderMethods()
        methods.read(StandIn.withoutNameMacros("""
            KIT_EXPORT
            @interface KIT_TYPE (Server) : NSObject
            - (nullable KIT_TYPE(Server) *)next;
            @end
            @interface KIT_TYPE (Server)
            (More)
            - (CGSize)size;
            @end
            """))
        XCTAssert(methods.body(of: "Server").contains("- (nullable Server *)next {"), methods.body(of: "Server"))
        XCTAssert(methods.categories(of: ["Server"]).contains("- (CGSize)size {"), methods.categories(of: ["Server"]))
        XCTAssertEqual(StandIn.withoutNameMacros("@interface Server (More)\nKIT_LATER(Old)"), "@interface Server (More)\nKIT_LATER(Old)")
    }

    /// Ogg's headers ask for a file that Apple's copies don't have, and Linux has the library itself.
    func testOpenLibraryAsFramework() throws {
        let folder = NSTemporaryDirectory().appending(path: "stand-in-ogg-\(getpid())"), root = folder.appending(path: "ogg.xcframework/ios-arm64_x86_64-simulator/ogg.framework")
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("framework module ogg {\n  umbrella header \"ogg.h\"\n}\n", to: root.appending(path: "Modules/module.modulemap"))
        try Files.writeIfChanged("#include <ogg/config_types.h>\n", to: root.appending(path: "Headers/ogg.h"))
        let library = try XCTUnwrap(StandIn(xcframework: folder.appending(path: "ogg.xcframework")))
        XCTAssertEqual(StandIn.module(ofXcframework: folder.appending(path: "ogg.xcframework")), "ogg")
        XCTAssert(StandIn.headers(ofXcframework: folder.appending(path: "ogg.xcframework"), name: "ogg") && !StandIn.headers(ofXcframework: folder.appending(path: "ogg.xcframework"), name: "vorbis"))
        try library.write(to: folder.appending(path: "out"))
        XCTAssert(try XCTUnwrap(readText(folder.appending(path: "out/include/ogg/config_types.h"))).contains("ogg_int64_t"))
        XCTAssert([[], ["libogg.so.0"]].contains(library.systemLibraries))
    }
    /// A framework without a module map has its headers, and a map can name a header by its folder.
    func testHeadersWithoutAMap() throws {
        let folder = NSTemporaryDirectory().appending(path: "stand-in-map-\(getpid())")
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for (name, map) in [("plain", nil), ("led", "module led {\n  umbrella header \"Headers/first.h\"\n}\n" as String?)] {
            let root = folder.appending(path: "\(name).xcframework/ios-arm64_x86_64-simulator/\(name).framework")
            try Files.writeIfChanged("int first(void);\n", to: root.appending(path: "Headers/first.h"))
            try Files.writeIfChanged("#include <vector>\n", to: root.appending(path: "Headers/second.h"))
            if let map { try Files.writeIfChanged(map, to: root.appending(path: "Modules/module.modulemap")) }
            let library = try XCTUnwrap(StandIn(xcframework: folder.appending(path: "\(name).xcframework")))
            try library.write(to: folder.appending(path: name))
            XCTAssert(Files.exists(folder.appending(path: "\(name)/include/\(name)/first.h")))
            XCTAssert(try XCTUnwrap(library.files["include/module.modulemap"]).contains(map == nil ? "module plain {\n}" : "umbrella header \"led/first.h\""))
        }
        let maps = ["a", "b", "c"].map { folder.appending(path: $0 + ".modulemap") }
        for (path, text) in zip(maps, ["module One {}", "module One {}", "module Two {}"]) { try Files.writeIfChanged(text, to: path) }
        let flags = maps.map { "-fmodule-map-file=" + $0 } + ["-Iinclude"]
        XCTAssertEqual(Planner.withoutTwinModuleMaps(flags), [flags[0], flags[2], flags[3]])
    }
    /// Linux's ffmpeg takes the place of one with the same first number, and of no other.
    func testFFmpegAsFramework() throws {
        let folder = NSTemporaryDirectory().appending(path: "stand-in-ffmpeg-\(getpid())")
        defer { try? FileManager.default.removeItem(atPath: folder) }
        func libraries(_ major: Int) throws -> [String] {
            let path = folder.appending(path: "\(major)/libavutil.xcframework"), root = path.appending(path: "ios-arm64_x86_64-simulator/libavutil.framework")
            try Files.writeIfChanged("framework module libavutil {\n  umbrella header \"avutil.h\"\n}\n", to: root.appending(path: "Modules/module.modulemap"))
            try Files.writeIfChanged("extern int avutil_version(void);\n", to: root.appending(path: "Headers/avutil.h"))
            try Files.writeIfChanged("#define LIBAVUTIL_VERSION_MAJOR  \(major)\n", to: root.appending(path: "Headers/version.h"))
            let library = try XCTUnwrap(StandIn(xcframework: path)), out = folder.appending(path: "out-\(major)")
            try library.write(to: out)
            // A function of its own would hide the library's.
            XCTAssertEqual(try XCTUnwrap(readText(out.appending(path: "libavutil-ObjC.m"))).contains("avutil_version"), library.systemLibraries.isEmpty)
            return library.systemLibraries
        }
        let installed = (56...70).filter { major in ["x86_64", "aarch64"].contains { Files.exists("/usr/lib/\($0)-linux-gnu/libavutil.so.\(major)") } }
        for major in installed { XCTAssertEqual(try libraries(major), ["libavutil.so.\(major)"]) }
        XCTAssertEqual(try libraries(3), [])
    }
    func testMetalInHeaders() {
        let header = """
            #import <MetalKit/MetalKit.h>
            @interface Board : MTKView
            @property MTLPixelFormat format;
            - (void)drawPage:(Page)page
                   toTexture:(id<MTLTexture>)texture
                      onDraw:(void (^)(id<MTLCommandBuffer>))onDraw
                     onError:(nullable void (^)(NSError*))onError;
            - (void)close;
            @end
            """
        let removed = MetalNames.removed(from: header)
        XCTAssertTrue(removed.contains("@interface Board : UIView") && removed.contains("NSUInteger format") && removed.contains("@protocol MTLCommandBuffer, MTLTexture;\n"), removed)
        XCTAssertFalse(removed.contains("MetalKit.h"))
        XCTAssertEqual(MetalNames.functions(in: header), ["""
            extension Board {
              public func draw(_ page: Page, to texture: any Metal.MTLTexture, onDraw: @escaping (any Metal.MTLCommandBuffer) -> Swift.Void, onError: ((any Swift.Error) -> Swift.Void)?) { onError?(_StandInError()) }
            }
            """])
        XCTAssertEqual(MetalNames.shortened("fromDevice", by: "id<MTLDevice>"), "from")
    }
}
