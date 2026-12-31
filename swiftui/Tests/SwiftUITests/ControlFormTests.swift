@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

@MainActor @Suite struct ControlFormTests {
    private struct Alarm: Identifiable { let id: Int; var isOn: Bool, sound: String }
    private struct Several: View {
        @State var alarms = [Alarm(id: 0, isOn: true, sound: "Bell"), Alarm(id: 1, isOn: false, sound: "Horn")]
        var body: some View {
            VStack {
                Toggle("All", sources: $alarms, isOn: \.isOn)
                Picker("Sound", sources: $alarms, selection: \.sound) { Text("Bell").tag("Bell"); Text("Horn").tag("Horn") }.pickerStyle(.segmented)
                Text(alarms.map { "\($0.isOn) \($0.sound)" }.joined(separator: ", ")).accessibilityIdentifier("state")
                Toggle("Marked", sources: $alarms, isOn: \.isOn).toggleStyle(Marked())
            }
        }
    }
    private struct Marked: ToggleStyle { func makeBody(configuration: Configuration) -> some View { Text(configuration.isMixed ? "differs" : configuration.isOn ? "on" : "off").accessibilityIdentifier("mark") } }
    /// While they differ nothing is chosen, and a choice is for all.
    @Test func oneControlForSeveralValues() {
        let host = phone(Several())
        func state(_ id: String) -> String? { host.element(identifier: id)?.label }
        #expect(host.control(label: "All")?.value == "0" && host.control(label: "Bell")?.value == "0" && host.control(label: "Horn")?.value == "0" && state("mark") == "differs")
        host.tap(host.control(label: "All"))
        #expect(state("state") == "true Bell, true Horn" && host.control(label: "All")?.value == "1" && state("mark") == "on")
        host.tap(host.control(label: "Horn"))
        #expect(state("state") == "true Horn, true Horn" && host.control(label: "Horn")?.value == "1")
    }
    @Test func aPickerShowsTheTextOfTheApp() {
        let host = phone(Picker("Sound", selection: .constant(1)) { Text("Bell").tag(1); Text("Horn").tag(2) } currentValueLabel: { Text("Ding") })
        #expect(host.labels.contains { $0.contains("Ding") } && !host.labels.contains { $0.contains("Bell") })
    }
    private struct Tabs: View {
        @State var current = 0
        @State var isShown = false
        var customization = TabViewCustomization()
        var body: some View {
            TabView(selection: $current) {
                Tab("One", systemImage: "circle", value: 0) { Button("Show") { isShown = true } }.accessibilityIdentifier("first").customizationID("one")
                Tab("Two", systemImage: "circle", value: 1) { Text("page 2") }.disabled(true)
                Tab("Three", systemImage: "circle", value: 2) { Text("page 3") }.accessibilityLabel("Third").popover(isPresented: $isShown) { Text("Tip") }
                Tab("Four", systemImage: "circle", value: 3) { Text("page 4") }.customizationID("four")
            }
            .tabViewStyle(.sidebarAdaptable).tabViewCustomization(.constant(customization))
        }
    }
    /// Modifiers on a tab are for its button, not for its page.
    @Test(arguments: [18, 27]) func tabsHaveModifiersOfTheirOwn(ios: Int) {
        let host = phone(Tabs(), ios: ios)
        #expect(host.element(identifier: "first")?.label == "One" && host.control(label: "Third") != nil && host.control(label: "Two")?.enabled == false)
        host.tap(host.control(label: "Two"))
        #expect(!host.labels.contains("page 2"))
        host.tap(host.control(label: "Show"))
        host.advance(to: 2)
        #expect(host.labels.contains("Tip"))
    }
    @Test func hiddenTabsLeaveTheSidebar() throws {
        var customization = TabViewCustomization()
        customization[tab: "four"].sidebarVisibility = .hidden
        #expect(customization[tab: "four"].sidebarVisibility == .hidden && customization[tab: "one"].sidebarVisibility == .automatic && customization[section: "x"].tabOrder == nil)
        #expect(try JSONDecoder().decode(TabViewCustomization.self, from: JSONEncoder().encode(customization)) == customization)
        for (isHidden, custom) in [(false, TabViewCustomization()), (true, customization)] {
            let pad = host(1210, 834, Tabs(customization: custom).environment(\.horizontalSizeClass, .regular).environment(\.verticalSizeClass, .regular))
            pad.advance(to: 1)
            #expect((pad.control(label: "Four") == nil) == isHidden)
        }
        customization.resetVisibility()
        #expect(customization == TabViewCustomization())
    }
}
