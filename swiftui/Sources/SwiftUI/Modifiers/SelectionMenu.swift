import Foundation

/// The context menu and main action of the rows in a list or table with a selection.
struct SelectionMenu {
    /// For the held row, with the chosen ones if it is one of them. `nil` when the row isn't of the menu's type.
    let items: @MainActor (_ held: AnyHashable, _ chosen: Set<AnyHashable>) -> AnyView?
    let open: (@MainActor (_ row: AnyHashable) -> Bool)?
}
private struct SelectionMenuKey: EnvironmentKey { static var defaultValue: SelectionMenu? { nil } }
extension EnvironmentValues { var selectionMenu: SelectionMenu? { get { self[SelectionMenuKey.self] } set { self[SelectionMenuKey.self] = newValue } } }
extension View {
    /// A menu for the rows of a list or table with a selection, and what a tap on a row does while not editing.
    /// Holding an empty part of the list opens no menu here.
    nonisolated public func contextMenu<I: Hashable, M: View>(forSelectionType itemType: I.Type = I.self, @ViewBuilder menu: @escaping (Set<I>) -> M, primaryAction: ((Set<I>) -> Void)? = nil) -> some View {
        nonisolated(unsafe) let (menu, action) = (menu, primaryAction)
        return environment(\.selectionMenu, SelectionMenu(items: { held, chosen in
            guard let item = held.base as? I else { return nil }
            return AnyView(menu(chosen.contains(held) ? Set(chosen.compactMap { $0.base as? I }) : [item]))
        }, open: action.map { action in { row in
            guard let item = row.base as? I else { return false }
            action([item])
            return true
        } }))
    }
}
/// Puts the menu of the list on one of its rows.
struct SelectionMenuRow<Row: View>: View {
    let row: Row, tag: AnyHashable?, chosen: Set<AnyHashable>?
    @Environment(\.selectionMenu) private var menu
    var body: some View {
        if let tag, let chosen, let items = menu?.items(tag, chosen) { row.contextMenu { items } } else { row }
    }
}
