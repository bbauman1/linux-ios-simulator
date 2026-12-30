import Foundation

/// Turns the PDF and SVG images of asset catalogs into PNG files, as Xcode does. Nothing in the simulator can draw them.
enum VectorImages {
    /// iPhones have three pixels per point.
    static let scale = 3.0

    /// Replaces the renditions that could be drawn, and returns the files that were made and what went wrong.
    static func render(_ images: inout [String: CompiledAssets.Image], from sources: [String: String],
                       into output: String) -> (made: Set<String>, unused: Set<String>, warnings: [Diagnostic]) {
        var wanted: [String: String] = [:]  // new file to source
        for image in images.values {
            for file in image.renditions.map(\.file) {
                guard ["pdf", "svg"].contains(file.pathExtension.lowercased()), let source = sources[file] else { continue }
                wanted[file + ".png"] = source
            }
        }
        let list = wanted.sorted { $0.key < $1.key }
        guard !list.isEmpty else { return ([], [], []) }
        try? FileManager.default.createDirectory(atPath: output.appending(path: "files"), withIntermediateDirectories: true)
        let failures = Failures()
        DispatchQueue.concurrentPerform(iterations: list.count) { index in
            let target = output.appending(path: list[index].key)
            if isNewer(target, than: list[index].value) { return }
            if let problem = draw(list[index].value, target) { failures.add(list[index].key, problem) }
        }
        let failed = failures.all
        var unused: Set<String> = []
        for (name, image) in images {
            for (index, rendition) in image.renditions.enumerated() {
                let file = rendition.file + ".png"
                guard wanted[file] != nil, failed[file] == nil else { continue }
                images[name]?.renditions[index].file = file
                images[name]?.renditions[index].scale = scale
                if image.preservesVector { images[name]?.renditions[index].vector = rendition.file } else { unused.insert(rendition.file) }
            }
        }
        // One missing program would otherwise give a warning for every image.
        var seen: Set<String> = []
        let warnings = failed.sorted { $0.key < $1.key }.filter { seen.insert($0.value).inserted }
            .map { Diagnostic(severity: .warning, message: $0.value, path: wanted[$0.key]) }
        return (Set(wanted.keys.filter { failed[$0] == nil }), unused, warnings)
    }

    /// Draws Icon Composer files. Returns the picture of each icon.
    static func render(_ icons: [String: String], into output: String) -> (made: [String: String], warnings: [Diagnostic]) {
        var made: [String: String] = [:], warnings: [Diagnostic] = []
        for (name, folder) in icons.sorted(by: { $0.key < $1.key }) {
            let file = "files/\(stableHash(Data(folder.utf8)))-icon.png", target = output.appending(path: file)
            let drawing = target + ".svg"
            defer { try? FileManager.default.removeItem(atPath: drawing) }
            do {
                guard let svg = ComposedIcon.svg(folder) else { throw SimBuildError("cannot read this icon") }
                try Files.writeIfChanged(svg, to: drawing)
                if let problem = draw(drawing, target, scale: 1) { throw SimBuildError(problem) }
                made[name] = file
            } catch { warnings.append(Diagnostic(severity: .warning, message: "\(error)", path: folder)) }
        }
        return (made, warnings)
    }

    private static func isNewer(_ file: String, than source: String) -> Bool {
        func date(_ path: String) -> Date? {
            (try? FileManager.default.attributesOfItem(atPath: path))?[.modificationDate] as? Date
        }
        guard let made = date(file), let changed = date(source) else { return false }
        return made >= changed
    }

    /// Returns what went wrong.
    private static func draw(_ source: String, _ target: String, scale: Double = Self.scale) -> String? {
        let isPDF = source.pathExtension.lowercased() == "pdf"
        // pdftocairo adds ".png" itself.
        let command = isPDF
            ? ["pdftocairo", "-png", "-singlefile", "-transp", "-r", String(Int(72 * scale)), source, target.deletingPathExtension]
            : ["rsvg-convert", "--zoom", String(scale), "--format", "png", "--output", target, source]
        guard let result = try? runProcess(command) else { return "cannot run \(command[0])" }
        if result.status == 127 {
            return "\(command[0]) is needed for \(isPDF ? "PDF" : "SVG") images: install \(isPDF ? "poppler-utils" : "librsvg2-bin")"
        }
        guard result.status == 0, Files.exists(target) else {
            return "cannot draw this image: \(result.errors.split(separator: "\n").first.map(String.init) ?? "\(command[0]) failed")"
        }
        return nil
    }

    private final class Failures: @unchecked Sendable {
        private let lock = NSLock()
        private var problems: [String: String] = [:]
        func add(_ file: String, _ problem: String) { lock.withLock { problems[file] = problem } }
        var all: [String: String] { lock.withLock { problems } }
    }
}
