import Foundation
import Testing
@testable import SimBuildCore

@Suite struct BazelTests {
    private let folder = FileManager.default.temporaryDirectory.appendingPathComponent("bazel-\(UUID().uuidString)").path

    private func write(_ text: String, _ path: String) throws { try Files.writeIfChanged(text, to: folder + "/work/" + path) }

    private func options(_ overrides: [String: String] = [:]) -> LoadOptions {
        var toolchain = Toolchain()
        let scripts = URL(fileURLWithPath: #filePath).pathComponents.dropLast(4).joined(separator: "/").dropFirst() + "/scripts"
        toolchain.bazelReader = ["python3", "-I", scripts + "/read-bazel.py"]
        return LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: folder + "/out"), toolchain: toolchain, overrides: overrides)
    }

    /// An app with a library in Swift, one in Objective-C, a macro of the workspace's own, a command that makes code, and a bundle.
    private func workspace() throws {
        try write("module(name = \"hello\")\nhttp_file(name = \"table\", urls = [\"https://example.com/table.zip\"], sha256 = \"00\")\n", "MODULE.bazel")
        try write("""
        def library(name, **kwargs):
            swift_library(name = name, module_name = name, srcs = native.glob(["Sources/**/*.swift"], exclude = ["Sources/Old*"]), **kwargs)
        PARTS = ["One", "Two"]
        """, "rules/library.bzl")
        try write("""
        load("@build_bazel_rules_apple//apple:ios.bzl", "ios_application")
        load("@build_bazel_rules_apple//apple:resources.bzl", "apple_resource_bundle")
        config_setting(name = "extras", flag_values = {":withExtras": "True"})
        bool_flag(name = "withExtras", build_setting_default = False)
        apple_resource_bundle(name = "Pages", resources = ["Root.txt"], structured_resources = glob(["pages/**"]), strip_structured_resources_prefixes = ["pages"])
        ios_application(
            name = "Hello", bundle_id = "app.hello", families = ["iphone", "ipad"], minimum_os_version = "16.0", infoplists = ["Info.plist"],
            resources = [":Pages"], deps = ["//Kit"] + select({":extras": ["//Extra:Extra"], "//conditions:default": []}),
        )
        """, "App/BUILD")
        try write("<plist version=\"1.0\"><dict><key>Greeting</key><string>hi</string></dict></plist>", "App/Info.plist")
        for file in ["Root.txt", "pages/a/same.html", "pages/b/same.html"] { try write(file, "App/" + file) }
        try write("""
        load("//rules:library.bzl", "library", "PARTS")
        library(name = "Kit", deps = ["//Tools:Tools", ":Names"], copts = ["-warnings-as-errors", "-DKIT"])
        genrule(
            name = "MakeNames", srcs = ["names.txt", "@table//file"], outs = ["{}.swift".format(p) for p in PARTS] + ["unused.txt"],
            cmd = "$(location //Tools:maker) $(location names.txt) > $(location One.swift); cp $(location @table//file) $(location unused.txt); echo $$HOME $(TARGET_CPU) $(RULEDIR) $(location //Tools:plain)",
            tools = ["//Tools:maker", "//Tools:plain"],
        )
        swift_library(name = "Names", srcs = [":MakeNames"])
        """, "Kit/BUILD.bazel")
        for file in ["Sources/Kit.swift", "Sources/Deep/More.swift", "Sources/OldKit.swift", "names.txt"] { try write("", "Kit/" + file) }
        try write("""
        objc_library(name = "Tools", module_name = "Tools", srcs = glob(["*.m"]), hdrs = glob(["Public/**/*.h"]), includes = ["Public"], sdk_frameworks = ["UIKit"], defines = ["TOOLS=1"])
        cc_library(name = "plain", srcs = ["plain.c", "plain.h"], copts = ["-std=c11"], includes = ["Public"])
        swift_binary(name = "maker", srcs = ["main.swift"])
        """, "Tools/BUILD")
        for file in ["Tools.m", "Public/Tools/Tools.h", "main.swift", "plain.c", "plain.h"] { try write("", "Tools/" + file) }
        try write("swift_library(name = \"Extra\", srcs = [\"Extra.swift\"])", "Extra/BUILD"); try write("", "Extra/Extra.swift")
    }

    @Test func readsAWorkspace() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try workspace()
        let graph = try Workspace.load(folder + "/work", options: options()), root = folder + "/work"
        let app = try #require(graph.targets["//App:Hello"]), kit = try #require(graph.targets["//Kit:Kit"]), tools = try #require(graph.targets["//Tools:Tools"])
        #expect(app.kind == .application && app.settings.string("PRODUCT_BUNDLE_IDENTIFIER") == "app.hello" && app.settings.string("IPHONEOS_DEPLOYMENT_TARGET") == "16.0")
        #expect(app.settings.string("TARGETED_DEVICE_FAMILY") == "1,2")
        #expect(kit.sources.map(\.path).sorted() == ["Deep/More.swift", "Kit.swift"].map { root + "/Kit/Sources/" + $0 })
        #expect(kit.settings.string("PRODUCT_MODULE_NAME") == "Kit" && kit.settings.string("OTHER_SWIFT_FLAGS").contains("-DKIT") && !kit.settings.string("OTHER_SWIFT_FLAGS").contains("errors"))
        #expect(tools.headerList?.module == [root + "/Tools/Public/Tools/Tools.h"] && tools.headerList?.defines == ["TOOLS=1"] && tools.systemFrameworks == ["UIKit"])
        #expect(graph.targets["//Extra:Extra"] == nil)

        let info = try #require(NSDictionary(contentsOfFile: app.settings.string("INFOPLIST_FILE")))
        #expect(info["Greeting"] as? String == "hi")
        // Files of the same name keep their folders
        let pages = try #require(graph.targets["//App:Pages"])
        #expect(pages.kind == .bundle && pages.copyPhases.map { $0.destination.lastPathComponent } == ["a", "b"])
        #expect(pages.copyPhases.flatMap(\.items) == ["a", "b"].map { .file(root + "/App/pages/\($0)/same.html") })
    }

    @Test func flagsOfTheWorkspaceAreSettings() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try workspace()
        #expect(try Workspace.load(folder + "/work", options: options(["//App:withExtras": "True"])).targets["//Extra:Extra"] != nil)
    }

    @Test func runsCommands() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try workspace()
        let graph = try Workspace.load(folder + "/work", options: options())
        let command = try #require(graph.targets["//Kit:MakeNames"]?.scripts.first)
        #expect(command.outputs.map(\.lastPathComponent) == ["One.swift", "Two.swift", "unused.txt"] && command.outputs[0].hasSuffix("/bazel-workspace/bazel-out/Kit/One.swift"))
        #expect(command.script.contains("bazel-out/Tools/maker Kit/names.txt > bazel-out/Kit/One.swift; cp bazel-out/external/table/table.zip bazel-out/Kit/unused.txt; echo $HOME ios_sim_arm64 bazel-out/Kit bazel-out/Tools/libplain.a\n"))
        #expect(graph.targets["//Tools:plain.a"]?.scripts.first?.script.contains("-std=c11") == true)
        #expect(graph.targets["//Kit:Names"]?.sources.map(\.path.lastPathComponent) == ["One.swift", "Two.swift"])
        #expect(graph.targets["//Tools:maker"]?.scripts.first?.script.contains("-module-name maker") == true)
        #expect(graph.targets["@table//file:file"]?.scripts.first?.script.contains("curl") == true)
    }

    /// Rules that the workspace writes itself: one hands files on to the next, and their commands run in the right order.
    @Test func runsRulesOfTheWorkspace() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try write("words = use_repo_rule(\"//rules:make.bzl\", \"words\")\nwords(name = \"greetings\", source = \"//App:hello.txt\")\n", "MODULE.bazel")
        try write("""
        Joined = provider(fields = ["text", "count"])

        def _join(ctx):
            parts = []
            for f in ctx.files.srcs:
                part = ctx.actions.declare_file(ctx.label.name + "/" + f.basename + ".part")
                args = ctx.actions.args()
                args.add(f)
                args.add("--out", part)
                ctx.actions.run_shell(inputs = [f], outputs = [part], arguments = [args], command = "cat $1 > $3; echo $2 >> $3")
                parts.append(part)
            out = ctx.outputs.out
            ctx.actions.run_shell(inputs = parts, outputs = [out], command = "(echo '/*'; cat {}; echo '*/') > {}".format(" ".join([p.path for p in parts]), out.path))
            return [DefaultInfo(files = depset([out])), Joined(text = out, count = len(parts)), OutputGroupInfo(parts = depset(parts))]

        join = rule(implementation = _join, attrs = {"srcs": attr.label_list(allow_files = True), "out": attr.output()})

        def _count(ctx):
            out = ctx.actions.declare_file(ctx.label.name + ".swift")
            ctx.actions.expand_template(template = ctx.file._form, output = out, substitutions = {"{N}": str(ctx.attr.of[Joined].count)})
            return [DefaultInfo(files = depset([out], transitive = [ctx.attr.of.files]))]

        count = rule(implementation = _count, attrs = {"of": attr.label(providers = [Joined]), "_form": attr.label(default = "//rules:form.txt", allow_single_file = True)})

        def _piece(ctx):
            ctx.actions.write(output = ctx.outputs.out, content = ctx.attr.text)

        piece = rule(implementation = _piece, attrs = {"text": attr.string()}, outputs = {"out": "%{name}.plist"})

        def _words(rctx):
            rctx.file("words.txt", rctx.read(rctx.path(rctx.attr.source)) + "more")
            rctx.file("BUILD", "exports_files([\\"words.txt\\"])")

        words = repository_rule(implementation = _words, attrs = {"source": attr.label()})
        """, "rules/make.bzl")
        try write("#include <words.h>\n#include <stdio.h>\nint main(void) { printf(\"let told = %d\\n\", words()); }\n", "App/teller.c")
        try write("int words(void);\n", "App/words/words.h"); try write("#include \"words.h\"\nint words(void) { return 7; }\n", "App/words.c")
        try write("let count = {N}\n", "rules/form.txt"); try write("", "rules/BUILD"); try write("hello \(UUID().uuidString)\n", "App/hello.txt")
        try write("""
        load("//rules:make.bzl", "join", "count", "piece")
        join(name = "Joined", srcs = ["hello.txt", "@greetings//:words.txt"], out = "All.swift")
        count(name = "Count", of = ":Joined")
        filegroup(name = "Parts", srcs = [":Joined"], output_group = "parts")
        swift_library(name = "Kit", srcs = [":Count", ":Told"], data = [":Parts"])
        genrule(name = "Told", outs = ["Told.swift"], tools = [":teller"], cmd = "$(location :teller) > $@")
        cc_binary(name = "teller", srcs = ["teller.c"], deps = [":words"], linkopts = ["-Wl,-dead_strip"])
        cc_library(name = "words", srcs = ["words.c"], hdrs = ["words/words.h"], includes = ["words"])
        ios_application(name = "App", bundle_id = "a.b", deps = [":Kit"], infoplists = [":Version", ":Name"])
        genrule(name = "Version", outs = ["Version.plist"], srcs = ["version.txt"], cmd = "echo '<plist version=\\"1.0\\"><dict><key>V</key><string>'$$(cat $<)'</string></dict></plist>' > $@")
        piece(name = "Name", text = "<plist version=\\"1.0\\"><dict><key>N</key><string>n</string></dict></plist>")
        """, "App/BUILD")
        try write("1.2\n", "App/version.txt")
        let graph = try Workspace.load(folder + "/work", options: options())
        #expect(graph.targets["//App:Kit"]?.sources.map(\.path.lastPathComponent) == ["Count.swift", "All.swift", "Told.swift"])
        let info = NSDictionary(contentsOfFile: try #require(graph.targets["//App:App"]).settings.string("INFOPLIST_FILE"))
        #expect(info?["V"] as? String == "1.2" && info?["N"] as? String == "n")
        let scripts = try ["//App:Joined", "//App:Count", "//App:words.a", "//App:teller", "//App:Told"].map { try #require(graph.targets[$0]?.scripts.first) }
        for script in scripts {
            let file = folder + "/step.sh"; try Files.writeIfChanged(script.script, to: file)
            let ran = try runProcess(["/bin/bash", file]); #expect(ran.status == 0, "\(ran.errors)\(ran.output)")
        }
        let made = try [0, 1, 4].map { scripts[$0] }.map { try String(contentsOfFile: try #require($0.outputs.first), encoding: .utf8) }
        #expect(made[0].hasPrefix("/*\nhello ") && made[0].hasSuffix("more--out\n*/\n") && made[1] == "let count = 2\n" && made[2] == "let told = 7\n", "\(made)")
    }

    /// Programs for a Mac aren't any use here, so a select that knows this computer's kind takes that, and flags for ARM stay out on Intel.
    @Test func leavesOutWhatIsForOtherProcessors() throws {
        #expect(["-DARCH_ARM64", "-DHAVE_NEON=1", "-DNEON"].allSatisfy(BazelLoader.saysARM) && !["-DARMOR", "-DNEONATE", "-O3"].contains(where: BazelLoader.saysARM))
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for file in ["mix.c", "mix_neon.c", "mix_sse2.c", "mix_avx2.c", "mix_arm64.S"] { try write("", "mix/" + file) }
        let sources = BazelLoader.forIntel(["mix.c", "mix_neon.c", "mix_arm64.S"].map { SourceFile(path: folder + "/work/mix/" + $0) })
        #expect(sources.map(\.path.lastPathComponent) == ["mix.c", "mix_avx2.c", "mix_sse2.c"] && sources.map { $0.flags } == [[], ["-mavx2", "-mfma"], ["-msse2"]])
    }

    /// The compiler of a Mac is asked for things that the one here doesn't know.
    @Test func macToolsUseTheComputersOwn() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let maker = try #require(options().toolchain.bazelReader.last).deletingLastPathComponent + "/mac-tools.sh"
        try write("int three(void) { return 3; }\n", "three.c"); try write("int three(void);\nint main(void) { return three(); }\n", "main.c")
        let result = try runProcess(["/bin/bash", "-c", """
        set -e; cd '\(folder)/work'; bash '\(maker)' tools; export PATH=$PWD/tools/bin:$PATH
        sdk=$(xcrun --sdk iphonesimulator --show-sdk-path); [ -d "$sdk" ]; [ -d "$(xcode-select -p)/Platforms/iPhoneSimulator.platform" ]
        xcrun clang -arch arm64 -isysroot "$sdk" -miphonesimulator-version-min=13.0 --target=arm64-apple-ios13.0-simulator -c three.c -o three.o
        libtool -static -o one.a three.o; libtool -static -o libthree.a one.a; lipo -create libthree.a -output all.a
        clang main.c all.a -o main; nm -m main | grep -qE '\\(__TEXT,__text\\) external _three$'; nm main | grep -q ' T _three$'; status=0; ./main || status=$?; echo "status $status"
        python3 -I -c 'import zipfile; zipfile.ZipFile("x.zip", "w").writestr("in/side.txt", "hello")'; mkdir out; tar -xzf x.zip --directory out; cat out/in/side.txt
        """])
        #expect(result.status == 0 && result.output == "status 3\nhello", "\(result.output)\(result.errors)")
    }
}
