import Foundation

// The document that a screen shows, screens outside the phone, and boxes around documents.

extension View {
    /// The small title opens a menu in which the document can be shared.
    nonisolated public func navigationDocument(_ url: URL) -> some View {
        document { ShareLink(item: url) { DocumentTitle(title: Text(verbatim: url.lastPathComponent)) } }
    }
    nonisolated func document<V: View>(@ViewBuilder _ share: @escaping @MainActor () -> V) -> some View { transformPreference(BarKey.self) { bar in MainActor.assumeIsolated { bar.document = AnyView(share()) } } }
}
struct DocumentTitle: View {
    let title: Text
    var body: some View { Label { title } icon: { Image(systemName: "square.and.arrow.up") } }
}
#if canImport(CoreTransferable)
import CoreTransferable
extension View {
    nonisolated public func navigationDocument<D: Transferable, I1: Transferable, I2: Transferable>(_ document: D, preview: SharePreview<I1, I2>) -> some View {
        self.document { ShareLink(item: document, preview: preview) { DocumentTitle(title: preview.text ?? Text(verbatim: preview.title)) } }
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
