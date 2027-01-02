import Foundation

/// Reads `.xcconfig` files in order, following `#include`, so that later lines win.
public enum XCConfigFile {
    public static func load(_ path: String, projectDirectory: String? = nil,
                            diagnostics: Diagnostics) -> SettingsTable {
        var stack: [String] = []
        var table = SettingsTable()
        read(standardize(path), projectDirectory: projectDirectory, stack: &stack, into: &table, diagnostics: diagnostics)
        return table
    }

    /// A file next to a missing one that shows what goes into it, such as Debug.template.xcconfig or Secrets.xcconfig.example
    static func template(for path: String) -> String? {
        let name = path.lastPathComponent, stem = name.split(separator: ".").first.map { $0.lowercased() } ?? ""
        let files = (try? FileManager.default.contentsOfDirectory(atPath: path.deletingLastPathComponent)) ?? []
        return files.sorted().first { file in
            let other = file.lowercased()
            return file != name && other.contains(stem) && other.contains("xcconfig") && ["template", "example", "sample", "dist"].contains { other.contains($0) }
        }
    }

    private static func read(_ path: String, projectDirectory: String?, stack: inout [String],
                             into table: inout SettingsTable, diagnostics: Diagnostics) {
        guard !stack.contains(path) else {
            diagnostics.warn("xcconfig includes itself", path: path)
            return
        }
        guard let text = readText(path) else {
            diagnostics.warn("cannot read xcconfig file" + (template(for: path).map { ". The project has \($0) to copy to \(path.lastPathComponent) and fill in" } ?? ""), path: path)
            return
        }
        stack.append(path)
        defer { stack.removeLast() }

        for (number, raw) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            let line = stripComment(String(raw)).trimmed
            if line.isEmpty { continue }
            if line.hasPrefix("#include") {
                let optional = line.hasPrefix("#include?")
                guard let open = line.firstIndex(of: "\""), let close = line.lastIndex(of: "\""), open < close else {
                    diagnostics.warn("malformed #include", path: path, line: number + 1)
                    continue
                }
                let name = String(line[line.index(after: open)..<close])
                let candidates = [path.deletingLastPathComponent, projectDirectory].compactMap { $0 }
                    .map { Files.onDisk(absolute(name, relativeTo: $0)) }  // Macs ignore the case of names
                if let found = candidates.first(where: { FileManager.default.fileExists(atPath: $0) }) {
                    read(found, projectDirectory: projectDirectory, stack: &stack, into: &table, diagnostics: diagnostics)
                } else if !optional {
                    diagnostics.warn("included xcconfig not found: \(name)", path: path, line: number + 1)
                }
                continue
            }
            guard let equals = assignmentIndex(line) else {
                diagnostics.warn("malformed xcconfig line: \(line)", path: path, line: number + 1)
                continue
            }
            var value = String(line[line.index(after: equals)...]).trimmed
            if value.hasSuffix(";") { value = String(value.dropLast()).trimmed }
            table.assignments.append(SettingAssignment(key: String(line[..<equals]), value: value))
        }
    }

    /// `//` starts a comment anywhere, including inside a URL, as in Xcode.
    private static func stripComment(_ line: String) -> String {
        guard let range = line.range(of: "//") else { return line }
        return String(line[..<range.lowerBound])
    }

    /// The first `=` outside `[...]`.
    private static func assignmentIndex(_ line: String) -> String.Index? {
        var depth = 0
        for index in line.indices {
            switch line[index] {
            case "[": depth += 1
            case "]": depth -= 1
            case "=" where depth == 0: return index
            default: break
            }
        }
        return nil
    }
}

func readText(_ path: String) -> String? {
    guard let data = FileManager.default.contents(atPath: path) else { return nil }
    if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]) { return String(data: data, encoding: .utf16) }
    return String(decoding: data, as: UTF8.self)
}
