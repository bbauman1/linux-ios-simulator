import Foundation
#if canImport(CoreTransferable)
import FoundationAdditions
import UniformTypeIdentifiers

/// A group of documents, or how the start screen looks.
enum DocumentPart {
    case group(DocumentKind), launch(DocumentLaunchLook)
    func wrapped(_ wrap: @escaping (AnyView) -> AnyView) -> DocumentPart {
        guard case .group(let kind) = self else { return self }
        var new = kind
        new.open = { wrap(try kind.open($0, $1)) }
        if let prepare = kind.prepare { new.prepare = { wrap(try await prepare($0, $1, $2)) } }
        return .group(new)
    }
}
struct DocumentKind {
    let readable: [UTType], writable: [UTType]
    /// Writes a new document to a file. Nil for documents that can only be viewed.
    let create: (@MainActor (URL, UTType) throws -> Void)?
    var open: @MainActor (URL, UTType) throws -> AnyView
    /// Makes a new document that takes some time, writes it, and gives the view that shows it.
    var prepare: (@MainActor (URL, UTType, DocumentCreationSource?) async throws -> AnyView)?
    var canCreate: Bool { create != nil || prepare != nil }
}
/// What a button for a new document asks for.
struct DocumentWish { var type: UTType?, source: DocumentCreationSource?, template: (() async throws -> URL?)? }
struct DocumentLaunchLook { var texts = DocumentLaunchTexts(), title: Text?, actions: AnyView?, background: AnyView?, behind: AnyView?, over: AnyView? }
@MainActor func documentStart(_ parts: [DocumentPart]) -> AnyView { AnyView(DocumentStart(parts: parts)) }

public struct FileDocumentConfiguration<Document: FileDocument> {
    @Binding public var document: Document
    public var fileURL: URL?, isEditable: Bool
}
public struct ReferenceFileDocumentConfiguration<Document: ReferenceFileDocument> {
    @ObservedObject public var document: Document
    public var fileURL: URL?, isEditable: Bool
}
/// An app starts with its files, and opens them in the content. Changes are saved after half a second and when the document closes.
public struct DocumentGroup<Document, Content: View>: Scene, WindowScene, DocumentScene {
    let kind: DocumentKind
    public var body: Never { fatalError() }
    var parts: [DocumentPart] { [.group(kind)] }
    var rootView: AnyView { documentStart(parts) }
}
extension DocumentGroup {
    /// For other modules, which know their own files. A group without `create` only shows documents.
    public init(_types types: [UTType], create: (@MainActor (URL) throws -> Void)?, open: @escaping @MainActor (URL) throws -> Content) {
        kind = DocumentKind(readable: types, writable: create == nil ? [] : types, create: create.map { create in { url, _ in try create(url) } }, open: { url, _ in AnyView(try open(url)) })
    }
}
extension DocumentGroup where Document: FileDocument {
    private init(make: (@MainActor () -> Document)?, content: @escaping @MainActor (FileDocumentConfiguration<Document>) -> Content) {
        kind = DocumentKind(readable: Document.readableContentTypes, writable: make == nil ? [] : Document.writableContentTypes,
            create: make.map { make in { url, type in try make().fileWrapper(configuration: .init(contentType: type, existingFile: nil)).write(to: url, options: .atomic) } },
            open: { url, type in
                let document = try Document(configuration: .init(contentType: type, file: FileWrapper(url: url)))
                return AnyView(FileEditor(document: document, url: url, type: type, isEditable: make != nil && Document.writableContentTypes.contains { type.conforms(to: $0) }, content: content))
            })
    }
    public init(newDocument: @autoclosure @escaping @Sendable () -> Document, @ViewBuilder editor: @escaping (FileDocumentConfiguration<Document>) -> Content) { self.init(make: { newDocument() }, content: editor) }
    public init(viewing type: Document.Type, @ViewBuilder viewer: @escaping (FileDocumentConfiguration<Document>) -> Content) { self.init(make: nil, content: viewer) }
}
extension DocumentGroup where Document: ReferenceFileDocument {
    private init(make: (@MainActor () -> Document)?, content: @escaping @MainActor (ReferenceFileDocumentConfiguration<Document>) -> Content) {
        kind = DocumentKind(readable: Document.readableContentTypes, writable: make == nil ? [] : Document.writableContentTypes,
            create: make.map { make in { url, type in let document = make(); try document.fileWrapper(snapshot: document.snapshot(contentType: type), configuration: .init(contentType: type, existingFile: nil)).write(to: url, options: .atomic) } },
            open: { url, type in
                let document = try Document(configuration: .init(contentType: type, file: FileWrapper(url: url)))
                return AnyView(ObjectEditor(document: document, url: url, type: type, isEditable: make != nil && Document.writableContentTypes.contains { type.conforms(to: $0) }, content: content))
            })
    }
    @_disfavoredOverload public init(newDocument: @escaping @Sendable () -> Document, @ViewBuilder editor: @escaping (ReferenceFileDocumentConfiguration<Document>) -> Content) { self.init(make: { newDocument() }, content: editor) }
    public init(viewing type: Document.Type, @ViewBuilder viewer: @escaping (ReferenceFileDocumentConfiguration<Document>) -> Content) { self.init(make: nil, content: viewer) }
}

/// Saves the newest version once changes have paused for a while.
@MainActor final class Saver {
    private var work: (@MainActor () -> Void)?, waiting = 0
    nonisolated init() {}
    func later(_ work: @escaping @MainActor () -> Void) {
        self.work = work
        waiting += 1
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { MainActor.assumeIsolated { self.waiting -= 1; if self.waiting == 0 { self.now() } } }
    }
    func now() { let work = work; self.work = nil; work?() }
}
private struct FileEditor<Document: FileDocument, Content: View>: View {
    @State var document: Document
    let url: URL, type: UTType, isEditable: Bool, content: @MainActor (FileDocumentConfiguration<Document>) -> Content
    @State private var saver = Saver()
    init(document: Document, url: URL, type: UTType, isEditable: Bool, content: @escaping @MainActor (FileDocumentConfiguration<Document>) -> Content) {
        _document = State(initialValue: document)
        (self.url, self.type, self.isEditable, self.content) = (url, type, isEditable, content)
    }
    var body: some View {
        let url = url, type = type, saver = saver, isEditable = isEditable
        content(FileDocumentConfiguration(document: Binding(get: { document }, set: { new, transaction in
            withTransaction(transaction) { document = new }
            guard isEditable else { return }
            saver.later { try? new.fileWrapper(configuration: .init(contentType: type, existingFile: try? FileWrapper(url: url))).write(to: url, options: .atomic) }
        }), fileURL: url, isEditable: isEditable))
        .onDisappear { saver.now() }
    }
}
private struct ObjectEditor<Document: ReferenceFileDocument, Content: View>: View {
    @StateObject var document: Document
    let url: URL, type: UTType, isEditable: Bool, content: @MainActor (ReferenceFileDocumentConfiguration<Document>) -> Content
    @State private var saver = Saver()
    init(document: Document, url: URL, type: UTType, isEditable: Bool, content: @escaping @MainActor (ReferenceFileDocumentConfiguration<Document>) -> Content) {
        _document = StateObject(wrappedValue: document)
        (self.url, self.type, self.isEditable, self.content) = (url, type, isEditable, content)
    }
    var body: some View {
        let url = url, type = type, saver = saver, isEditable = isEditable, document = document
        content(ReferenceFileDocumentConfiguration(document: document, fileURL: url, isEditable: isEditable))
            .onReceive(document.objectWillChange) { _ in
                guard isEditable else { return }
                saver.later { try? document.fileWrapper(snapshot: document.snapshot(contentType: type), configuration: .init(contentType: type, existingFile: try? FileWrapper(url: url))).write(to: url, options: .atomic) }
            }
            .onDisappear { saver.now() }
    }
}

/// The start screen: a title with buttons, and the app's files. Its look is a guess after the description in Apple's documentation.
private struct DocumentStart: View {
    let parts: [DocumentPart]
    private struct Opened: Identifiable { let url: URL, view: AnyView; var id: String { url.path } }
    @State private var opened: Opened?
    /// Counts closed documents, so that the list of files is read again.
    @State private var closed = 0
    @State private var fault: String?
    @Environment(\.documentLaunchTexts) private var launchTexts
    private var kinds: [DocumentKind] { parts.compactMap { if case .group(let kind) = $0 { kind } else { nil } } }
    private var look: DocumentLaunchLook { parts.lazy.compactMap { if case .launch(let look) = $0, look.actions != nil || look.background != nil { look } else { nil } }.first ?? DocumentLaunchLook() }
    private static var appName: String {
        let info = Bundle.main.infoDictionary
        return info?["CFBundleDisplayName"] as? String ?? info?["CFBundleName"] as? String ?? ProcessInfo.processInfo.processName
    }
    private func open(_ url: URL) throws {
        let type = UTType(filenameExtension: url.pathExtension) ?? .data
        guard let kind = kinds.first(where: { $0.readable.contains { type.conforms(to: $0) } }) else { throw CocoaError(.fileReadUnknown) }
        opened = Opened(url: url, view: try kind.open(url, type))
    }
    private func create(_ wish: DocumentWish) throws {
        let wanted = wish.type
        guard let kind = kinds.first(where: { kind in kind.canCreate && (wanted == nil || kind.writable.contains { $0 == wanted }) }), let type = wanted ?? kind.writable.first else { throw CocoaError(.fileWriteUnknown) }
        let folder = FileEntry.root
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var url = folder.appendingPathComponent(fileName(nil, type)), number = 2
        while FileManager.default.fileExists(atPath: url.path) { url = folder.appendingPathComponent(fileName("Untitled \(number)", type)); number += 1 }
        guard wish.template != nil || kind.prepare != nil else { try kind.create?(url, type); return try open(url) }
        let made = url
        Task { @MainActor in
            do {
                if let prepared = try await wish.template?() {
                    try FileManager.default.copyItem(at: prepared, to: made)
                    try open(made)
                } else if let prepare = kind.prepare {
                    opened = Opened(url: made, view: try await prepare(made, type, wish.source))
                } else {
                    try kind.create?(made, type)
                    try open(made)
                }
            } catch is CancellationError {} catch { fault = error.localizedDescription }
        }
    }
    private func trying(_ work: () throws -> Void) { do { try work() } catch { fault = error.localizedDescription } }
    var body: some View {
        let look = look, all = parts.compactMap { if case .launch(let look) = $0 { look.texts } else { nil } } + [launchTexts]
        let title = all.lazy.compactMap(\.title).first ?? look.title, subtitle = all.lazy.compactMap(\.subtitle).first
        let canCreate = kinds.contains(where: \.canCreate)
        let actions = DocumentActions(create: { wish in try create(wish) }, open: { url in try open(url) })
        VStack(spacing: 0) {
            VStack(spacing: 24) {
                VStack(spacing: 6) {
                    (title ?? Text(verbatim: Self.appName)).font(.largeTitle.bold())
                    if let subtitle { subtitle.font(.subheadline).foregroundStyle(.secondary) }
                }
                .multilineTextAlignment(.center)
                if let own = look.actions { VStack(spacing: 12) { own } } else if canCreate { NewDocumentButton() }
            }
            .buttonStyle(DocumentButtonStyle())
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { look.behind }
            .overlay { look.over }
            FilePanel(purpose: .browse(types: kinds.flatMap(\.readable))) { urls in if let url = urls?.first { trying { try open(url) } } }
                .id(closed)
                .environment(\.documentLaunchTexts, DocumentLaunchTexts(menu: all.lazy.compactMap(\.menu).first))
                .frame(maxHeight: .infinity)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 10, topTrailingRadius: 10))
                .ignoresSafeArea(edges: .bottom)
        }
        .background { (look.background ?? AnyView(LinearGradient(colors: [Color.accentColor.opacity(0.35), Color.accentColor.opacity(0.1)], startPoint: .top, endPoint: .bottom))).ignoresSafeArea() }
        .environment(\.documentActions, actions)
        .alert("The document could not be opened.", isPresented: Binding(get: { fault != nil }, set: { if !$0 { fault = nil } })) { Button("OK") {} } message: { Text(verbatim: fault ?? "") }
        .fullScreenCover(item: $opened, onDismiss: { closed += 1 }) { file in
            NavigationStack {
                file.view
                    .navigationTitle(Text(verbatim: file.url.deletingPathExtension().lastPathComponent))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .topBarLeading) { Button { opened = nil } label: { Image(systemName: "chevron.backward").fontWeight(.semibold) }.accessibilityLabel("Back") } }
            }
            .environment(\.documentActions, actions)
        }
    }
}
private struct DocumentButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.tint).padding(.vertical, 14).frame(maxWidth: 260).background(Color.systemBackground, in: Capsule()).opacity(configuration.isPressed ? 0.6 : 1)
    }
}
struct DocumentActions { let create: @MainActor (DocumentWish) throws -> Void, open: @MainActor (URL) throws -> Void }
private struct DocumentActionsKey: EnvironmentKey { static var defaultValue: DocumentActions? { nil } }
extension EnvironmentValues {
    var documentActions: DocumentActions? { get { self[DocumentActionsKey.self] } set { self[DocumentActionsKey.self] = newValue } }
    /// Opens a file in the group for its type.
    @MainActor public var openDocument: OpenDocumentAction { OpenDocumentAction(actions: documentActions) }
}
@MainActor @preconcurrency public struct OpenDocumentAction {
    let actions: DocumentActions?
    public func callAsFunction(at url: URL) async throws {
        guard let actions else { throw CocoaError(.featureUnsupported) }
        try actions.open(url)
    }
}
/// Makes a new document of a type, or of the first one that the app can write.
public struct NewDocumentButton<Label: View>: View {
    let label: Label, wish: DocumentWish
    @Environment(\.documentActions) private var actions
    public var body: some View { Button { try? actions?.create(wish) } label: { label } }
}
extension NewDocumentButton where Label == Text {
    public init(_ label: Text? = nil, contentType: UTType? = nil) { (self.label, wish) = (label ?? Text("Create Document"), DocumentWish(type: contentType)) }
    public init(_ label: Text? = nil, contentType: UTType? = nil, source: DocumentCreationSource) { (self.label, wish) = (label ?? Text("Create Document"), DocumentWish(type: contentType, source: source)) }
    /// The closure can ask which template to use. The new document is a copy of the file that it returns, or empty without one.
    public init(_ label: Text? = nil, contentType: UTType, source: DocumentCreationSource, _ prepareDocumentURL: @escaping () async throws -> URL?) { (self.label, wish) = (label ?? Text("Create Document"), DocumentWish(type: contentType, source: source, template: prepareDocumentURL)) }
    public init(_ title: LocalizedStringKey, contentType: UTType? = nil, source: DocumentCreationSource) { self.init(Text(title), contentType: contentType, source: source) }
    public init(_ title: LocalizedStringKey, contentType: UTType, source: DocumentCreationSource, prepareDocumentURL: @escaping () async throws -> URL?) { self.init(Text(title), contentType: contentType, source: source, prepareDocumentURL) }
    public init(_ title: LocalizedStringKey, contentType: UTType, prepareDocumentURL: @escaping () async throws -> URL?) { (label, wish) = (Text(title), DocumentWish(type: contentType, template: prepareDocumentURL)) }
    @_disfavoredOverload public init(_ title: LocalizedStringResource, contentType: UTType? = nil) { self.init(Text(title), contentType: contentType) }
    @_disfavoredOverload public init(_ title: LocalizedStringResource, contentType: UTType, prepareDocumentURL: @escaping () async throws -> URL?) { (label, wish) = (Text(title), DocumentWish(type: contentType, template: prepareDocumentURL)) }
    public init(_ label: LocalizedStringKey, contentType: UTType? = nil) { self.init(Text(label), contentType: contentType) }
}
/// The title, buttons and background of the start screen.
public struct DocumentGroupLaunchScene<Actions: View>: Scene, WindowScene, DocumentScene {
    let look: DocumentLaunchLook
    public var body: Never { fatalError() }
    var parts: [DocumentPart] { [.launch(look)] }
    var rootView: AnyView { documentStart(parts) }
    public init(_ title: Text? = nil, @ViewBuilder _ actions: () -> Actions, @ViewBuilder background: () -> some View) {
        look = DocumentLaunchLook(title: title, actions: AnyView(actions()), background: AnyView(background()))
    }
    public init(_ title: LocalizedStringKey, @ViewBuilder _ actions: () -> Actions, @ViewBuilder background: () -> some View) { self.init(Text(title), actions, background: background) }
    public init(_ title: Text? = nil, @ViewBuilder _ actions: () -> Actions, @ViewBuilder background: () -> some View, @ViewBuilder overlayAccessoryView: @escaping (DocumentLaunchGeometryProxy) -> some View) {
        look = DocumentLaunchLook(title: title, actions: AnyView(actions()), background: AnyView(background()), over: AnyView(LaunchAccessory(content: overlayAccessoryView)))
    }
    public init(_ title: Text? = nil, @ViewBuilder _ actions: () -> Actions, @ViewBuilder background: () -> some View, @ViewBuilder backgroundAccessoryView: @escaping (DocumentLaunchGeometryProxy) -> some View) {
        look = DocumentLaunchLook(title: title, actions: AnyView(actions()), background: AnyView(background()), behind: AnyView(LaunchAccessory(content: backgroundAccessoryView)))
    }
    public init(_ title: Text? = nil, @ViewBuilder _ actions: () -> Actions, @ViewBuilder background: () -> some View, @ViewBuilder backgroundAccessoryView: @escaping (DocumentLaunchGeometryProxy) -> some View, @ViewBuilder overlayAccessoryView: @escaping (DocumentLaunchGeometryProxy) -> some View) {
        look = DocumentLaunchLook(title: title, actions: AnyView(actions()), background: AnyView(background()), behind: AnyView(LaunchAccessory(content: backgroundAccessoryView)), over: AnyView(LaunchAccessory(content: overlayAccessoryView)))
    }
}
/// Where the title is, for decorations around it.
public struct DocumentLaunchGeometryProxy { public let frame: CGRect, titleViewFrame: CGRect }
struct LaunchAccessory<Content: View>: View {
    let content: (DocumentLaunchGeometryProxy) -> Content
    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size, title = CGSize(width: min(size.width - 48, 260), height: 120)
            content(DocumentLaunchGeometryProxy(frame: CGRect(origin: .zero, size: size), titleViewFrame: CGRect(x: (size.width - title.width) / 2, y: (size.height - title.height) / 2, width: title.width, height: title.height)))
        }
    }
}
#else
enum DocumentPart { func wrapped(_ wrap: @escaping (AnyView) -> AnyView) -> DocumentPart { switch self {} } }
@MainActor func documentStart(_ parts: [DocumentPart]) -> AnyView { AnyView(EmptyView()) }
#endif
