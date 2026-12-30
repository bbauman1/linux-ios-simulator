import Foundation

// Toolbar content written by an app, with a `body` and properties such as `@Environment` and `@State`.
//
// Its items are only known once it stands somewhere in the view tree, so it is placed behind the view
// that has the toolbar, as an empty view that reports the items.

@MainActor @preconcurrency public protocol ToolbarContent {
    associatedtype Body: ToolbarContent
    @ToolbarContentBuilder var body: Body { get }
    var _entries: _ToolbarEntries { get }
}
extension Never: ToolbarContent { public var _entries: _ToolbarEntries { .init(list: []) } }
extension ToolbarContent {
    public var _entries: _ToolbarEntries {
        .init(list: [ToolbarEntry(placement: .automatic, content: AnyView(ToolbarContentHost(content: .init(value: self))), isCustom: true)])
    }
}
extension ToolbarContent where Body == Never {
    public var body: Never { fatalError("This toolbar content has no body.") }
}
/// Content that people can rearrange on a Mac or iPad. A phone shows it as it is.
public protocol CustomizableToolbarContent: ToolbarContent {}
extension ToolbarItem: CustomizableToolbarContent {}
extension ToolbarItemGroup: CustomizableToolbarContent {}
extension ToolbarSpacer: CustomizableToolbarContent {}
extension _ToolbarList: CustomizableToolbarContent {}

/// Lets the properties inside `value` find their storage.
private struct ToolbarContentBox<C: ToolbarContent>: DynamicPropertyBox { var value: C }
private struct ToolbarContentHost<C: ToolbarContent>: View {
    let content: ToolbarContentBox<C>
    var body: some View { Color.clear.allowsHitTesting(false).toolbarEntries(content.value.body._entries.list) }
}

extension View {
    nonisolated func toolbarEntries(_ entries: [ToolbarEntry]) -> some View {
        // With an app's own content among them, all go through the background, which keeps their order.
        let hasCustom = entries.contains(where: \.isCustom), direct = hasCustom ? [] : entries
        let bar = direct.filter { $0.placement.side != .keyboard }, keyboard = direct.filter { $0.placement.side == .keyboard }
        return transformPreference(BarKey.self) { $0.items += bar }
            .transformPreference(KeyboardBarKey.self) { $0 += keyboard }
            .background {
                ForEach(Array((hasCustom ? entries : []).enumerated()), id: \.offset) { _, entry in
                    if entry.isCustom { entry.content } else { AnyView(Color.clear.allowsHitTesting(false).toolbarEntries([entry])) }
                }
            }
    }
}
