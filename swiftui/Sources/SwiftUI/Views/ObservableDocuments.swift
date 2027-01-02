#if canImport(CoreTransferable)
import Foundation
import FoundationAdditions
import Observation
import UniformTypeIdentifiers

// Documents that are observable objects, with readers and writers that work in the background: new in iOS 27.

public struct DocumentReadConfiguration: Sendable { public let contentType: UTType }
public struct DocumentWriteConfiguration: Sendable { public let contentType: UTType }

/// Reads what is in a document from its file.
public protocol DocumentReader<Snapshot> {
    associatedtype Snapshot
    associatedtype Source = URL
    @concurrent func read(from source: sending Source, progress: consuming Subprogress) async throws -> sending Snapshot
}
/// Writes what is in a document to its file. Each time gets the whole document here: there is never a previous snapshot.
public protocol DocumentWriter<Snapshot> {
    associatedtype Snapshot
    associatedtype Destination = URL
    @concurrent func write(snapshot: sending Snapshot, to destination: sending Destination, previous: sending Snapshot?, progress: consuming Subprogress) async throws
}
public protocol ReadableDocument: AnyObject {
    associatedtype Reader: DocumentReader
    typealias ReadConfiguration = DocumentReadConfiguration
    static var readableContentTypes: [UTType] { get }
    func reader(configuration: sending ReadConfiguration) -> sending Reader
    @MainActor func apply(snapshot: sending Reader.Snapshot, previous: sending Reader.Snapshot?) async throws
}
public protocol WritableDocument: AnyObject {
    associatedtype Writer: DocumentWriter
    typealias WriteConfiguration = DocumentWriteConfiguration
    static var writableContentTypes: [UTType] { get }
    func writer(configuration: sending WriteConfiguration) -> sending Writer
    @MainActor func snapshot(contentType: UTType) async throws -> sending Writer.Snapshot
}
extension ReadableDocument where Self: WritableDocument { public static var writableContentTypes: [UTType] { readableContentTypes } }
public protocol Document: ReadableDocument, WritableDocument {}
private typealias FullDocument = Document

/// Reads through a file wrapper, for documents that need no more than that.
public struct FileWrapperDocumentReader<Snapshot>: DocumentReader {
    public typealias ReadConfiguration = DocumentReadConfiguration
    let make: (FileWrapper) async throws -> sending Snapshot
    public init(_ configuration: sending ReadConfiguration, makeSnapshot: @escaping (FileWrapper) async throws -> sending Snapshot) { make = makeSnapshot }
    @concurrent public func read(from source: sending URL, progress: consuming Subprogress) async throws -> sending Snapshot { try await make(FileWrapper(url: source)) }
}
public struct FileWrapperDocumentWriter<Snapshot>: DocumentWriter {
    public typealias WriteConfiguration = DocumentWriteConfiguration
    let make: (Snapshot, FileWrapper?) async throws -> FileWrapper
    /// The closure gets what the file holds now.
    public init(_ configuration: sending WriteConfiguration, makeFileWrapper: @escaping (Snapshot, FileWrapper?) async throws -> FileWrapper) { make = makeFileWrapper }
    @concurrent public func write(snapshot: sending Snapshot, to destination: sending URL, previous: sending Snapshot?, progress: consuming Subprogress) async throws {
        let old = FileManager.default.fileExists(atPath: destination.path) ? try? FileWrapper(url: destination) : nil
        try await make(snapshot, old).write(to: destination, options: .atomic)
    }
}

/// Which button made a document.
public struct DocumentCreationSource: Hashable, Sendable {
    let id: String
    public init(id: String) { self.id = id }
}
public struct DocumentCreationContext: Hashable, Sendable { public let creationSource: DocumentCreationSource? }
/// An open document's file.
@MainActor public final class URLDocumentConfiguration: Observable, Hashable, Sendable {
    private let registrar = ObservationRegistrar()
    private var url: URL?, date: Date?
    public let creationSource: DocumentCreationSource?
    init(url: URL?, source: DocumentCreationSource?) {
        (self.url, creationSource) = (url, source)
        date = url.flatMap { try? FileManager.default.attributesOfItem(atPath: $0.path)[.modificationDate] as? Date }
    }
    public var fileURL: URL? {
        get { registrar.access(self, keyPath: \.fileURL); return url }
        set { registrar.withMutation(of: self, keyPath: \.fileURL) { url = newValue } }
    }
    public var lastContentModificationDate: Date? {
        get { registrar.access(self, keyPath: \.lastContentModificationDate); return date }
        set { registrar.withMutation(of: self, keyPath: \.lastContentModificationDate) { date = newValue } }
    }
    public func makeFileCoordinator() -> sending NSFileCoordinator { NSFileCoordinator() }
    nonisolated public static func == (a: URLDocumentConfiguration, b: URLDocumentConfiguration) -> Bool { a === b }
    nonisolated public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}

@MainActor private func read<D: ReadableDocument>(_ document: D, _ url: URL, _ type: UTType) async throws where D.Reader.Source == URL {
    let snapshot = try await document.reader(configuration: .init(contentType: type)).read(from: url, progress: ProgressManager(totalCount: 1).subprogress(assigningCount: 1))
    try await document.apply(snapshot: snapshot, previous: nil)
}
@MainActor func write<D: WritableDocument>(_ document: D, _ url: URL, _ type: UTType) async throws where D.Writer.Destination == URL {
    let snapshot = try await document.snapshot(contentType: type)
    try await document.writer(configuration: .init(contentType: type)).write(snapshot: snapshot, to: url, previous: nil, progress: ProgressManager(totalCount: 1).subprogress(assigningCount: 1))
}
extension DocumentGroup where Document: ReadableDocument, Document.Reader.Source == URL {
    /// Shows documents without changing them.
    nonisolated public init(@ViewBuilder viewer: @escaping (Document) -> Content, makeReadableDocument: @escaping @MainActor (URLDocumentConfiguration, DocumentCreationContext) async throws -> Document) {
        kind = DocumentKind(readable: Document.readableContentTypes, writable: [], create: nil, open: { url, type in
            AnyView(ObservableEditor(content: { viewer($0) }, load: {
                let document = try await makeReadableDocument(URLDocumentConfiguration(url: url, source: nil), DocumentCreationContext(creationSource: nil))
                try await read(document, url, type)
                return document
            }, save: nil))
        })
    }
}
extension DocumentGroup where Document: ReadableDocument & WritableDocument, Document.Reader.Source == URL, Document.Writer.Destination == URL {
    /// Changes are saved when they come with an undo action, as on iOS.
    nonisolated public init(allowCreating: Bool = true, @ViewBuilder editor: @escaping (Document) -> Content, makeDocument: @escaping @MainActor (URLDocumentConfiguration, DocumentCreationContext) async throws -> Document) {
        let types = Document.writableContentTypes
        @MainActor func edit(_ url: URL, _ type: UTType, _ load: @escaping @MainActor () async throws -> Document) -> AnyView {
            var save: (@MainActor (Document) async throws -> Void)?
            if types.contains(where: { type.conforms(to: $0) }) { save = { (document: Document) in try await write(document, url, type) } }
            return AnyView(ObservableEditor<Document, Content>(content: { editor($0) }, load: load, save: save))
        }
        var kind = DocumentKind(readable: Document.readableContentTypes, writable: types, create: nil, open: { url, type in
            edit(url, type) {
                let document = try await makeDocument(URLDocumentConfiguration(url: url, source: nil), DocumentCreationContext(creationSource: nil))
                try await read(document, url, type)
                return document
            }
        })
        if allowCreating {
            kind.prepare = { url, type, source in
                let document = try await makeDocument(URLDocumentConfiguration(url: url, source: source), DocumentCreationContext(creationSource: source))
                try await write(document, url, type)
                return edit(url, type) { document }
            }
        }
        self.kind = kind
    }
}
/// Loads a document, shows it, and saves it after changes that can be undone.
private struct ObservableEditor<Document: AnyObject, Content: View>: View {
    let content: @MainActor (Document) -> Content, load: @MainActor () async throws -> Document, save: (@MainActor (Document) async throws -> Void)?
    @State private var document: Document?
    @State private var fault: String?
    @State private var saver = Saver()
    @Environment(\.undoManager) private var undoManager
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        ZStack {
            if let document { content(document) } else if let fault { ContentUnavailableView("The document could not be opened.", systemImage: "exclamationmark.triangle", description: Text(verbatim: fault)) } else { ProgressView() }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
            guard document == nil else { return }
            do { document = try await load() } catch is CancellationError { dismiss() } catch { fault = error.localizedDescription }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("NSUndoManagerDidCloseUndoGroupNotification"))) { changed($0) }
        .onReceive(NotificationCenter.default.publisher(for: .NSUndoManagerDidUndoChange)) { changed($0) }
        .onReceive(NotificationCenter.default.publisher(for: .NSUndoManagerDidRedoChange)) { changed($0) }
        .onDisappear { saver.now() }
    }
    private func changed(_ note: Notification) {
        guard let save, let document, let undoManager, note.object as? UndoManager === undoManager else { return }
        saver.later { Task { @MainActor in do { try await save(document) } catch { print("[SwiftUI] A document could not be saved: \(error.localizedDescription)") } } }
    }
}

// MARK: - Start screens

/// The buttons of a start screen that names none.
public struct DefaultDocumentGroupLaunchActions: View {
    nonisolated public init() {}
    public var body: some View { NewDocumentButton() }
}
public struct DefaultNewDocumentButtonLabel: View {
    nonisolated init() {}
    public var body: some View { Text("Create Document") }
}
/// A start screen inside an app's own views, with the files that the app can open.
public struct DocumentLaunchView<Actions: View, DocumentView: View>: View {
    let types: [UTType], look: DocumentLaunchLook, open: (URL) -> DocumentView
    private init(_ title: LocalizedStringResource?, _ types: [UTType], _ actions: Actions, _ open: @escaping (URL) -> DocumentView, background: AnyView?, behind: AnyView?, over: AnyView?) {
        self.types = types
        self.open = open
        look = DocumentLaunchLook(title: title.map { Text($0) }, actions: AnyView(actions), background: background, behind: behind, over: over)
    }
    public init<B: View, K: View, O: View>(_ title: LocalizedStringResource? = nil, for contentTypes: [UTType], @ViewBuilder _ actions: () -> Actions, @ViewBuilder onDocumentOpen: @escaping (URL) -> DocumentView, @ViewBuilder background: () -> B = { EmptyView() },
                                           @ViewBuilder backgroundAccessoryView: @escaping (DocumentLaunchGeometryProxy) -> K = { _ in EmptyView() }, @ViewBuilder overlayAccessoryView: @escaping (DocumentLaunchGeometryProxy) -> O = { _ in EmptyView() }) {
        self.init(title, contentTypes, actions(), onDocumentOpen, background: B.self == EmptyView.self ? nil : AnyView(background()), behind: launchAccessory(backgroundAccessoryView), over: launchAccessory(overlayAccessoryView))
    }
    public init<S: ShapeStyle, K: View, O: View>(_ title: LocalizedStringResource? = nil, for contentTypes: [UTType], backgroundStyle: S, @ViewBuilder _ actions: () -> Actions, @ViewBuilder onDocumentOpen: @escaping (URL) -> DocumentView,
                                                 @ViewBuilder backgroundAccessoryView: @escaping (DocumentLaunchGeometryProxy) -> K = { _ in EmptyView() }, @ViewBuilder overlayAccessoryView: @escaping (DocumentLaunchGeometryProxy) -> O = { _ in EmptyView() }) {
        self.init(title, contentTypes, actions(), onDocumentOpen, background: AnyView(Rectangle().fill(backgroundStyle)), behind: launchAccessory(backgroundAccessoryView), over: launchAccessory(overlayAccessoryView))
    }
    public var body: some View {
        let open = open
        // A new document is an empty file, unless its button prepares one.
        documentStart([.group(DocumentKind(readable: types, writable: types, create: { url, _ in try Data().write(to: url) }, open: { url, _ in AnyView(open(url)) })), .launch(look)])
    }
}
@MainActor func launchAccessory<V: View>(_ content: @escaping (DocumentLaunchGeometryProxy) -> V) -> AnyView? { V.self == EmptyView.self ? nil : AnyView(LaunchAccessory(content: content)) }
extension DocumentGroupLaunchScene {
    public init<S: ShapeStyle, K: View, O: View>(_ title: LocalizedStringResource? = nil, backgroundStyle: S = BackgroundStyle(), @ViewBuilder _ actions: () -> Actions = { DefaultDocumentGroupLaunchActions() },
                                                 @ViewBuilder backgroundAccessoryView: @escaping (DocumentLaunchGeometryProxy) -> K = { _ in EmptyView() }, @ViewBuilder overlayAccessoryView: @escaping (DocumentLaunchGeometryProxy) -> O = { _ in EmptyView() }) {
        look = DocumentLaunchLook(title: title.map { Text($0) }, actions: AnyView(actions()), background: AnyView(Rectangle().fill(backgroundStyle)), behind: launchAccessory(backgroundAccessoryView), over: launchAccessory(overlayAccessoryView))
    }
}
struct DocumentLaunchTexts { var title: Text?, subtitle: Text?, menu: (([URL]?) -> AnyView)? }
private struct DocumentLaunchTextsKey: EnvironmentKey { static var defaultValue: DocumentLaunchTexts { .init() } }
extension EnvironmentValues { var documentLaunchTexts: DocumentLaunchTexts { get { self[DocumentLaunchTextsKey.self] } set { self[DocumentLaunchTextsKey.self] = newValue } } }
extension View {
    nonisolated public func documentLaunchTitle(_ title: Text) -> some View { transformEnvironment(\.documentLaunchTexts) { $0.title = title } }
    nonisolated public func documentLaunchSubtitle(_ subtitle: Text) -> some View { transformEnvironment(\.documentLaunchTexts) { $0.subtitle = subtitle } }
    /// More choices in the menu of a file on the start screen, which opens when it is held.
    public func documentBrowserContextMenu<M: View>(@ViewBuilder _ menu: @escaping ([URL]?) -> M) -> some View { transformEnvironment(\.documentLaunchTexts) { $0.menu = { AnyView(menu($0)) } } }
}
/// The same for the start screen of an app's scenes.
struct LaunchTextScene<Base: Scene>: Scene, WindowScene, DocumentScene {
    let base: Base, texts: DocumentLaunchTexts
    var body: Never { fatalError() }
    var parts: [DocumentPart] { documentParts(of: base) + [.launch(DocumentLaunchLook(texts: texts))] }
    var rootView: AnyView { let parts = parts; return parts.count > 1 ? documentStart(parts) : windowView(of: base) }
}
extension Scene {
    nonisolated public func documentLaunchTitle(_ title: Text) -> some Scene { LaunchTextScene(base: self, texts: .init(title: title)) }
    nonisolated public func documentLaunchSubtitle(_ subtitle: Text) -> some Scene { LaunchTextScene(base: self, texts: .init(subtitle: subtitle)) }
    public func documentBrowserContextMenu<M: View>(@ViewBuilder _ menu: @escaping ([URL]?) -> M) -> some Scene { LaunchTextScene(base: self, texts: .init(menu: { AnyView(menu($0)) })) }
}
#endif
