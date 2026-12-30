import CoreTransferable
import Foundation
import FoundationAdditions

struct Note: Codable, Equatable, Transferable {
    var title: String
    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .json)
        ProxyRepresentation(exporting: \.title)
    }
}
struct Page: Equatable, Transferable {
    var text: String
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .html) { page in
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("page-\(UUID().uuidString).html")
            try Data(page.text.utf8).write(to: url)
            return SentTransferredFile(url)
        } importing: { Page(text: try String(contentsOf: $0.file, encoding: .utf8)) }
    }
}
@main struct Main {
    static func load<T: Transferable>(_ type: T.Type, from provider: NSItemProvider) async -> T? {
        nonisolated(unsafe) var result: T?
        await withCheckedContinuation { (next: CheckedContinuation<Void, Never>) in provider.loadTransferable(type: type) { result = try? $0.get(); next.resume() } }
        return result
    }
    static func main() async throws {
        same(Note.exportedContentTypes(), [.json, .utf8PlainText], "exported types")
        same(Note.importedContentTypes(), [.json], "imported types")
        let provider = NSItemProvider()
        provider.register(Note(title: "Milk"))
        same(provider.registeredTypeIdentifiers, ["public.json", "public.utf8-plain-text"], "registered types")
        let r1 = await load(Note.self, from: provider)
        same(r1, Note(title: "Milk"), "own type")
        let r2 = await load(String.self, from: provider)
        same(r2, "Milk", "as text")
        let r3 = await load(URL.self, from: provider)
        same(r3, nil, "a type it does not have")
        let file = NSItemProvider()
        file.register(Page(text: "<p>Hi</p>"))
        let r4 = await load(Page.self, from: file)
        same(r4, Page(text: "<p>Hi</p>"), "through a file")
        let r5 = await load(String.self, from: NSItemProvider(object: "plain"))
        same(r5, "plain", "from a plain provider")
        let r6 = try await Note(importing: Note(title: "A").exported(as: .json), contentType: .json)
        same(r6, Note(title: "A"), "data and back")
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = try await Note(title: "A").export(to: folder), second = try await Note(title: "B").export(to: folder)
        same([first, second].map(\.pathExtension), ["json", "json"], "files get the ending of their type")
        same(first == second, false, "a taken name is not used again")
        let r7 = try await Note(importing: second, contentType: nil)
        same(r7, Note(title: "B"), "read from a file")
        nonisolated(unsafe) var place: URL?
        let r8 = try await Note(title: "C").withExportedFile(contentType: .json) { @Sendable in place = $0; return try Data(contentsOf: $0).count }
        same(r8 > 0 && !FileManager.default.fileExists(atPath: place!.path), true, "a file for a moment")
        finish("CoreTransferable")
    }
}
