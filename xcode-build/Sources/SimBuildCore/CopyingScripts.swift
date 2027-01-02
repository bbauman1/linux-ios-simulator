import Foundation

extension ScriptPhase {
    /// Whether the script does nothing but copy files into the built app. Projects pick a settings file for each configuration that way,
    /// and seldom name what the script makes.
    var onlyCopies: Bool {
        var text = script.replacing(#/\\\n/#, with: " ").replacing(#/(^|\n)\s*#[^\n]*/#) { String($0.output.1) }.replacing(#/\s#[^\n"']*(?=\n|$)/#, with: "")
        guard text.contains(#/\$\{?(TARGET_BUILD_DIR|BUILT_PRODUCTS_DIR|CODESIGNING_FOLDER_PATH|CONFIGURATION_BUILD_DIR)\b/#), text.contains(#/\b(cp|rsync|ditto)\s/#), !text.contains("`") else { return false }
        for inner in text.matches(of: #/\$\(\s*(\w+)/#) where !["basename", "dirname", "echo", "pwd", "tr", "cd"].contains(String(inner.output.1)) { return false }
        text = text.replacing(#/"(\\.|[^"\\])*"|'[^']*'/#, with: "Q").replacing(#/\$\{[^}]*\}|\$[\w@?*#]+/#, with: "Q").replacing(#/\d?>+\s*(&\d|[^\s;&|]+)/#, with: " ")
        if text.contains(#/\bcase\s/#) { text = text.replacing(#/(\bin|;;|\n)\s*\(?[\w*.|\s-]+\)/#) { String($0.output.1) + "\n" } }
        let words: Set = ["cp", "rsync", "ditto", "mkdir", "touch", "echo", "printf", "exit", "return", "cd", "test", "[", "[[", "set", "export", "local", "fi", "done", "esac", "for", "case", "true", "false", ":", "basename", "dirname", "pwd", "tr", "in"]
        for part in text.split(whereSeparator: { ";\n&|(){}".contains($0) }) {
            var rest = part.split(whereSeparator: \.isWhitespace)[...]
            while let w = rest.first, ["if", "then", "else", "elif", "do", "while", "!"].contains(w) || w.contains(#/^\w+\+?=/#) { rest = rest.dropFirst() }
            guard let first = rest.first else { continue }
            if !words.contains(String(first)) { return false }
        }
        return true
    }
}
