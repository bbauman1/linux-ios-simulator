#if canImport(CoreTransferable)
import Foundation
import Testing
import UniformTypeIdentifiers
import FoundationAdditions
@_spi(Host) @testable import SwiftUI

@MainActor @Suite(.serialized) struct DocumentTests {
    struct Note: FileDocument {
        static let readableContentTypes = [UTType.plainText]
        var text = "fresh"
        init() {}
        init(configuration: ReadConfiguration) throws { text = String(decoding: configuration.file.regularFileContents ?? Data(), as: UTF8.self) }
        func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: Data(text.utf8)) }
    }
    struct Editor: View { @Binding var note: Note; var body: some View { Text("says \(note.text)"); Button("Change") { note.text += "!" } } }
    @Test func aDocumentAppCreatesOpensAndSavesFiles() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("documents-\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        setenv("SIM_FILES", folder.path, 1)
        defer { unsetenv("SIM_FILES"); try? FileManager.default.removeItem(at: folder) }
        try Data("old".utf8).write(to: folder.appendingPathComponent("Diary.txt"))
        let h = phone(DocumentGroup(newDocument: Note()) { file in Editor(note: file.$document) }.rootView)
        #expect(h.labels.contains("Create Document"))
        h.tap(h.element(label: "Create Document"))
        #expect(h.labels.contains("says fresh") && h.labels.contains("Untitled"))
        h.tap(h.element(label: "Change"))
        #expect(h.labels.contains("says fresh!"))
        h.tap(h.element(label: "Back"))
        try await Task.sleep(for: .milliseconds(900))
        h.render()
        #expect(h.labels.contains { $0.contains("Diary.txt") } && h.labels.contains { $0.contains("Untitled") })
        let made = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.hasPrefix("Untitled") }
        #expect(made.count == 1)
        #expect(try String(contentsOf: folder.appendingPathComponent(made[0]), encoding: .utf8) == "fresh!")
    }
    @Test func theStartScreenCanHaveItsOwnTitle() {
        struct Notes: App {
            var body: some Scene {
                DocumentGroup(viewing: Note.self) { Text($0.document.text) }
                DocumentGroupLaunchScene("My Notes") { NewDocumentButton("Start Writing") } background: { Color.yellow }
            }
        }
        let list = _SceneList(first: DocumentGroup(viewing: Note.self) { Text($0.document.text) }, next: DocumentGroupLaunchScene("My Notes") { NewDocumentButton("Start Writing") } background: { Color.yellow })
        let h = phone(list.rootView)
        #expect(h.labels.contains("My Notes") && h.labels.contains("Start Writing"))
    }
}
#endif
