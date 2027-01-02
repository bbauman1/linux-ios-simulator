import Foundation

/// A library that packages only give out compiled for Apple's systems, while its makers also publish the same version for Linux.
struct LinuxLibrary: Equatable {
    var name: String, version: String
    /// Where the makers publish it, by processor
    private static let processor: String = {
        #if arch(arm64)
        "aarch64"
        #else
        "x64"
        #endif
    }()

    /// From the address of the compiled package. ONNX Runtime is given out from several places, always under this name.
    init?(_ address: String) {
        guard let match = address.firstMatch(of: #/\/pod-archive-onnxruntime-c-(\d+\.\d+\.\d+)\.zip$/#) else { return nil }
        name = "onnxruntime"; version = String(match.1)
    }

    var address: String { "https://github.com/microsoft/onnxruntime/releases/download/v\(version)/onnxruntime-linux-\(Self.processor)-\(version).tgz" }

    /// C code for what only Apple's version has: running models with Core ML. Code that asks for it hears that it isn't there.
    static let missing = """
        #include <onnxruntime/onnxruntime_c_api.h>
        #if __has_include(<onnxruntime/coreml_provider_factory.h>)
        #include <onnxruntime/coreml_provider_factory.h>
        #endif
        OrtStatusPtr OrtSessionOptionsAppendExecutionProvider_CoreML(OrtSessionOptions *options, uint32_t flags) {
          return OrtGetApiBase()->GetApi(ORT_API_VERSION)->CreateStatus(ORT_NOT_IMPLEMENTED, "Core ML can't run models here");
        }

        """

    /// Whether a word for the linker says where such a library is
    static func isPlace(_ word: String) -> Bool { word.hasPrefix("-L/") && word.contains("/tapsim/libraries/") }

    /// The library's path. It is downloaded the first time and stays in the cache.
    func download() throws -> String {
        let environment = ProcessInfo.processInfo.environment
        let cache = environment["XDG_CACHE_HOME"].flatMap { $0.hasPrefix("/") ? $0 : nil } ?? NSHomeDirectory().appending(path: ".cache")
        let folder = cache.appending(path: "tapsim/libraries/\(name)-\(version)"), library = folder.appending(path: "lib\(name).so.1")
        if Files.exists(library) { return library }
        let work = "\(folder).new-\(ProcessInfo.processInfo.processIdentifier)"
        try FileManager.default.createDirectory(atPath: work, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(atPath: work) }
        let archive = work.appending(path: "archive.tgz")
        let loaded = try runProcess(["curl", "-fsSL", "--retry", "3", "-o", archive, address])
        guard loaded.status == 0 else { throw SimBuildError("\(address) could not be downloaded: \(loaded.errors.trimmed)") }
        let unpacked = try runProcess(["tar", "-xzf", archive, "-C", work, "--strip-components=1", "--no-same-owner"])
        guard unpacked.status == 0 else { throw SimBuildError("\(address) could not be unpacked: \(unpacked.errors.trimmed)") }
        try FileManager.default.removeItem(atPath: archive)
        guard Files.exists(work.appending(path: "lib/lib\(name).so.1")) else { throw SimBuildError("\(address) has no lib\(name).so.1") }
        if rename(work.appending(path: "lib"), folder) != 0, !Files.exists(library) { throw SimBuildError("cannot write \(folder)") }
        return library
    }
}
