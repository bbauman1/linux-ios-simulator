import Foundation
#if canImport(CoreTransferable)
import CoreTransferable
import UniformTypeIdentifiers
private func kind(of url: URL) -> String? { UTType(filenameExtension: url.pathExtension)?.localizedDescription }
#else
private func kind(of url: URL) -> String? { url.pathExtension.uppercased() }
#endif

// The document that a screen shows, screens outside the phone, and boxes around documents.

extension View {
    /// The small title opens a menu in which the document can be shared.
    nonisolated public func navigationDocument(_ url: URL) -> some View {
        document { DocumentCard(title: Text(verbatim: url.deletingPathExtension().lastPathComponent), about: { DocumentCard<EmptyView>.about(kind(of: url), (try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? Int) }) { ShareLink(item: url) { ShareCircle() } } }
    }
    nonisolated func document<V: View>(@ViewBuilder _ card: @escaping @MainActor () -> V) -> some View { transformPreference(BarKey.self) { bar in MainActor.assumeIsolated { bar.document = AnyView(card()) } } }
}
private struct ShareCircle: View {
    var body: some View {
        Image(systemName: "square.and.arrow.up").font(.system(size: 13.5)).foregroundStyle(Color.primary).frame(width: 34.67, height: 34.67).background(Color.secondaryFill, in: Circle()).accessibilityLabel(Text(verbatim: "Share"))
    }
}
/// What the menu of a document's title shows: a page, the name, the kind and size, and a button to share it. Measured on iOS 18.0 and 27.2.
struct DocumentCard<Share: View>: View {
    let title: Text, about: () async -> String
    @ViewBuilder let share: Share
    @State private var details = ""
    @Environment(\.usesGlass) private var usesGlass
    static func about(_ kind: String?, _ bytes: Int?) -> String {
        [kind.map { $0.lowercased() == "plain text document" || $0.lowercased() == "text" ? "Text Document" : $0.capitalized }, bytes.map { $0 < 1000 ? "\($0) bytes" : ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .file) }].compactMap { $0 }.joined(separator: " \u{B7} ")
    }
    var body: some View {
        HStack(spacing: 8.67) {
            RoundedRectangle(cornerRadius: 2).fill(.white).frame(width: 28, height: 40).shadow(color: .black.opacity(0.1), radius: 4)
            VStack(alignment: .leading, spacing: 1) {
                title.font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.primary)
                Text(verbatim: details).font(.system(size: 13)).foregroundStyle(Color.secondary)
            }
            .lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            share.buttonStyle(.plain)
        }
        // The rows of a menu have room around them already.
        .padding(.horizontal, usesGlass ? -8 : -0.5).padding(.vertical, usesGlass ? -4.7 : 5).environment(\.isInMenu, false).task { details = await about() }
    }
}
#if canImport(CoreTransferable)
extension View {
    nonisolated public func navigationDocument<D: Transferable, I1: Transferable, I2: Transferable>(_ document: D, preview: SharePreview<I1, I2>) -> some View {
        self.document {
            DocumentCard(title: preview.text ?? Text(verbatim: preview.title), about: { DocumentCard<EmptyView>.about(document.exportedContentTypes().first?.localizedDescription, (try? await document.exported())?.count) }) {
                ShareLink(item: document, preview: preview) { ShareCircle() }
            }
        }
    }
}
#endif

/// Something that holds a document, which can be exchanged for a new value of it.
public protocol DocumentBaseBox<Document>: AnyObject {
    associatedtype Document
    var base: Document? { get set }
}

/// What an app shows on another screen or beside the camera. The simulated phone has neither, so the content never appears, as on a phone with nothing connected.
@MainActor @preconcurrency public protocol SceneAccessoryContent {
    associatedtype Body: SceneAccessoryContent
    var body: Body { get }
}
extension Never: SceneAccessoryContent {}
extension SceneAccessoryContent where Body == Never { public var body: Never { fatalError("\(Self.self) has no body") } }
extension SceneAccessoryContent {
    nonisolated public func onAvailabilityChange(perform action: @escaping (Bool) -> Void) -> some SceneAccessoryContent { _NoAccessory() }
}
public struct _NoAccessory: SceneAccessoryContent { public typealias Body = Never; nonisolated init() {} }
public struct ExternalNonInteractiveAccessory<Content: View>: SceneAccessoryContent {
    public typealias Body = Never
    nonisolated public init(@ViewBuilder content: () -> Content) {}
    nonisolated public init(isEnabled: Binding<Bool>, @ViewBuilder content: () -> Content) {}
}
public struct CameraCaptureAccessory<Content: View>: SceneAccessoryContent {
    public typealias Body = Never
    nonisolated public init(@ViewBuilder content: () -> Content) {}
    nonisolated public init(isEnabled: Binding<Bool>, @ViewBuilder content: () -> Content) {}
}
extension View {
    nonisolated public func sceneAccessory<C: SceneAccessoryContent>(content: () -> C) -> some View { self }
}
extension Scene {
    /// Only windows with a toolbar of their own, on a Mac, have such labels.
    nonisolated public func windowToolbarLabelStyle(_ toolbarLabelStyle: Binding<ToolbarLabelStyle>) -> some Scene { self }
    nonisolated public func windowToolbarLabelStyle(fixed: ToolbarLabelStyle) -> some Scene { self }
}
