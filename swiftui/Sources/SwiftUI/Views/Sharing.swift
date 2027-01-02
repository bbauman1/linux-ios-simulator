import Foundation
#if canImport(CoreTransferable)
import CoreTransferable
import UniformTypeIdentifiers
#endif

// The share sheet. There are no other apps to share with, so it shows what is shared, and can copy it or save it as a file.

/// What a share sheet says about one item.
struct SharedItem: Identifiable {
    let id: Int, title: String, detail: String, text: String?, image: Image?
    /// Writes the item into a folder, if it can be a file.
    var export: ((URL) async throws -> URL)?
    init(_ item: Any, id: Int, title: String?, image: Image?) {
        self.id = id
        self.image = image
        switch item {
        case let url as URL where url.isFileURL: (self.title, detail, text) = (title ?? url.lastPathComponent, "Document", url.path)
        case let url as URL: (self.title, detail, text) = (title ?? url.host ?? url.absoluteString, url.host ?? "Link", url.absoluteString)
        case let string as String: (self.title, detail, text) = (title ?? string, "Plain Text", string)
        case let string as AttributedString: (self.title, detail, text) = (title ?? String(string.characters), "Plain Text", String(string.characters))
        default: (self.title, detail, text) = (title ?? "\(type(of: item))", "\(type(of: item))", nil)
        }
        #if canImport(CoreTransferable)
        if let url = item as? URL, url.isFileURL { export = { try await url.export(to: $0) } }
        else if !(item is URL || item is String || item is AttributedString), let item = item as? any Transferable { export = { try await Self.export(item, to: $0) } }
        #endif
    }
}
#if canImport(CoreTransferable)
extension SharedItem {
    private static func export<T: Transferable>(_ item: T, to folder: URL) async throws -> URL { try await item.export(to: folder, contentType: item.exportedContentTypes().first) }
    /// Such as "PDF Document · 695 KB".
    static func describe(_ file: URL) -> String {
        let size = (try? FileManager.default.attributesOfItem(atPath: file.path)[.size] as? NSNumber)?.int64Value ?? 0
        let kind = UTType(filenameExtension: file.pathExtension)?.localizedDescription.map { $0.split(separator: " ").map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ") } ?? "Document"
        return kind + " · " + ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}
#endif
struct SharedItems: Identifiable {
    let id = UUID()
    let items: [SharedItem]
}
/// Opens the share sheet over everything in the window, without the styles of the app.
struct ShareHost: View {
    let shared: StateLocation<SharedItems?>
    var body: some View {
        // Read here, so that the view follows it.
        let current = shared.get()
        let close: @MainActor () -> Void = { [shared] in shared.set(nil, transaction: .current) }
        ZStack {
            if let current {
                PresentationView(opened: Presentation(id: 1, kind: .sheet, anchor: nil, content: AnyView(ShareSheet(items: current.items).transformEnvironment(\.self) { $0._useDismiss(isPresented: true, close); $0.isInSheet = true }), dismiss: close), setFull: { _ in })
            }
        }
        .animation(.present, value: current?.id)
    }
}
private struct ShareSheet: View {
    let items: [SharedItem]
    @Environment(\.dismiss) private var dismiss
    /// The items as files, once they are written.
    @State private var files: [URL] = []
    @State private var isSaving = false
    var body: some View {
        // This sheet is above all others, so the panel takes its place instead of opening one more.
        Group { if isSaving { savePanel } else { actions } }
            .presentationDetents([.medium, .large])
            .onAppear { FileHandle.standardError.write(Data("[SwiftUI] The app shares \(items.map { $0.text ?? $0.title }.joined(separator: ", "))\n".utf8)) }
            .task { await write() }
    }
    private var actions: some View {
        let texts = items.compactMap(\.text)
        return VStack(spacing: 20) {
            HStack(spacing: 12) {
                Group {
                    if let image = items.first?.image { image.resizable().scaledToFill() } else { Image(systemName: "square.and.arrow.up").foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(white: 0.5, opacity: 0.2)) }
                }
                .frame(width: 44, height: 44).clipShape(RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: items.count > 1 ? "\(items.count) Items" : items.first?.title ?? "").font(.subheadline).fontWeight(.semibold).lineLimit(1)
                    Text(verbatim: detail).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.system(size: 28)).foregroundStyle(.tertiary) }.buttonStyle(.plain).accessibilityLabel("Close")
            }
            Button {
                TextEditing.clipboard.write(texts.joined(separator: "\n"))
                dismiss()
            } label: {
                HStack { Text("Copy"); Spacer(); Image(systemName: "doc.on.doc").accessibilityHidden(true) }.padding(.horizontal, 16).frame(height: 50).contentShape(Rectangle())
            }
            .buttonStyle(.plain).disabled(texts.isEmpty)
            .background(Color(white: 0.5, opacity: 0.12), in: RoundedRectangle(cornerRadius: 12))
            saveButton
            Spacer()
        }
        .padding(16).padding(.top, 6)
    }
    #if canImport(CoreTransferable)
    private var detail: String { items.count == 1 ? files.first.map(SharedItem.describe) ?? items[0].detail : items.first?.detail ?? "" }
    /// They stay in the app's folder for temporary files, where a test can pick them up.
    private func write() async {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("Shared").appendingPathComponent(UUID().uuidString)
        var written: [URL] = []
        for export in items.compactMap(\.export) {
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                written.append(try await export(folder))
            } catch { FileHandle.standardError.write(Data("[SwiftUI] A shared item can't be written as a file: \(error)\n".utf8)) }
        }
        guard !written.isEmpty else { return }
        files = written
        FileHandle.standardError.write(Data("[SwiftUI] The shared files are at \(written.map(\.path).joined(separator: ", "))\n".utf8))
    }
    @ViewBuilder private var saveButton: some View {
        if !files.isEmpty {
            Button { isSaving = true } label: {
                HStack { Text("Save to Files"); Spacer(); Image(systemName: "folder").accessibilityHidden(true) }.padding(.horizontal, 16).frame(height: 50).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(Color(white: 0.5, opacity: 0.12), in: RoundedRectangle(cornerRadius: 12))
        }
    }
    private var savePanel: some View {
        FilePanel(purpose: .save(name: files.count == 1 ? files[0].lastPathComponent : "\(files.count) items")) { chosen in
            isSaving = false
            guard let folder = chosen?.first?.deletingLastPathComponent() else { return }
            for file in files { save(file, to: folder.appendingPathComponent(file.lastPathComponent)) }
            dismiss()
        }
    }
    private func save(_ file: URL, to place: URL) {
        do {
            try FileManager.default.createDirectory(at: place.deletingLastPathComponent(), withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: place.path) { try FileManager.default.removeItem(at: place) }
            try FileManager.default.copyItem(at: file, to: place)
        } catch { FileHandle.standardError.write(Data("[SwiftUI] \(file.lastPathComponent) can't be saved: \(error)\n".utf8)) }
    }
    #else
    private var detail: String { items.first?.detail ?? "" }
    private func write() async {}
    private var saveButton: EmptyView { EmptyView() }
    private var savePanel: EmptyView { EmptyView() }
    #endif
}
/// Pictures that a preview may hold.
private func picture(_ image: Any?) -> Image? { image as? Image }

public struct SharePreview<PreviewImage, Icon> { var title: String, image: PreviewImage? = nil, text: Text? = nil }
extension SharePreview {
    public init(_ title: Text, image: PreviewImage, icon: Icon) { self.init(title: "", image: image, text: title) }
    public init(_ title: LocalizedStringKey, image: PreviewImage, icon: Icon) { self.init(title: "", image: image, text: Text(title)) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, image: PreviewImage, icon: Icon) { self.init(title: String(title), image: image) }
}
extension SharePreview where Icon == Never {
    public init(_ title: Text, image: PreviewImage) { self.init(title: "", image: image, text: title) }
    public init(_ title: LocalizedStringKey, image: PreviewImage) { self.init(title: "", image: image, text: Text(title)) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, image: PreviewImage) { self.init(title: String(title), image: image) }
}
extension SharePreview where PreviewImage == Never {
    public init(_ title: Text, icon: Icon) { self.init(title: "", text: title) }
    public init(_ title: LocalizedStringKey, icon: Icon) { self.init(title: "", text: Text(title)) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, icon: Icon) { self.init(title: String(title)) }
}
extension SharePreview where PreviewImage == Never, Icon == Never {
    public init(_ title: Text) { self.init(title: "", text: title) }
    public init(_ title: LocalizedStringKey) { self.init(title: "", text: Text(title)) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S) { self.init(title: String(title)) }
}
public struct DefaultShareLinkLabel: View {
    var title: Text?
    public var body: some View { Label { title ?? Text(verbatim: "Share…") } icon: { Image(systemName: "square.and.arrow.up") } }
}
public struct ShareLink<Data, PreviewImage, PreviewIcon, Label: View>: View {
    let label: Label
    /// Each item with its title and picture.
    let items: () -> [(item: Any, title: String?, text: Text?, image: Any?)]
    @Environment(\.self) private var environment
    private init(_ label: Label, _ items: @escaping () -> [(item: Any, title: String?, text: Text?, image: Any?)]) { (self.label, self.items) = (label, items) }
    fileprivate init(_ label: Label, item: Any, _ preview: SharePreview<PreviewImage, PreviewIcon>? = nil) {
        self.init(label) { [(item, preview.flatMap { $0.title.isEmpty ? nil : $0.title }, preview?.text, preview?.image)] }
    }
    fileprivate init(_ label: Label, all items: Data, _ preview: ((Data.Element) -> SharePreview<PreviewImage, PreviewIcon>)? = nil) where Data: Sequence {
        self.init(label) { items.map { item in let preview = preview?(item); return (item, preview.flatMap { $0.title.isEmpty ? nil : $0.title }, preview?.text, preview?.image) } }
    }
    public var body: some View {
        Button {
            environment.editing?.shared.set(SharedItems(items: items().enumerated().map { index, entry in
                SharedItem(entry.item, id: index, title: entry.title ?? entry.text?.resolve(in: environment).string, image: picture(entry.image))
            }), transaction: .current)
        } label: { label }
    }
}
extension ShareLink where PreviewImage == Never, PreviewIcon == Never {
    public init<I>(item: I, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) where Data == CollectionOfOne<I> { self.init(label(), item: item) }
    public init(items: Data, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) where Data: RandomAccessCollection { self.init(label(), all: items) }
}
extension ShareLink {
    public init<I>(item: I, subject: Text? = nil, message: Text? = nil, preview: SharePreview<PreviewImage, PreviewIcon>, @ViewBuilder label: () -> Label) where Data == CollectionOfOne<I> { self.init(label(), item: item, preview) }
    public init(items: Data, subject: Text? = nil, message: Text? = nil, preview: @escaping (Data.Element) -> SharePreview<PreviewImage, PreviewIcon>, @ViewBuilder label: () -> Label) where Data: RandomAccessCollection { self.init(label(), all: items, preview) }
}
extension ShareLink where Label == DefaultShareLinkLabel {
    public init(items: Data, subject: Text? = nil, message: Text? = nil, preview: @escaping (Data.Element) -> SharePreview<PreviewImage, PreviewIcon>) where Data: RandomAccessCollection { self.init(DefaultShareLinkLabel(), all: items, preview) }
    public init(_ title: LocalizedStringKey, items: Data, subject: Text? = nil, message: Text? = nil, preview: @escaping (Data.Element) -> SharePreview<PreviewImage, PreviewIcon>) where Data: RandomAccessCollection { self.init(DefaultShareLinkLabel(title: Text(title)), all: items, preview) }
    public init(_ title: Text, items: Data, subject: Text? = nil, message: Text? = nil, preview: @escaping (Data.Element) -> SharePreview<PreviewImage, PreviewIcon>) where Data: RandomAccessCollection { self.init(DefaultShareLinkLabel(title: title), all: items, preview) }
    #if canImport(FoundationAdditions)
    @_disfavoredOverload public init(_ title: LocalizedStringResource, items: Data, subject: Text? = nil, message: Text? = nil, preview: @escaping (Data.Element) -> SharePreview<PreviewImage, PreviewIcon>) where Data: RandomAccessCollection { self.init(DefaultShareLinkLabel(title: Text(title)), all: items, preview) }
    #endif
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, items: Data, subject: Text? = nil, message: Text? = nil, preview: @escaping (Data.Element) -> SharePreview<PreviewImage, PreviewIcon>) where Data: RandomAccessCollection { self.init(DefaultShareLinkLabel(title: Text(title)), all: items, preview) }
    public init<I>(item: I, subject: Text? = nil, message: Text? = nil, preview: SharePreview<PreviewImage, PreviewIcon>) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(), item: item, preview) }
    public init<I>(_ title: LocalizedStringKey, item: I, subject: Text? = nil, message: Text? = nil, preview: SharePreview<PreviewImage, PreviewIcon>) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(title: Text(title)), item: item, preview) }
    public init<I>(_ title: Text, item: I, subject: Text? = nil, message: Text? = nil, preview: SharePreview<PreviewImage, PreviewIcon>) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(title: title), item: item, preview) }
    @_disfavoredOverload public init<S: StringProtocol, I>(_ title: S, item: I, subject: Text? = nil, message: Text? = nil, preview: SharePreview<PreviewImage, PreviewIcon>) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(title: Text(title)), item: item, preview) }
}
extension ShareLink where PreviewImage == Never, PreviewIcon == Never, Label == DefaultShareLinkLabel {
    public init(_ title: LocalizedStringKey, items: Data, subject: Text? = nil, message: Text? = nil) where Data: RandomAccessCollection { self.init(DefaultShareLinkLabel(title: Text(title)), all: items) }
    public init(_ title: Text, items: Data, subject: Text? = nil, message: Text? = nil) where Data: RandomAccessCollection { self.init(DefaultShareLinkLabel(title: title), all: items) }
    #if canImport(FoundationAdditions)
    @_disfavoredOverload public init(_ title: LocalizedStringResource, items: Data, subject: Text? = nil, message: Text? = nil) where Data: RandomAccessCollection { self.init(DefaultShareLinkLabel(title: Text(title)), all: items) }
    #endif
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, items: Data, subject: Text? = nil, message: Text? = nil) where Data: RandomAccessCollection { self.init(DefaultShareLinkLabel(title: Text(title)), all: items) }
    public init<I>(item: I, subject: Text? = nil, message: Text? = nil) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(), item: item) }
    public init(items: Data, subject: Text? = nil, message: Text? = nil) where Data: RandomAccessCollection { self.init(DefaultShareLinkLabel(), all: items) }
    public init<I>(_ title: LocalizedStringKey, item: I, subject: Text? = nil, message: Text? = nil) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(title: Text(title)), item: item) }
    public init<I>(_ title: Text, item: I, subject: Text? = nil, message: Text? = nil) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(title: title), item: item) }
    @_disfavoredOverload public init<S: StringProtocol, I>(_ title: S, item: I, subject: Text? = nil, message: Text? = nil) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(title: Text(title)), item: item) }
}
