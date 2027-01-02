import Foundation

/// `BOOL` and `bool` are one type in Objective-C on Apple's 64-bit systems. In GNUstep they are two, and clang refuses a block that
/// takes the one where the other is asked for. Both are passed in the same way, so the block's own list is changed to what clang
/// asked for. Nothing in the text tells which one that is, so a file is compiled as it stands first, and again if clang complains.
enum BoolBlocks {
    static func concerns(_ text: String) -> Bool {
        text.contains("BOOL") || text.contains("bool") ? text.contains("^") || text.contains(#/(?m)^[A-Za-z_][^;\n]*\([^;\n]*\b(bool|BOOL)\b[^;\n]*\)\s*\{/#) : false
    }

    /// The text with changed parameters of the blocks that clang's errors are about, or nil when there are no such errors.
    static func rewrite(_ text: String, path: String, errors: String) -> String? {
        var bytes = Array(text.utf8), edits: [Int: [UInt8]] = [:]
        var starts = [0]; for (i, b) in bytes.enumerated() where b == 10 { starts.append(i + 1) }
        for line in errors.split(separator: "\n") where line.hasPrefix(path + ":") && line.contains("incompatible block pointer types") {
            let parts = line.dropFirst(path.utf8.count + 1).split(separator: ":", maxSplits: 2)
            // Two types stand in quotes, the wanted one and the given one. Clang turns the order around for values that are returned or sent.
            let types = line.matches(of: #/'([^']*\(\^[^']*)'/#).map { String($0.1) }
            guard parts.count == 3, let row = Int(parts[0]), let column = Int(parts[1]), row <= starts.count, types.count >= 2,
                  let caret = bytes[(starts[row - 1] + column - 1)...].firstIndex(of: UInt8(ascii: "^")), let open = bytes[caret...].firstIndex(of: UInt8(ascii: "(")) else { continue }
            let isLast = line.contains(#/(passing|sending|returning) '/#)
            let wanted = words(parameters(of: isLast ? types[1] : types[0]))
            var depth = 0, close = open
            while close < bytes.count { if bytes[close] == UInt8(ascii: "(") { depth += 1 } else if bytes[close] == UInt8(ascii: ")") { depth -= 1; if depth == 0 { break } }; close += 1 }
            guard close < bytes.count else { continue }
            let own = String(decoding: bytes[open...close], as: UTF8.self).matches(of: #/\b(bool|BOOL)\b/#)
            let list = String(decoding: bytes[open...close], as: UTF8.self)
            guard own.count == wanted.count else { continue }
            for (found, name) in zip(own, wanted) where found.1 != name { edits[open + list[..<found.range.lowerBound].utf8.count] = Array(name.utf8) }
        }
        // A function that a header declares with the other word. Clang's next note says where that is.
        let lines = errors.split(separator: "\n")
        for (index, line) in lines.enumerated() where line.hasPrefix(path + ":") && line.contains("error: conflicting types for '") {
            guard let note = lines[index...].first(where: { $0.contains("note: previous declaration is here") }),
                  let place = note.firstMatch(of: #/^(.+?):(\d+):\d+: note/#), let row = Int(place.2), let header = try? String(contentsOfFile: String(place.1), encoding: .utf8),
                  let own = line.dropFirst(path.count + 1).split(separator: ":").first.flatMap({ Int($0) }), own <= starts.count else { continue }
            let there = header.split(separator: "\n", omittingEmptySubsequences: false)
            guard row <= there.count else { continue }
            let wanted = words(declaration(there[(row - 1)...].joined(separator: "\n")))
            let list = declaration(String(decoding: bytes[starts[own - 1]...], as: UTF8.self)), found = list.matches(of: #/\b(bool|BOOL)\b/#)
            guard found.count == wanted.count else { continue }
            for (word, name) in zip(found, wanted) where word.1 != name { edits[starts[own - 1] + list[..<word.range.lowerBound].utf8.count] = Array(name.utf8) }
        }
        guard !edits.isEmpty else { return nil }
        // Both words have four letters
        for (place, name) in edits { bytes.replaceSubrange(place..<place + 4, with: name) }
        return String(decoding: bytes, as: UTF8.self)
    }
    private static func parameters(of type: String) -> Substring { type.range(of: "(^").map { type[$0.upperBound...] } ?? type[...] }
    /// The start of a text, up to where the first function's parameters end
    private static func declaration(_ text: String) -> Substring { text.firstIndex { $0 == ";" || $0 == "{" }.map { text[..<$0] } ?? text[...] }
    private static func words(_ text: Substring) -> [String] { text.matches(of: #/\b(bool|BOOL)\b/#).map { String($0.1) } }

    static func overlay(_ path: String, text: String, at place: String) throws -> [String] {
        try Files.writeIfChanged(text, to: place)
        let entry = "{\"type\": \"file\", \"name\": \(ToolSteps.jsonString(path)), \"external-contents\": \(ToolSteps.jsonString(place))}"
        try Files.writeIfChanged("{\"version\": 0, \"use-external-names\": \"false\", \"roots\": [\(entry)]}\n", to: place + ".yaml")
        return ["-ivfsoverlay", place + ".yaml"]
    }
}

extension ToolSteps {
    /// Runs clang on an Objective-C file, and again with changed blocks: see `BoolBlocks`.
    public static func compileBlocks(_ command: [String]) throws -> Int32 {
        guard let c = command.firstIndex(of: "-c"), c + 1 < command.count, let o = command.firstIndex(of: "-o"), o + 1 < command.count else { throw SimBuildError("compile-blocks needs -c and -o") }
        let path = command[c + 1], copy = command[o + 1].deletingPathExtension + "-blocks." + path.pathExtension
        var words = command, result = try runProcess(words)
        // A changed copy may be in use already
        var text = try String(contentsOfFile: command.firstIndex(of: "-ivfsoverlay").flatMap { i -> String? in
            guard let data = FileManager.default.contents(atPath: command[i + 1]), let map = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let roots = map["roots"] as? [[String: Any]] else { return nil }
            return roots.first { $0["name"] as? String == path }?["external-contents"] as? String
        } ?? path, encoding: .utf8)
        for _ in 0..<4 where result.status != 0 {
            guard let changed = BoolBlocks.rewrite(text, path: path, errors: result.errors) else { break }
            text = changed
            if let i = words.firstIndex(of: "-ivfsoverlay") { words.removeSubrange(i...i + 1) }
            words += try BoolBlocks.overlay(path, text: text, at: copy)
            result = try runProcess(words)
        }
        FileHandle.standardOutput.write(Data(result.output.utf8)); FileHandle.standardError.write(Data(result.errors.utf8))
        return result.status
    }
}
