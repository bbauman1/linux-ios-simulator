#if canImport(CoreTransferable)
import CoreTransferable
import Foundation
import FoundationAdditions
import UniformTypeIdentifiers

// The app's stand-in for the Files app shows one folder: what `SIM_FILES` names, or the app's own Documents folder.

/// A document that is a plain value.
public protocol FileDocument: Sendable {
    typealias ReadConfiguration = FileDocumentReadConfiguration
    typealias WriteConfiguration = FileDocumentWriteConfiguration
    static var readableContentTypes: [UTType] { get }
    static var writableContentTypes: [UTType] { get }
    init(configuration: ReadConfiguration) throws
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper
}
extension FileDocument { public static var writableContentTypes: [UTType] { readableContentTypes } }
/// A document that is an object. A snapshot of it is written.
public protocol ReferenceFileDocument: ObservableObject, Sendable {
    associatedtype Snapshot
    typealias ReadConfiguration = FileDocumentReadConfiguration
    typealias WriteConfiguration = FileDocumentWriteConfiguration
    static var readableContentTypes: [UTType] { get }
    static var writableContentTypes: [UTType] { get }
    init(configuration: ReadConfiguration) throws
    func snapshot(contentType: UTType) throws -> Snapshot
    func fileWrapper(snapshot: Snapshot, configuration: WriteConfiguration) throws -> FileWrapper
}
extension ReferenceFileDocument { public static var writableContentTypes: [UTType] { readableContentTypes } }
public struct FileDocumentReadConfiguration { public let contentType: UTType, file: FileWrapper }
public struct FileDocumentWriteConfiguration { public let contentType: UTType, existingFile: FileWrapper? }

/// The type of a file, or of a folder that is one document. `UTType(filenameExtension:)` only looks for files.
func fileType(_ ending: String) -> UTType? { UTType(tag: ending, tagClass: .filenameExtension, conformingTo: nil) }
/// The name for a new file, with the ending of its type.
func fileName(_ name: String?, _ type: UTType) -> String {
    let name = name.flatMap { $0.isEmpty ? nil : $0 } ?? "Untitled"
    guard let ending = type.preferredFilenameExtension, fileType((name as NSString).pathExtension)?.conforms(to: type) != true else { return name }
    return name + "." + ending
}
struct FileEntry: Identifiable {
    let url: URL, isFolder: Bool, size: Int, date: Date?
    var id: String { url.path }
    /// A folder that the app reads as one document.
    func isPackage(for types: [UTType]) -> Bool {
        guard isFolder, let type = fileType(url.pathExtension) else { return false }
        return types.contains { type.conforms(to: $0) }
    }
    var type: UTType? { isFolder ? .folder : UTType(filenameExtension: url.pathExtension) }
    var icon: String {
        guard let type, !isFolder else { return isFolder ? "folder.fill" : "doc" }
        if type.conforms(to: .image) { return "photo" }
        if type.conforms(to: .movie) { return "film" }
        if type.conforms(to: .audio) { return "music.note" }
        return type.conforms(to: .text) ? "doc.text" : "doc"
    }
    static var root: URL {
        ProcessInfo.processInfo.environment["SIM_FILES"].map { URL(fileURLWithPath: $0) } ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    static func isFolder(_ url: URL) -> Bool { var isFolder: ObjCBool = false; return FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder) && isFolder.boolValue }
    static func all(in folder: URL) -> [FileEntry] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return names.filter { !$0.hasPrefix(".") }.map { name in
            let url = folder.appendingPathComponent(name), values = try? FileManager.default.attributesOfItem(atPath: url.resolvingSymlinksInPath().path)
            return FileEntry(url: url, isFolder: values?[.type] as? FileAttributeType == .typeDirectory, size: (values?[.size] as? NSNumber)?.intValue ?? 0, date: values?[.modificationDate] as? Date)
        }.sorted { $0.url.lastPathComponent.localizedStandardCompare($1.url.lastPathComponent) == .orderedAscending }
    }
}
/// What the panel is for. `finish` gets nothing when it is cancelled.
struct FilePanel: View {
    enum Purpose { case open(types: [UTType], isMultiple: Bool), save(name: String), move, /** In an app for documents, which starts with its files. */ browse(types: [UTType]) }
    let purpose: Purpose, finish: ([URL]?) -> Void
    @Environment(\.isWideWindow) private var isWide
    @Environment(\.fileDialogDirectory) private var directory
    /// The folders that are open, once someone has moved. Before that it is the way to the one that the app asks for.
    @State private var path: [URL]?
    private var start: [URL] {
        guard let directory, FileEntry.isFolder(directory) else { return [] }
        let root = FileEntry.root.standardizedFileURL.pathComponents, wanted = directory.standardizedFileURL.pathComponents
        guard wanted.starts(with: root) else { return [directory] }
        return wanted.indices.dropFirst(root.count).map { URL(fileURLWithPath: NSString.path(withComponents: Array(wanted[...$0]))) }
    }
    var body: some View {
        NavigationStack(path: Binding(get: { path ?? start }, set: { path = $0 })) {
            FileFolder(folder: FileEntry.root, title: isWide ? "On My iPad" : "On My iPhone", purpose: purpose, finish: finish)
                .navigationDestination(for: URL.self) { FileFolder(folder: $0, title: $0.lastPathComponent, purpose: purpose, finish: finish) }
        }
    }
}
private struct FileDialogDirectoryKey: EnvironmentKey { static var defaultValue: URL? { nil } }
extension EnvironmentValues { fileprivate var fileDialogDirectory: URL? { get { self[FileDialogDirectoryKey.self] } set { self[FileDialogDirectoryKey.self] = newValue } } }
struct FileFolder: View {
    let folder: URL, title: String, purpose: FilePanel.Purpose, finish: ([URL]?) -> Void
    @State private var chosen: Set<String> = []
    @Environment(\.documentLaunchTexts) private var launchTexts
    private var types: [UTType] { switch purpose { case .open(let all, _), .browse(let all): all; default: [] } }
    private func isChoice(_ entry: FileEntry) -> Bool {
        if entry.isPackage(for: types) { return true }
        guard let type = entry.type else { return false }
        return types.contains { type.conforms(to: $0) }
    }
    private var isBrowsing: Bool { if case .browse = purpose { return true }; return false }
    private var isMultiple: Bool { if case .open(_, let many) = purpose { return many }; return false }
    /// Folders that can themselves be picked have a button for it once they are open.
    private var picksFolders: Bool { if case .open(let types, _) = purpose { return types.contains { UTType.folder.conforms(to: $0) } }; return false }
    @ViewBuilder private func label(_ entry: FileEntry) -> some View {
        HStack(spacing: 12) {
            Image(systemName: entry.icon).font(.title2).foregroundStyle(entry.isFolder ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary)).frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: entry.url.lastPathComponent).lineLimit(1).truncationMode(.middle)
                if !entry.isFolder {
                    Text(verbatim: [entry.date.map { DateFormatter.localizedString(from: $0, dateStyle: .short, timeStyle: .none) }, ByteCountFormatter.string(fromByteCount: Int64(entry.size), countStyle: .file)].compactMap { $0 }.joined(separator: " - "))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            if chosen.contains(entry.id) { Spacer(); Image(systemName: "checkmark").foregroundStyle(.tint) }
        }
    }
    var body: some View {
        let entries = FileEntry.all(in: folder)
        List {
            if case .save(let name) = purpose { Section { LabeledContent("Name") { Text(verbatim: name) } } }
            ForEach(entries) { entry in
                if entry.isFolder, !entry.isPackage(for: types) {
                    NavigationLink(value: entry.url) { label(entry) }
                } else {
                    Button {
                        if !isMultiple { finish([entry.url]) } else if chosen.remove(entry.id) == nil { chosen.insert(entry.id) }
                    } label: { label(entry) }.buttonStyle(.plainRow).disabled(!isChoice(entry)).opacity(isChoice(entry) ? 1 : 0.4)
                        .contextMenu { if let menu = launchTexts.menu { menu([entry.url]) } }
                }
            }
        }
        .listStyle(.plain)
        .overlay { if entries.isEmpty { ContentUnavailableView("Folder is Empty", systemImage: "folder") } }
        .navigationTitle(Text(verbatim: title))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !isBrowsing { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { finish(nil) } } }
            ToolbarItem(placement: .confirmationAction) {
                switch purpose {
                case .save(let name): Button("Save") { finish([folder.appendingPathComponent(name)]) }
                case .move: Button("Move") { finish([folder]) }
                case .open where isMultiple || picksFolders:
                    Button("Open") { finish(chosen.isEmpty ? [folder] : chosen.sorted().map { URL(fileURLWithPath: $0) }) }.disabled(chosen.isEmpty && !picksFolders)
                case .open, .browse: EmptyView()
                }
            }
        }
    }
}
extension View {
    private func filePanel(_ isPresented: Binding<Bool>, _ purpose: FilePanel.Purpose, _ finish: @escaping ([URL]?) -> Void) -> some View {
        sheet(isPresented: isPresented) { FilePanel(purpose: purpose) { urls in isPresented.wrappedValue = false; finish(urls) } }
    }
    nonisolated public func fileImporter(isPresented: Binding<Bool>, allowedContentTypes: [UTType], allowsMultipleSelection: Bool, onCompletion: @escaping (Result<[URL], any Error>) -> Void, onCancellation: @escaping () -> Void) -> some View {
        filePanel(isPresented, .open(types: allowedContentTypes, isMultiple: allowsMultipleSelection)) { if let urls = $0 { onCompletion(.success(urls)) } else { onCancellation() } }
    }
    nonisolated public func fileImporter(isPresented: Binding<Bool>, allowedContentTypes: [UTType], allowsMultipleSelection: Bool, onCompletion: @escaping (Result<[URL], any Error>) -> Void) -> some View {
        fileImporter(isPresented: isPresented, allowedContentTypes: allowedContentTypes, allowsMultipleSelection: allowsMultipleSelection, onCompletion: onCompletion, onCancellation: {})
    }
    nonisolated public func fileImporter(isPresented: Binding<Bool>, allowedContentTypes: [UTType], onCompletion: @escaping (Result<URL, any Error>) -> Void) -> some View {
        fileImporter(isPresented: isPresented, allowedContentTypes: allowedContentTypes, allowsMultipleSelection: false, onCompletion: { onCompletion($0.map { $0[0] }) }, onCancellation: {})
    }
    private func exporter(_ isPresented: Binding<Bool>, _ name: String, _ write: @escaping (URL) async throws -> Void, _ done: @escaping (Result<URL, any Error>) -> Void, _ cancelled: @escaping () -> Void) -> some View {
        filePanel(isPresented, .save(name: name)) { urls in
            guard let url = urls?.first else { return cancelled() }
            Task { @MainActor in
                do { try await write(url); done(.success(url)) } catch { done(.failure(error)) }
            }
        }
    }
    nonisolated public func fileExporter<D: FileDocument>(isPresented: Binding<Bool>, document: D?, contentType: UTType, defaultFilename: String? = nil, onCompletion: @escaping (Result<URL, any Error>) -> Void) -> some View {
        fileExporter(isPresented: isPresented, document: document, contentTypes: [contentType], defaultFilename: defaultFilename, onCompletion: onCompletion, onCancellation: {})
    }
    nonisolated public func fileExporter<D: FileDocument>(isPresented: Binding<Bool>, document: D?, contentTypes: [UTType] = [], defaultFilename: String? = nil, onCompletion: @escaping (Result<URL, any Error>) -> Void, onCancellation: @escaping () -> Void) -> some View {
        let type = contentTypes.first ?? D.writableContentTypes.first ?? .data
        let shows = Binding(get: { isPresented.wrappedValue && document != nil }, set: { isPresented.wrappedValue = $0 })
        return exporter(shows, fileName(defaultFilename, type), { url in
            guard let document else { return }
            try document.fileWrapper(configuration: .init(contentType: type, existingFile: try? FileWrapper(url: url))).write(to: url, options: .atomic)
        }, onCompletion, onCancellation)
    }
    nonisolated public func fileExporter<D: WritableDocument>(isPresented: Binding<Bool>, document: D?, contentType: UTType? = nil, defaultFilename: String? = nil, onCompletion: @escaping (Result<URL, any Error>) -> Void, onCancellation: (() -> Void)? = nil) -> some View where D.Writer.Destination == URL {
        let type = contentType ?? D.writableContentTypes.first ?? .data
        let shows = Binding(get: { isPresented.wrappedValue && document != nil }, set: { isPresented.wrappedValue = $0 })
        return exporter(shows, fileName(defaultFilename, type), { url in if let document { try await write(document, url, type) } }, onCompletion, onCancellation ?? {})
    }
    /// Several documents go into one folder.
    nonisolated public func fileExporter<C: Collection>(isPresented: Binding<Bool>, documents: C, contentTypes: [UTType] = [], onCompletion: @escaping (Result<[URL], any Error>) -> Void, onCancellation: (() -> Void)? = nil) -> some View where C.Element: WritableDocument, C.Element.Writer.Destination == URL {
        let type = contentTypes.first ?? C.Element.writableContentTypes.first ?? .data
        return filePanel(Binding(get: { isPresented.wrappedValue && !documents.isEmpty }, set: { isPresented.wrappedValue = $0 }), .save(name: documents.count == 1 ? "1 item" : "\(documents.count) items")) { urls in
            guard let folder = urls?.first?.deletingLastPathComponent() else { onCancellation?(); return }
            Task { @MainActor in
                do {
                    var written: [URL] = []
                    for (index, document) in documents.enumerated() {
                        let url = folder.appendingPathComponent(fileName(index == 0 ? nil : "Untitled \(index + 1)", type))
                        try await write(document, url, type)
                        written.append(url)
                    }
                    onCompletion(.success(written))
                } catch { onCompletion(.failure(error)) }
            }
        }
    }
    nonisolated public func fileExporter<D: ReferenceFileDocument>(isPresented: Binding<Bool>, document: D?, contentType: UTType, defaultFilename: String? = nil, onCompletion: @escaping (Result<URL, any Error>) -> Void) -> some View {
        let shows = Binding(get: { isPresented.wrappedValue && document != nil }, set: { isPresented.wrappedValue = $0 })
        return exporter(shows, fileName(defaultFilename, contentType), { url in
            guard let document else { return }
            try document.fileWrapper(snapshot: try document.snapshot(contentType: contentType), configuration: .init(contentType: contentType, existingFile: try? FileWrapper(url: url))).write(to: url, options: .atomic)
        }, onCompletion, {})
    }
    /// Several documents go into one folder, under the names that they give themselves.
    nonisolated public func fileExporter<C: Collection>(isPresented: Binding<Bool>, documents: C, contentType: UTType, onCompletion: @escaping (Result<[URL], any Error>) -> Void) -> some View where C.Element: FileDocument {
        fileExporter(isPresented: isPresented, documents: documents, contentTypes: [contentType], onCompletion: onCompletion, onCancellation: {})
    }
    nonisolated public func fileExporter<C: Collection>(isPresented: Binding<Bool>, documents: C, contentTypes: [UTType] = [], onCompletion: @escaping (Result<[URL], any Error>) -> Void,
                                                        onCancellation: @escaping () -> Void) -> some View where C.Element: FileDocument {
        let type = contentTypes.first ?? C.Element.writableContentTypes.first ?? .data
        return filePanel(Binding(get: { isPresented.wrappedValue && !documents.isEmpty }, set: { isPresented.wrappedValue = $0 }), .save(name: documents.count == 1 ? "1 item" : "\(documents.count) items")) { urls in
            guard let folder = urls?.first?.deletingLastPathComponent() else { return onCancellation() }
            onCompletion(Result {
                var written: [URL] = []
                for (index, document) in documents.enumerated() {
                    let wrapper = try document.fileWrapper(configuration: .init(contentType: type, existingFile: nil))
                    let url = folder.appendingPathComponent(fileName(wrapper.preferredFilename ?? wrapper.filename ?? (index == 0 ? nil : "Untitled \(index + 1)"), type))
                    try wrapper.write(to: url, options: .atomic)
                    written.append(url)
                }
                return written
            })
        }
    }
    /// Writes a value as the first of the types that it can be written as.
    nonisolated public func fileExporter<T: Transferable>(isPresented: Binding<Bool>, item: T?, contentTypes: [UTType] = [], defaultFilename: String? = nil, onCompletion: @escaping (Result<URL, any Error>) -> Void,
                                                          onCancellation: @escaping () -> Void = {}) -> some View {
        let known = item?.exportedContentTypes() ?? T.exportedContentTypes(), type = contentTypes.first(where: known.contains) ?? contentTypes.first ?? known.first ?? .data
        let shows = Binding(get: { isPresented.wrappedValue && item != nil }, set: { isPresented.wrappedValue = $0 })
        return exporter(shows, fileName(defaultFilename, type), { url in
            guard let item else { return }
            // As a file, since it may be a folder that counts as one.
            try await item.withExportedFile(contentType: type) { file in
                if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
                try FileManager.default.moveItem(at: file, to: url)
            }
        }, onCompletion, onCancellation)
    }
    nonisolated public func fileExporter<C: Collection, T: Transferable>(isPresented: Binding<Bool>, items: C, contentTypes: [UTType] = [], onCompletion: @escaping (Result<[URL], any Error>) -> Void,
                                                                         onCancellation: @escaping () -> Void = {}) -> some View where C.Element == T {
        filePanel(Binding(get: { isPresented.wrappedValue && !items.isEmpty }, set: { isPresented.wrappedValue = $0 }), .save(name: items.count == 1 ? "1 item" : "\(items.count) items")) { urls in
            guard let folder = urls?.first?.deletingLastPathComponent() else { return onCancellation() }
            Task { @MainActor in
                do {
                    var written: [URL] = []
                    for item in items {
                        let known = item.exportedContentTypes()
                        written.append(try await item.export(to: folder, contentType: contentTypes.first(where: known.contains) ?? known.first))
                    }
                    onCompletion(.success(written))
                } catch { onCompletion(.failure(error)) }
            }
        }
    }
    nonisolated public func fileMover(isPresented: Binding<Bool>, file: URL?, onCompletion: @escaping (Result<URL, any Error>) -> Void, onCancellation: @escaping () -> Void = {}) -> some View {
        filePanel(Binding(get: { isPresented.wrappedValue && file != nil }, set: { isPresented.wrappedValue = $0 }), .move) { urls in
            guard let file, let folder = urls?.first else { return onCancellation() }
            let target = folder.appendingPathComponent(file.lastPathComponent)
            onCompletion(Result { try FileManager.default.moveItem(at: file, to: target); return target })
        }
    }
    nonisolated public func fileMover<C: Collection>(isPresented: Binding<Bool>, files: C, onCompletion: @escaping (Result<[URL], any Error>) -> Void, onCancellation: @escaping () -> Void = {}) -> some View where C.Element == URL {
        filePanel(Binding(get: { isPresented.wrappedValue && !files.isEmpty }, set: { isPresented.wrappedValue = $0 }), .move) { urls in
            guard let folder = urls?.first else { return onCancellation() }
            onCompletion(Result { try files.map { let target = folder.appendingPathComponent($0.lastPathComponent); try FileManager.default.moveItem(at: $0, to: target); return target } })
        }
    }
    /// Only a Mac shows these two.
    nonisolated public func fileDialogMessage(_ message: Text?) -> some View { self }
    nonisolated public func fileDialogConfirmationLabel(_ label: Text?) -> some View { self }
    nonisolated public func fileDialogConfirmationLabel(_ label: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload nonisolated public func fileDialogConfirmationLabel<S: StringProtocol>(_ label: S) -> some View { self }
    /// The folder that the panels of the view open with.
    nonisolated public func fileDialogDefaultDirectory(_ directory: URL?) -> some View { environment(\.fileDialogDirectory, directory) }
}
#endif
