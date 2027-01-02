import Foundation
import Testing
@testable import SimBuildCore

/// Compiles small C libraries for the iOS Simulator, as a package's maker would, and runs them here.
@Suite struct BinaryLibraryTests {
    private let folder = FileManager.default.temporaryDirectory.appendingPathComponent("binary-library-\(UUID().uuidString)").path
    private let support = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../runtime/compiled-libraries/support.c")
        .standardizedFileURL.path

    private func write(_ text: String, _ path: String) throws { try Files.writeIfChanged(text, to: folder + "/" + path) }

    /// An `.xcframework` with one library. `files` are its C files and the compiler flags for each.
    private func makeLibrary(_ name: String, library: String, archive: String, files: [(text: String, flags: [String])]) throws {
        let part = "Package/\(name).xcframework/ios-arm64_x86_64-simulator"
        var objects: [String] = []
        for (index, file) in files.enumerated() {
            try write(file.text, "\(name)-\(index).c")
            objects.append("\(folder)/\(name)-\(index).o")
            let result = try runProcess(["clang", "-target", "x86_64-apple-ios17.0-simulator", "-O1", "-c", "\(folder)/\(name)-\(index).c", "-o", objects[index]]
                + file.flags)
            #expect(result.status == 0, "\(result.errors)")
        }
        try FileManager.default.createDirectory(atPath: "\(folder)/\(part)/\(archive.deletingLastPathComponent)", withIntermediateDirectories: true)
        #expect(try runProcess(["llvm-ar", "--format=darwin", "rcs", "\(folder)/\(part)/\(archive)"] + objects).status == 0)
        try write("""
        <?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>AvailableLibraries</key><array><dict>
        <key>LibraryIdentifier</key><string>ios-arm64_x86_64-simulator</string><key>LibraryPath</key><string>\(library)</string>
        <key>HeadersPath</key><string>Headers</string><key>SupportedPlatform</key><string>ios</string>
        <key>SupportedPlatformVariant</key><string>simulator</string>
        <key>SupportedArchitectures</key><array><string>arm64</string><string>x86_64</string></array></dict></array></dict></plist>
        """, "Package/\(name).xcframework/Info.plist")
    }

    #if arch(x86_64)
    @Test func convertsStaticLibraries() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        // Declared here, because Apple's headers aren't. Constants and structures are those of iOS.
        let unwinding = """
        extern int _Unwind_Backtrace(int (*)(void *, void *), void *);
        extern unsigned long _Unwind_GetRegionStart(void *);
        """
        try makeLibrary("Counter", library: "libCounter.a", archive: "libCounter.a", files: [("""
        \(unwinding)
        extern int *__error(void);
        extern int close(int), pthread_mutex_lock(void *), pthread_mutex_unlock(void *), clock_gettime(int, void *), getaddrinfo(void *, void *, void *, void *);
        static struct { long mark; char rest[56]; } lock = { 0x32AAABA7 };
        static __thread int mine = 40;
        static __thread char big[100];
        int counter_next(void) { big[99]++; return ++mine + big[99]; }
        int counter_shared(void) {
            static int total;
            if (pthread_mutex_lock(&lock)) return -1;
            int result = ++total;
            return pthread_mutex_unlock(&lock) ? -1 : result;
        }
        int counter_error(int number) { return close(number) ? *__error() : 0; }
        int counter_clock(void) { long time[2] = {0, 0}; return clock_gettime(6, time) == 0 && time[0] + time[1] > 0; }
        int counter_unknown(void) { return getaddrinfo(0, 0, 0, 0); }
        extern int second_library(void), nobody_has_this(void);
        int counter_other(void) { return second_library(); }
        int counter_nobody(void) { return nobody_has_this(); }
        int counter_again(void) { close(-1); *__error() = 0; close(-1); return *__error(); }
        static int visit(void *context, void *data) { long *d = data; d[1] += _Unwind_GetRegionStart(context) == (unsigned long)d[0]; return 0; }
        // Keeps values in registers over the calls, so the way back needs the unwind table.
        __attribute__((noinline)) long counter_deep(long a, long b, long c, long *found) {
            if (!a) { _Unwind_Backtrace(visit, found); return b; }
            long r = counter_deep(a - 1, b + c, c ^ a, found);
            __asm__ volatile("");           // or the compiler makes a loop of it
            return r + a * b - c;
        }
        long counter_frames(void) { long found[2] = {(long)counter_deep, 0}; counter_deep(6, 1, 2, found); return found[1]; }
        """, ["-fomit-frame-pointer"]), ("""
        \(unwinding)
        extern const int counter_table[];
        const int counter_table[] = {3, 5, 7};
        static const int *const second = &counter_table[1];
        static int value(void) { return 1; }
        static int (*const functions[])(void) = {value, value};
        static int started;
        __attribute__((constructor)) static void start(void) { started = 100; }
        int counter_data(int i) { switch (i) { case 0: return started; case 1: return *second; case 2: return functions[1](); case 3: return 9; case 4: return 11; default: return 0; } }
        static int visit(void *context, void *data) { long *d = data; d[1] += _Unwind_GetRegionStart(context) == (unsigned long)d[0]; return 0; }
        __attribute__((noinline)) long counter_tall(long a, long *found) {
            if (!a) { _Unwind_Backtrace(visit, found); return 0; }
            long r = counter_tall(a - 1, found);
            __asm__ volatile("");
            return r + a;
        }
        long counter_tall_frames(void) { long found[2] = {(long)counter_tall, 0}; counter_tall(4, found); return found[1]; }
        """, ["-fno-omit-frame-pointer"])])
        try write("""
        int counter_next(void); int counter_shared(void); int counter_error(int); int counter_clock(void); int counter_data(int);
        int counter_other(void); int counter_nobody(void); int counter_again(void);
        int counter_unknown(void); long counter_frames(void); long counter_tall_frames(void);
        """, "Package/Counter.xcframework/ios-arm64_x86_64-simulator/Headers/counter/counter.h")
        try write("module Counter { header \"counter.h\" export * }", "Package/Counter.xcframework/ios-arm64_x86_64-simulator/Headers/counter/module.modulemap")

        try makeLibrary("Framed", library: "Framed.framework", archive: "Framed.framework/Framed", files: [("int framed(void) { return 6; } int second_library(void) { return 8; }", [])])
        let framework = "Package/Framed.xcframework/ios-arm64_x86_64-simulator/Framed.framework"
        try write("int framed(void);", framework + "/Headers/Framed.h")
        try write("framework module Framed { umbrella header \"Framed.h\" export * }", framework + "/Modules/module.modulemap")
        try makeLibrary("Loaded", library: "Loaded.dylib", archive: "Loaded.dylib", files: [("int loaded(void) { return 1; }", [])])

        try write("{ \"compiledLibrarySupport\": \"\(support)\" }", "toolchain.json")
        try write("""
        // swift-tools-version: 5.9
        import PackageDescription
        let package = Package(name: "Package", targets: [
            .executableTarget(name: "Tool", dependencies: ["Wrapper"]), .target(name: "Wrapper", dependencies: ["Counter", "Framed", "Loaded"]),
            .binaryTarget(name: "Counter", path: "Counter.xcframework"), .binaryTarget(name: "Framed", path: "Framed.xcframework"),
            .binaryTarget(name: "Loaded", path: "Loaded.xcframework"),
        ])
        """, "Package/Package.swift")
        try write("""
        import Counter
        import Framed
        public func all() -> [Int] {
            [Int(counter_next()), Int(counter_next()), Int(counter_shared()), Int(counter_error(-1)), Int(counter_clock()), Int(framed()),
             Int(counter_frames()), Int(counter_tall_frames()), Int(counter_other()), Int(counter_again())] + (0..<5).map { Int(counter_data($0)) }
        }
        public func next() -> Int { Int(counter_next()) }
        public func stop(_ way: String) { _ = way == "nobody" ? counter_nobody() : counter_unknown() }
        """, "Package/Sources/Wrapper/Wrapper.swift")
        try write("""
        import Wrapper
        import Foundation
        print(all())
        let thread = Thread { print(next()); exit(0) }
        if CommandLine.arguments.count > 1 { stop(CommandLine.arguments[1]) }
        thread.start()
        sleep(20)
        """, "Package/Sources/Tool/main.swift")

        let build = try runProcess([Bundle.main.bundlePath + "/simbuild", "build", folder + "/Package", "-o", folder + "/out", "--toolchain", folder + "/toolchain.json"])
        #expect(build.status == 0, "\(build.output)\(build.errors)")
        #expect((build.output + build.errors).contains("'Loaded' is only available compiled and needs a stand-in: it is a dynamic library"))
        let plan = try JSONDecoder().decode(BuildPlan.self, from: Data(contentsOf: URL(fileURLWithPath: folder + "/out/plan.json")))
        let program = try #require(plan.tasks.first { $0.description == "Link Tool" }).outputs[0]
        // A new thread starts with the first value again. Error 9 is the same on both systems.
        let ran = try runProcess([program])
        #expect(ran.output == "[42, 44, 1, 9, 1, 6, 7, 5, 8, 9, 100, 5, 1, 9, 11]\n42\n", "\(ran.output) \(ran.status) \(ran.errors)")
        let stopped = try runProcess([program, "stop"])
        #expect(stopped.status != 0 && stopped.errors.contains("libCounter.a called getaddrinfo"))
        #expect(try runProcess([program, "nobody"]).errors.contains("libCounter.a called nobody_has_this"))
    }

    /// An Xcode project links one library in its build phase, and another through a pod's script and a linker flag.
    /// A server and its client in one program, with Apple's addresses, numbers and kqueue.
    @Test func socketsAndKqueue() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try write(#"""
        #include "\#(support)"
        #define check(x) do { if (!(x)) { printf("line %d, error %d\n", __LINE__, *apple___error()); return 1; } } while (0)
        enum { in = -1, out = -2, user = -10 };
        static int caught;
        static void on_user_signal(int number, void *info, void *context) { caught = number; }
        static void *trigger(void *q) { usleep(20000); struct apple_event e = {7, user, 0, 0x1000000, 0, 0}; apple_kevent(*(int *)q, &e, 1, 0, 0, 0); return 0; }
        int main(void) {
            unsigned char address[16] = {16, 2, 0, 0, 127, 0, 0, 1}, other[16];     // any port
            socklen_t size = 16;
            int server = apple_socket(2, 1, 0), one = 1, value = 0;
            check(server >= 0 && !apple_setsockopt(server, 0xffff, 4, &one, 4) && !apple_bind(server, address, 16) && !apple_listen(server, 5));
            check(!apple_getsockname(server, address, &size) && size == 16 && address[0] == 16 && address[1] == 2 && (address[2] || address[3]));
            int q = apple_kqueue(), copy = apple_fcntl(q, 67, 3);
            check(q >= 0 && copy >= 0);
            int client = apple_socket(2, 1, 0);
            check(!apple_setsockopt(client, 0xffff, 0x1022, &one, 4) && !apple_fcntl(client, 4, 4));
            struct apple_event changes[] = {{server, in, add | clear | receipt, 0, 0, "server"}, {client, in, add | clear | receipt, 0, 0, "client"}, {client, out, add | clear | receipt, 0, 0, "client"}}, e[4];
            check(apple_kevent(q, changes, 3, e, 4, 0) == 3 && e[0].flags == is_error && !e[0].data && !e[2].data);
            check(apple_connect(client, address, 16) == -1 && *apple___error() == 36);
            struct timespec second = {1}, none = {0}, little = {0, 30000000};
            int connected = 0, asked = 0;
            for (int i = 0; i < 4 && !(connected && asked); i++) {
                int count = apple_kevent(copy, 0, 0, e, 1, &second);              // one at a time, by the other name
                check(count == 1);
                if (e[0].ident == server && e[0].filter == in && !strcmp(e[0].user, "server")) asked = 1;
                if (e[0].ident == client && e[0].filter == out && !(e[0].flags & at_end)) connected = 1;
            }
            size = 4; check(connected && asked && !apple_getsockopt(client, 0xffff, 0x1007, &value, &size) && !value);
            size = 16; int guest = apple_accept(server, other, &size);
            check(guest >= 0 && size == 16 && other[1] == 2 && other[4] == 127);
            while (apple_kevent(q, 0, 0, e, 4, &none) > 0) {}
            check(apple_kevent(q, 0, 0, e, 4, &little) == 0);
            check(apple_send(guest, "hello", 5, 0) == 5 && apple_kevent(q, 0, 0, e, 4, &second) >= 1 && e[0].filter == in && e[0].data == 5);
            check(apple_kevent(q, 0, 0, e, 4, &none) == 0);                       // only what is new
            char text[8]; check(apple_recv(client, text, 8, 0x80) == 5 && apple_recv(client, text, 8, 0x80) == -1 && *apple___error() == 35);

            struct apple_event own = {7, user, add | clear | receipt, 0, 0, "own"};
            pthread_t thread; check(apple_kevent(q, &own, 1, e, 4, 0) == 1 && !pthread_create(&thread, 0, trigger, &copy));
            check(apple_kevent(q, 0, 0, e, 4, 0) == 1 && e[0].filter == user && e[0].ident == 7 && !strcmp(e[0].user, "own"));
            check(apple_kevent(q, 0, 0, e, 4, &none) == 0);

            check(!apple_close(guest) && apple_kevent(q, 0, 0, e, 4, &second) >= 1 && e[0].flags & at_end);
            struct apple_event gone = {client, out, delete, 0, 0, 0}; check(!apple_kevent(q, &gone, 1, 0, 0, 0) && apple_kevent(q, &gone, 1, 0, 0, 0) == -1 && *apple___error() == 2);
            apple_send(client, "a", 1, 0); usleep(10000); check(apple_send(client, "a", 1, 0) == -1 && *apple___error() == 32);   // no signal
            check(!apple_close(client) && !apple_close(q) && !apple_close(copy) && apple_kevent(copy, 0, 0, e, 4, &none) == -1 && *apple___error() == 9);

            struct apple_action action = {on_user_signal, 0, 2}, old;
            sigset_t no_signals; sigemptyset(&no_signals); sigprocmask(SIG_SETMASK, &no_signals, 0);     // what runs the tests can hold them back
            check(!apple_sigaction(30, &action, &old) && !apple_raise(30) && caught == 30 && !apple_sigaction(30, 0, &old) && old.handler == on_user_signal);
            printf("fine\n");
        }
        """#, "test.c")
        let built = try runProcess(["clang", "-std=gnu17", "-Wno-everything", folder + "/test.c", "-lm", "-o", folder + "/test"])
        #expect(built.status == 0, "\(built.errors)")
        let ran = try runProcess([folder + "/test"])
        #expect(ran.output == "fine\n", "\(ran.output) \(ran.status) \(ran.errors)")
    }

    @Test func projectsAndPodsLinkThem() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for (name, number) in [("Direct", 3), ("Podded", 4)] {
            try makeLibrary(name, library: "lib\(name).a", archive: "lib\(name).a", files: [("int \(name)_number(void) { return \(number); }", [])])
            let headers = "Package/\(name).xcframework/ios-arm64_x86_64-simulator/Headers"
            try write("int \(name)_number(void);", headers + "/\(name).h")
            try write("module \(name) { header \"\(name).h\" }", headers + "/module.modulemap")
        }
        try write("{ \"compiledLibrarySupport\": \"\(support)\" }", "toolchain.json")
        // Linked only on Macs, so it isn't built here
        try write("// swift-tools-version: 5.9\nimport PackageDescription\nlet package = Package(name: \"MacOnly\", products: [.library(name: \"MacOnly\", targets: [\"MacOnly\"])], targets: [.target(name: \"MacOnly\")])\n", "Package/MacOnly/Package.swift")
        try write("import Cocoa", "Package/MacOnly/Sources/MacOnly/Keys.swift")
        try write("import Direct\nimport Podded\nprint(Direct_number() + Podded_number())", "Package/main.swift")
        let settings = "SDKROOT = iphoneos; PRODUCT_NAME = \"$(TARGET_NAME)\"; SWIFT_VERSION = 5.0; IPHONEOS_DEPLOYMENT_TARGET = 17.0;"
        func list(_ id: String, _ more: String) -> String {
            """
            \(id) = {isa = XCConfigurationList; buildConfigurations = (\(id)1); defaultConfigurationName = Debug; };
            \(id)1 = {isa = XCBuildConfiguration; buildSettings = {\(more)}; name = Debug; };
            """
        }
        try write("""
        // !$*UTF8*$!
        {archiveVersion = 1; objectVersion = 56; rootObject = P; objects = {
        P = {isa = PBXProject; buildConfigurationList = PL; mainGroup = G; targets = (T, V); packageReferences = (LP); };
        G = {isa = PBXGroup; children = (FM, FD); sourceTree = "<group>"; };
        FM = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = main.swift; sourceTree = "<group>"; };
        FD = {isa = PBXFileReference; lastKnownFileType = wrapper.xcframework; path = Direct.xcframework; sourceTree = "<group>"; };
        BM = {isa = PBXBuildFile; fileRef = FM; }; BD = {isa = PBXBuildFile; fileRef = FD; }; BE = {isa = PBXBuildFile; fileRef = FD; };
        LP = {isa = XCLocalSwiftPackageReference; relativePath = MacOnly; }; MP = {isa = XCSwiftPackageProductDependency; productName = MacOnly; };
        BP = {isa = PBXBuildFile; platformFilters = (macos, ); productRef = MP; };
        T = {isa = PBXNativeTarget; packageProductDependencies = (MP); buildConfigurationList = TL; buildPhases = (TS, TF, TE); dependencies = (TD); name = App; productType = "com.apple.product-type.tool"; };
        TS = {isa = PBXSourcesBuildPhase; files = (BM); }; TF = {isa = PBXFrameworksBuildPhase; files = (BD, BP); };
        TE = {isa = PBXCopyFilesBuildPhase; dstPath = ""; dstSubfolderSpec = 10; files = (BE); name = "Embed Frameworks"; };
        TD = {isa = PBXTargetDependency; target = V; };
        V = {isa = PBXAggregateTarget; buildConfigurationList = VL; buildPhases = (VS); dependencies = (); name = Podded; };
        VS = {isa = PBXShellScriptBuildPhase; files = (); inputPaths = ("${SRCROOT}/Podded-xcframeworks.sh", "${SRCROOT}/Podded.xcframework");
              name = "[CP] Copy XCFrameworks"; outputPaths = (); shellPath = /bin/sh; shellScript = "exit 1"; };
        \(list("PL", settings))
        \(list("TL", "OTHER_LDFLAGS = \"-l\\\"Podded\\\"\";"))
        \(list("VL", ""))
        }; }
        """, "Package/App.xcodeproj/project.pbxproj")
        let build = try runProcess([Bundle.main.bundlePath + "/simbuild", "build", folder + "/Package/App.xcodeproj", "--target", "App", "-o", folder + "/out",
                                    "--toolchain", folder + "/toolchain.json"])
        #expect(build.status == 0, "\(build.output)\(build.errors)")
        let plan = try JSONDecoder().decode(BuildPlan.self, from: Data(contentsOf: URL(fileURLWithPath: folder + "/out/plan.json")))
        let program = try #require(plan.tasks.first { $0.description == "Link App" }).outputs[0]
        #expect(try runProcess([program]).output == "7\n")
        #expect(!plan.tasks.contains { $0.description.contains("Embed") })
    }
    #endif

    @Test func saysWhyNot() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try write("not a library", "library.a")
        #expect(throws: SimBuildError.self) { try BinaryLibrary.members(of: folder + "/library.a") }
        #expect(throws: SimBuildError.self) { try BinaryLibrary.find(in: folder + "/Missing.xcframework") }
    }

    /// A library that a package only offers as a download that can't be had here: the user built it for Linux. Its module names the library to
    /// link, which is found too where a dynamic library already holds it.
    @Test func ownLibrary() throws {
        try write("// swift-tools-version: 5.9\nimport PackageDescription\nlet package = Package(name: \"Package\", dependencies: [.package(path: \"../Inner\")], targets: [.executableTarget(name: \"Tool\", dependencies: [.product(name: \"Shell\", package: \"Inner\")])])", "Package/Package.swift")
        try write("// swift-tools-version: 5.9\nimport PackageDescription\nlet package = Package(name: \"Inner\", products: [.library(name: \"Shell\", type: .dynamic, targets: [\"Shell\"])], targets: [.target(name: \"Shell\", dependencies: [\"Blocked\"]), .binaryTarget(name: \"Blocked\", path: \"Blocked.xcframework\")])", "Inner/Package.swift")
        try write("@_exported import Blocked\npublic func shell() -> Int32 { blocked_number() }", "Inner/Sources/Shell/Shell.swift")
        try write("import Shell\nprint(shell(), blocked_number())", "Package/Sources/Tool/main.swift")
        try write("<plist version=\"1.0\"><dict><key>AvailableLibraries</key><array/><key>CFBundlePackageType</key><string>XFWK</string><key>XCFrameworkFormatVersion</key><string>1.0</string></dict></plist>", "Inner/Blocked.xcframework/Info.plist")
        try write("int blocked_number(void) { return 12; }", "blocked.c")
        try write("int blocked_number(void);", "libraries/Blocked/include/blocked.h")
        try write("module Blocked { header \"blocked.h\" link \"blocked\" export * }", "libraries/Blocked/include/module.modulemap")
        try write("{}", "toolchain.json")
        #expect(try runProcess(["clang", "-c", folder + "/blocked.c", "-o", folder + "/blocked.o"]).status == 0)
        #expect(try runProcess(["ar", "rcs", folder + "/libraries/Blocked/libblocked.a", folder + "/blocked.o"]).status == 0)
        let build = try runProcess(["env", "SIM_LIBRARIES=" + folder + "/libraries", Bundle.main.bundlePath + "/simbuild", "build", folder + "/Package", "-o", folder + "/out", "--toolchain", folder + "/toolchain.json"])
        #expect(build.status == 0, "\(build.output)\(build.errors)")
        let plan = try JSONDecoder().decode(BuildPlan.self, from: Data(contentsOf: URL(fileURLWithPath: folder + "/out/plan.json")))
        let program = try #require(plan.tasks.first { $0.description == "Link Tool" }).outputs[0]
        #expect(try runProcess([program]).output == "12 12\n")
        // A shared one is found in its place.
        try FileManager.default.removeItem(atPath: folder + "/libraries/Blocked/libblocked.a")
        #expect(try runProcess(["clang", "-shared", "-fPIC", folder + "/blocked.c", "-o", folder + "/libraries/Blocked/libblocked.so"]).status == 0)
        let again = try runProcess(["env", "SIM_LIBRARIES=" + folder + "/libraries", Bundle.main.bundlePath + "/simbuild", "build", folder + "/Package", "-o", folder + "/out2", "--toolchain", folder + "/toolchain.json"])
        #expect(again.status == 0, "\(again.output)\(again.errors)")
        #expect(try runProcess([program.replacingOccurrences(of: folder + "/out/", with: folder + "/out2/")]).output == "12 12\n")
    }

    /// Mozilla's libraries have their versions in the address of the download.
    @Test func rustLibraries() {
        let night = "https://firefox-ci-tc.services.mozilla.com/api/index/v1/task/project.application-services.v2.swift.164.20261230050353/artifacts/public/build/MozillaRustComponents.xcframework.zip"
        #expect(RustLibrary(target: "MozillaRustComponents", address: night)?.version == "20261230050353")
        #expect(RustLibrary(target: "FocusRustComponents", address: "https://archive.mozilla.org/pub/app-services/releases/164.0/FocusRustComponents.xcframework.zip")?.version == "164.0")
        #expect(RustLibrary(target: "Other", address: night) == nil)
    }

    /// Scripts that were written on a Mac
    @Test func programsOfAMac() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try write("let version = \"164.0.2026\"\nnone\n", "text")
        try write(#"grep -E -o "\d+\.\d+" text; grep -o "[\d.]*6" text; grep -Po '\d{4}' text; env -i A=1 bash -c 'grep -cE "\d" text'"#, "script.sh")
        let text = try JSONEncoder().encode(ScriptSpec(shell: "/bin/bash", script: folder + "/script.sh", directory: folder, environment: [:], outputs: []))
        try text.write(to: URL(fileURLWithPath: folder + "/spec.json"))
        let run = try runProcess([Bundle.main.bundlePath + "/simbuild", "tool", "run-script", "--spec", folder + "/spec.json", "--stamp", folder + "/stamp"])
        #expect(run.output == "164.0\n164.0.2026\n2026\n1\n", "\(run.errors)")
    }
}
