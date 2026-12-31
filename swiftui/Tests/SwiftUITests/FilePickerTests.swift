#if canImport(CoreTransferable)
@testable @_spi(Host) import SwiftUI
import Foundation
import FoundationAdditions
import Testing
import UniformTypeIdentifiers

/// Tests that say with `SIM_FILES` which folder the app sees. That holds for the whole process, so they run one after another.
@Suite(.serialized) enum FolderTests {}

extension FolderTests {
@MainActor @Suite(.serialized) struct FilePickerTests {
    private struct Note: FileDocument {
        static var readableContentTypes: [UTType] { [.plainText] }
        var text: String
        init(text: String) { self.text = text }
        init(configuration: ReadConfiguration) throws { text = String(decoding: configuration.file.regularFileContents ?? Data(), as: UTF8.self) }
        func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: Data(text.utf8)) }
    }
    private struct Greeting: Transferable {
        let text: String
        static var transferRepresentation: some TransferRepresentation {
            DataRepresentation(exportedContentType: .plainText) { Data($0.text.utf8) }.suggestedFileName { $0.text + ".txt" }
        }
    }
    private final class Log { var urls: [URL] = [], cancelled = 0 }
    private struct Picker: View {
        let log: Log, many: Bool
        @State var opens = false
        @State var saves = false
        @State var exports = false
        @State var exportsAll = false
        var body: some View {
            VStack { Button("Open it") { opens = true }; Button("Save it") { saves = true }; Button("Export it") { exports = true }; Button("Write all") { exportsAll = true } }
                .fileExporter(isPresented: $exports, item: Greeting(text: "Hi"), contentTypes: [.plainText], defaultFilename: "greeting") { log.urls = (try? $0.get()).map { [$0] } ?? [] }
                .fileExporter(isPresented: $exportsAll, items: [Greeting(text: "One"), Greeting(text: "Two")]) { log.urls = (try? $0.get()) ?? [] }
                .fileImporter(isPresented: $opens, allowedContentTypes: [.text], allowsMultipleSelection: many) { log.urls = (try? $0.get()) ?? [] } onCancellation: { log.cancelled += 1 }
                .fileExporter(isPresented: $saves, document: Note(text: "Hello"), contentType: .plainText, defaultFilename: "note") { log.urls = (try? $0.get()).map { [$0] } ?? [] }
        }
    }
    private struct Starting: View {
        let folder: URL, log: Log
        @State var opens = false
        var body: some View { Button("Open it") { opens = true }.fileImporter(isPresented: $opens, allowedContentTypes: [.text]) { log.urls = (try? $0.get()).map { [$0] } ?? [] }.fileDialogDefaultDirectory(folder) }
    }
    @Test func aPanelStartsInTheFolderOfTheApp() throws {
        let (folder, log, _) = try setUp(false)
        defer { unsetenv("SIM_FILES"); try? FileManager.default.removeItem(at: folder) }
        let host = ViewHost(size: CGSize(width: 390, height: 844), rootView: Starting(folder: folder.appendingPathComponent("Letters"), log: log))
        host.update()
        tap(host, "Open it")
        #expect(host.element(label: "Letters") != nil)
        tap(host, "c.txt")
        #expect(log.urls.map(\.lastPathComponent) == ["c.txt"])
    }
    private func setUp(_ many: Bool) throws -> (URL, Log, ViewHost) {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("files-\(UUID())")
        try FileManager.default.createDirectory(at: folder.appendingPathComponent("Letters"), withIntermediateDirectories: true)
        for name in ["a.txt", "b.png", "Letters/c.txt", "d.txt"] { try Data("x".utf8).write(to: folder.appendingPathComponent(name)) }
        setenv("SIM_FILES", folder.path, 1)
        let log = Log(), host = ViewHost(size: CGSize(width: 390, height: 844), rootView: Picker(log: log, many: many))
        host.update()
        return (folder, log, host)
    }
    private func tap(_ host: ViewHost, _ text: String) {
        func find(_ e: AccessibilityElement, _ fits: (String) -> Bool) -> AccessibilityElement? {
            for child in e.children { if let found = find(child, fits) { return found } }
            return e.label.map(fits) == true ? e : nil
        }
        let tree = host.accessibilityTree()
        #expect(host.tap(find(tree) { $0 == text } ?? find(tree) { $0.contains(text) }), "\(text)")
        host.update()
    }
    @Test func opensAFileInAFolder() throws {
        let (folder, log, host) = try setUp(false)
        tap(host, "Open it"); tap(host, "b.png")
        #expect(log.urls.isEmpty)
        tap(host, "Letters"); tap(host, "c.txt")
        #expect(log.urls.map(\.path) == [folder.path + "/Letters/c.txt"] && host.element(label: "Cancel") == nil)
        tap(host, "Open it"); tap(host, "Cancel")
        #expect(log.cancelled == 1)
    }
    @Test func opensSeveralFiles() throws {
        let (_, log, host) = try setUp(true)
        tap(host, "Open it"); tap(host, "a.txt"); tap(host, "d.txt"); tap(host, "Open")
        #expect(log.urls.map(\.lastPathComponent) == ["a.txt", "d.txt"])
    }
    @Test func savesADocument() async throws {
        let (folder, log, host) = try setUp(false)
        tap(host, "Save it"); tap(host, "Save")
        for _ in 0..<100 where log.urls.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
        #expect(try String(contentsOf: folder.appendingPathComponent("note.txt"), encoding: .utf8) == "Hello")
    }
    @Test func exportsValues() async throws {
        let (folder, log, host) = try setUp(false)
        tap(host, "Export it"); tap(host, "Save")
        for _ in 0..<100 where log.urls.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
        #expect(try String(contentsOf: folder.appendingPathComponent("greeting.txt"), encoding: .utf8) == "Hi")
        log.urls = []
        tap(host, "Write all"); tap(host, "Save")
        for _ in 0..<100 where log.urls.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
        #expect(log.urls.map(\.lastPathComponent) == ["One.txt", "Two.txt"])
    }
}
}
#endif
