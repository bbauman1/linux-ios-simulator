@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

@MainActor @Suite struct OwnStyleTests {
    private func resolved(_ font: Font, around: Font? = nil) -> Font.Resolved {
        var env = EnvironmentValues()
        env.font = around
        return Font.Resolved(font: font.over(env.font).resolve(in: env), leading: .standard, capitals: font.over(env.font).capitals)
    }
    @Test func fontChangesCanBeSwitchedOff() {
        #expect(!resolved(.body.bold().bold(false)).isBold && !resolved(.headline.bold(false)).isBold && resolved(.body.bold(true)).isBold)
        #expect(!resolved(.body.italic().italic(false)).isItalic && !resolved(.body.monospaced().monospaced(false)).isMonospaced)
        #expect(resolved(.body.smallCaps(true)).isSmallCaps && !resolved(.body.smallCaps().smallCaps(false)).isLowercaseSmallCaps)
        let upper = resolved(.body.smallCaps().lowercaseSmallCaps(false))
        #expect(upper.isUppercaseSmallCaps && !upper.isLowercaseSmallCaps && resolved(.body.lowercaseSmallCaps().lowercaseSmallCaps(false)).isUppercaseSmallCaps == false)
        #expect(resolved(.headline.scaled(by: 2).pointSize(30)).pointSize == 30 && resolved(.headline.pointSize(30)).isBold)
    }
    /// `Font.default` is the font of the surroundings.
    @Test func theDefaultFontComesFromAround() {
        #expect(resolved(.default).pointSize == 17 && resolved(.default.bold(), around: .largeTitle).pointSize == 34 && resolved(.default.bold(), around: .largeTitle).isBold)
        final class Seen { var size: CGFloat = 0 }
        struct Reader: View {
            @Environment(\.font) var font; @Environment(\.fontResolutionContext) var context
            let seen: Seen
            var body: some View { let _ = seen.size = font?.resolve(in: context).pointSize ?? 0; Text("x") }
        }
        let seen = Seen()
        _ = phone(Reader(seen: seen).font(.default.scaled(by: 2)).font(.system(size: 20)))
        #expect(seen.size == 40)
    }

    private struct Dates: DatePickerStyle {
        func makeBody(configuration: Configuration) -> some View {
            VStack {
                configuration.label
                Button(configuration.minimumDate == nil && configuration.maximumDate != nil && configuration.displayedComponents == .date ? "Reset" : "wrong") { configuration.selection = Date(timeIntervalSince1970: 0) }
                DatePicker("Inner", selection: configuration.$selection, displayedComponents: .date)
            }
        }
    }
    private struct DatePage: View {
        @State var date = Date(timeIntervalSince1970: 1e9)
        var body: some View {
            VStack {
                DatePicker("Birthday", selection: $date, in: ...Date(timeIntervalSince1970: 2e9), displayedComponents: .date).datePickerStyle(Dates())
                Text("\(Int(date.timeIntervalSince1970))").accessibilityIdentifier("seconds")
            }
        }
    }
    @Test func aDatePickerStyleOfTheApp() {
        let host = phone(DatePage())
        #expect(host.labels.contains("Birthday"))
        host.tap(host.control(label: "Reset"))
        #expect(host.element(identifier: "seconds")?.label == "0")
    }

    private struct Boxed: ControlGroupStyle {
        func makeBody(configuration: Configuration) -> some View { VStack { configuration.label; configuration.content; ControlGroup(configuration) } }
    }
    @Test func aControlGroupStyleOfTheApp() {
        func group() -> some View { ControlGroup("Edit") { Button("Cut") {}; Button("Copy") {} } }
        #expect(!phone(group()).labels.contains("Edit"))
        let host = phone(group().controlGroupStyle(Boxed()))
        #expect(host.labels.contains("Edit") && host.labels.filter { $0 == "Cut" }.count == 2)
    }
    @Test func aControlGroupAsAMenu() {
        let host = phone(ControlGroup("Edit") { Button("Cut") {}; Button("Copy") {} }.controlGroupStyle(.menu))
        #expect(!host.labels.contains("Cut"))
        host.tap(host.control(label: "Edit"))
        host.advance(to: 1)
        #expect(host.labels.contains("Cut"))
    }
    private struct Framed: TextEditorStyle { func makeBody(configuration: Configuration) -> some View { Text("written by me") } }
    @Test func aTextEditorStyleOfTheApp() {
        #expect(phone(TextEditor(text: .constant("secret")).textEditorStyle(Framed())).labels.contains("written by me"))
    }

    // MARK: - Bars

    @Test(arguments: [18, 27]) func itemsThatDontShow(ios: Int) {
        let host = phone(NavigationStack {
            Text("Page").toolbar(id: "bar") {
                ToolbarItem(id: "a", placement: .topBarLeading) { Button("Shown") {} }.hidden(false).customizationBehavior(.disabled)
                ToolbarItem(id: "b", placement: .topBarTrailing) { Button("Gone") {} }.hidden()
                ToolbarItem(id: "c", placement: .topBarTrailing) { Button("Optional") {} }.defaultCustomization(.hidden)
                ToolbarItem(id: "d", placement: .topBarTrailing) { Button("Rare") {} }.defaultCustomization(.hidden, options: .alwaysAvailable)
            }
        }, ios: ios)
        #expect(host.labels.contains("Shown") && !host.labels.contains { ["Gone", "Optional", "Rare"].contains($0) })
        host.tap(host.control(label: "More"))
        host.advance(to: 1)
        #expect(host.labels.contains("Rare") && !host.labels.contains("Optional"))
    }
    @Test(arguments: [18, 27]) func aTitleAtTheStart(ios: Int) throws {
        func middle(_ alignment: ToolbarTitleAlignment) throws -> Double {
            let host = phone(NavigationStack { Text("Page").navigationTitle("Library").navigationBarTitleDisplayMode(.inline).toolbarTitleAlignment(alignment).toolbar { Button("Add") {} } }, ios: ios)
            let frame = try #require(host.element(label: "Library")).frame
            return frame[0] + frame[2] / 2
        }
        let usual = try middle(.automatic)
        #expect(try middle(.center) == usual && middle(.leading) < usual - 80)
    }
    private struct Search: View {
        @State var text = ""
        var body: some View { NavigationStack { Text("Found \(text)").navigationTitle("Library").searchable(text: $text, placement: .toolbarPrincipal, prompt: "Find").toolbar { Button("Add") {} } } }
    }
    @Test(arguments: [18, 27]) func aSearchFieldInPlaceOfTheTitle(ios: Int) throws {
        let host = phone(Search(), ios: ios)
        let field = try #require(host.element(label: "Search")).frame
        #expect(field[1] < 110 && field[2] > 100 && host.control(label: "Add") != nil && host.labels.filter { $0 == "Search" }.count == 1)
        host.tap(host.element(label: "Search"))
        host.advance(to: 1)
        host.type("ab", capitalizes: false)
        #expect(host.labels.contains("Found ab") && host.element(label: "Search")!.frame[1] < 110)
    }
    @Test func theStatusBarAsABar() {
        let host = phone(Text("x").toolbarVisibility(.hidden, for: .statusBar).toolbarColorScheme(.dark, for: .statusBar))
        host.update()
        #expect(host.statusBar.isHidden && host.statusBar.scheme == .dark)
    }
    @Test func aBorderInAnotherShape() {
        func left(_ shape: TextInputBorderShape) -> Double? { phone(TextField("Name", text: .constant("Text")).textFieldStyle(.bordered).textInputBorderShape(shape).accessibilityIdentifier("field")).frame("field")?[2] }
        #expect(left(.capsule) != nil && left(.roundedRectangle) != nil)
    }
}
