import Foundation

/// Remembers what earlier builds found out about source files, because looking through all files of a large app again takes longer
/// than compiling the one that changed.
final class SourceNotes {
    private struct Notes: Codable { var stamp: String; var answers: [String: String] = [:] }
    private struct Record: Codable { var reader = ""; var files: [String: Notes] = [:] }

    private let file: String
    private var earlier: Record
    private var current: Record

    /// `reader` is the program that asks. Another version of it may look for other things.
    init(file: String, reader: String) {
        self.file = file
        let stamp = Self.stamp(reader) ?? ""
        earlier = FileManager.default.contents(atPath: file).flatMap { try? JSONDecoder().decode(Record.self, from: $0) } ?? Record()
        if stamp.isEmpty || earlier.reader != stamp { earlier = Record() }
        current = Record(reader: stamp)
    }

    /// The answer to a question about a file's text, or nil if there is no such file.
    func answer(_ question: String, about path: String, _ find: (String) -> String) -> String? {
        if current.files[path] == nil {
            guard let stamp = Self.stamp(path) else { return nil }
            current.files[path] = earlier.files[path].flatMap { $0.stamp == stamp ? $0 : nil } ?? Notes(stamp: stamp)
        }
        if let known = current.files[path]?.answers[question] { return known }
        guard let text = readText(path) else { return nil }
        let answer = find(text)
        current.files[path]?.answers[question] = answer
        return answer
    }

    func isTrue(_ question: String, about path: String, _ find: (String) -> Bool) -> Bool {
        answer(question, about: path) { find($0) ? "yes" : "no" } == "yes"
    }

    func save() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        // Only a help for the next build.
        if let data = try? encoder.encode(current) { try? Files.writeIfChanged(data, to: file) }
    }

    /// Size and time of the last change.
    private static func stamp(_ path: String) -> String? { status(path).map { "\($0.size) \($0.time.0).\($0.time.1)" } }
    /// Seconds and nanoseconds.
    static func lastChange(_ path: String) -> (Int, Int)? { status(path)?.time }
    private static func status(_ path: String) -> (size: Int, time: (Int, Int))? {
        var info = stat()
        guard stat(path, &info) == 0 else { return nil }
        #if canImport(Darwin)
        let time = info.st_mtimespec
        #else
        let time = info.st_mtim
        #endif
        return (Int(info.st_size), (Int(time.tv_sec), Int(time.tv_nsec)))
    }
}
