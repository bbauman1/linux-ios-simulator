import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

@MainActor private var log: [String] = []
@MainActor private func note(_ text: String) { log.append(text) }

/// The page `order` of test-apps/18-details-swiftui, with the lists that Apple's simulators showed.
@MainActor private struct OrderView: View {
    @Observable final class Model { var filter = "home" }
    struct Inner: View {
        @Binding var filter: String
        @State private var model = Model()
        var body: some View {
            VStack {
                Color.red.onAppear { note("first child appears") }.onDisappear { note("first child goes") }
                Color.blue.onAppear { note("second child appears") }.onDisappear { note("second child goes") }
            }
            .task { note("inner task") }
            .onAppear { note("inner appears, \(filter)"); model.filter = filter }
            .onDisappear { note("inner goes") }
            .onChange(of: filter) { old, new in note("filter \(old) > \(new)"); model.filter = new }
            .onChange(of: model.filter) { old, new in note("model \(old) > \(new)"); if filter != new { filter = new } }
        }
    }
    struct Watched: View {
        let account: Int, name: String
        var body: some View { Color.green.onChange(of: account) { note("\(name) sees the change") } }
    }
    @State private var filter = "trending"
    @State private var account = 0
    var body: some View {
        VStack {
            HStack { Watched(account: account, name: "before"); Inner(filter: $filter).id(account); Watched(account: account, name: "after") }.frame(height: 20)
                .onChange(of: account) { note("account changed"); filter = "home" }
                .onAppear { note("outer appears") }
            Button("Change") { note("-- a new account"); account = 1 }
        }
    }
}
@MainActor @Suite(.serialized) struct OrderTests {
    @Test(arguments: [18, 27]) func eventsComeInApplesOrder(ios: Int) async throws {
        log = []
        let h = phone(OrderView(), ios: ios)
        h.render()
        for _ in 0..<20 { await Task.yield(); h.render() }
        h.element(label: "Change").map { _ = h.tap($0) }
        for _ in 0..<20 { await Task.yield(); h.render() }
        let start = ["outer appears", "second child appears", "first child appears"], next = ["-- a new account", "account changed", "after sees the change", "before sees the change", "second child appears", "first child appears"]
        let end = ["filter trending > home", "second child goes", "first child goes", "inner goes"]
        if ios == 18 {
            #expect(log == start + ["inner appears, trending", "model home > trending", "inner task"] + next + ["inner appears, home"] + end + ["inner task"])
        } else {
            #expect(log == start + ["inner task", "inner appears, trending", "model home > trending"] + next + ["inner task", "inner appears, home"] + end)
        }
    }
    @Test func aStackAppearsBeforeItsPage() {
        log = []
        let h = phone(NavigationStack { Text("Page").onAppear { note("page") } }.onAppear { note("stack") })
        h.render()
        #expect(log == ["stack", "page"])
    }
}
