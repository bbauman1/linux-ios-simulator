#if canImport(CoreTransferable)
import Foundation
import Testing
import UniformTypeIdentifiers
import FoundationAdditions
@_spi(Host) @testable import SwiftUI

extension FolderTests {
@MainActor @Suite(.serialized) struct DocumentTests {
    struct Note: FileDocument {
        static let readableContentTypes = [UTType.plainText]
        var text = "fresh"
        init() {}
        init(configuration: ReadConfiguration) throws { text = String(decoding: configuration.file.regularFileContents ?? Data(), as: UTF8.self) }
        func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: Data(text.utf8)) }
    }
    struct Editor: View { @Binding var note: Note; var body: some View { Text("says \(note.text)"); Button("Change") { note.text += "!" } } }
    /// Such a folder opens as one document, like those of types that an app declares itself.
    @Test func aPackageHasTheTypeOfItsEnding() {
        #expect(fileType("rtfd")?.conforms(to: .rtfd) == true && fileName("Notes", .rtfd) == "Notes.rtfd" && fileName("Notes.rtfd", .rtfd) == "Notes.rtfd")
    }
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

    // MARK: Documents that are observable objects

    final class Page: SwiftUI.Document, ObservableObject {
        static let readableContentTypes = [UTType.plainText]
        @Published var text: String
        init(_ text: String) { self.text = text }
        func reader(configuration: sending ReadConfiguration) -> sending FileWrapperDocumentReader<String> { FileWrapperDocumentReader(configuration) { String(decoding: $0.regularFileContents ?? Data(), as: UTF8.self) } }
        @MainActor func apply(snapshot: sending String, previous: sending String?) async throws { text = snapshot }
        func writer(configuration: sending WriteConfiguration) -> sending FileWrapperDocumentWriter<String> { FileWrapperDocumentWriter(configuration) { text, _ in FileWrapper(regularFileWithContents: Data(text.utf8)) } }
        @MainActor func snapshot(contentType: UTType) async throws -> sending String { text }
    }
    struct PageEditor: View {
        @ObservedObject var page: Page
        @Environment(\.undoManager) var undoManager
        var body: some View {
            Text("says \(page.text)")
            // In an app the group closes when the run loop goes round, which it doesn't do in tests.
            Button("Change") {
                let old = page.text
                page.text += "!"
                undoManager?.groupsByEvent = false
                undoManager?.beginUndoGrouping()
                undoManager?.registerUndo(withTarget: page) { $0.text = old }
                undoManager?.endUndoGrouping()
            }
        }
    }
    private func inFolder(_ work: (URL) async throws -> Void) async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("documents-\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        setenv("SIM_FILES", folder.path, 1)
        defer { unsetenv("SIM_FILES"); try? FileManager.default.removeItem(at: folder) }
        try await work(folder)
    }
    /// Waits for work in the background, for two seconds at most.
    private func wait(_ h: ViewHost, for label: String) async -> Bool {
        for _ in 0..<100 { h.render(); if h.labels.contains(where: { $0.contains(label) }) { return true }; try? await Task.sleep(for: .milliseconds(20)) }
        return false
    }
    @MainActor final class Log { var endings: [String] = [] }
    private func pages(_ checklist: DocumentCreationSource, _ log: Log) -> some Scene {
        DocumentGroup { page in PageEditor(page: page) } makeDocument: { configuration, context in
            log.endings.append(configuration.fileURL?.pathExtension ?? "none")
            return Page(context.creationSource == checklist ? "list" : "blank")
        }
    }
    @Test func observableDocumentsAreMadeReadAndSaved() async throws {
        try await inFolder { folder in
            try Data("old".utf8).write(to: folder.appendingPathComponent("Diary.txt"))
            let checklist = DocumentCreationSource(id: "checklist"), log = Log(), group = pages(checklist, log)
            let scene = _SceneList(first: group, next: DocumentGroupLaunchScene("Pages") { NewDocumentButton("New List", source: checklist) })
            let h = phone(windowView(of: scene.documentLaunchSubtitle(Text("Write it down"))))
            #expect(h.labels.contains("Pages") && h.labels.contains("Write it down"))
            h.tap(h.element(label: "New List"))
            #expect(await wait(h, for: "says list"))
            h.tap(h.element(label: "Change"))
            #expect(await wait(h, for: "says list!"))
            h.tap(h.element(label: "Back"))
            try await Task.sleep(for: .milliseconds(900))
            #expect(try String(contentsOf: folder.appendingPathComponent("Untitled.txt"), encoding: .utf8) == "list!")
            #expect(await wait(h, for: "Diary.txt"))
            let row = try #require(h.labels.first { $0.contains("Diary.txt") })
            h.tap(h.control(label: row) ?? h.element(label: row))
            #expect(await wait(h, for: "says old") && log.endings == ["txt", "txt"])
        }
    }
    @Test func aLaunchViewOpensFilesAndTemplates() async throws {
        try await inFolder { folder in
            let template = FileManager.default.temporaryDirectory.appendingPathComponent("template-\(UUID()).txt")
            try Data("Dear reader".utf8).write(to: template)
            defer { try? FileManager.default.removeItem(at: template) }
            let h = phone(DocumentLaunchView("Letters", for: [.plainText]) {
                NewDocumentButton("From Template", contentType: .plainText) { template }
                NewDocumentButton("Never", contentType: .plainText) { throw CancellationError() }
            } onDocumentOpen: { url in Text("letter: " + ((try? String(contentsOf: url, encoding: .utf8)) ?? "none")) })
            #expect(h.labels.contains("Letters"))
            h.tap(h.element(label: "Never"))
            try await Task.sleep(for: .milliseconds(50))
            #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)
            h.tap(h.element(label: "From Template"))
            #expect(await wait(h, for: "letter: Dear reader"))
        }
    }
    @Test func progressAddsUpItsParts() {
        let whole = ProgressManager(totalCount: 4)
        whole.complete(count: 1)
        let part = whole.subprogress(assigningCount: 2).start(totalCount: 10)
        part.complete(count: 5)
        #expect(whole.fractionCompleted == 0.5 && whole.completedCount == 1)
        part.complete(count: 5)
        #expect(whole.completedCount == 3 && part.isFinished && !whole.isFinished)
    }
}
}
#endif
