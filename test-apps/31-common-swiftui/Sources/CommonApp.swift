import SwiftUI

/// Calls that open source apps use often, one subject per page.
@main
struct CommonApp: App {
    private let page = UserDefaults.standard.string(forKey: "page") ?? "shapes"

    var body: some Scene {
        WindowGroup {
            switch page {
            case "styles": StylesPage()
            case "toggles": TogglesPage()
            case "access": AccessPage()
            case "grouped": GroupedPage()
            case "columns": ColumnsFormPage()
            case "legacy": LegacyPage()
            case "title-menu": TitleMenuPage()
            case "events": EventsPage()
            case "pager": PagerPage()
            case "moved": MovedPage()
            case "widths": WidthsPage()
            case "blurs": BlursPage()
            case "springs": SpringsPage()
            default: ShapesPage()
            }
        }
    }
}
