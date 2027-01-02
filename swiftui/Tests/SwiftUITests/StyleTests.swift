@testable @_spi(Host) import SwiftUI
import Combine
import Foundation
import Testing

@MainActor @Suite struct StyleTests {
    @Test func customToggleStyle() {
        struct Check: ToggleStyle {
            @Environment(\.isEnabled) private var isEnabled
            func makeBody(configuration: Configuration) -> some View {
                HStack { configuration.label; Text(configuration.isOn ? "on" : isEnabled ? "off" : "?").onTapGesture { configuration.isOn.toggle() } }
            }
        }
        struct Page: View { @State var isOn = false; var body: some View { Toggle("Sound", isOn: $isOn).toggleStyle(Check()) } }
        let host = host(300, 200, Page())
        #expect(host.labels == ["Sound", "off"])
        host.tap(host.element(label: "off")!)
        #expect(host.labels == ["Sound", "on"])
    }
    @Test func customLabelFieldAndBoxStyles() {
        struct Reversed: LabelStyle { func makeBody(configuration: Configuration) -> some View { HStack { Text("before"); configuration.title } } }
        // A style may hand the label back, which then has the default look instead of looping.
        struct Wrapped: LabelStyle { func makeBody(configuration: Configuration) -> some View { Label(configuration).padding(1) } }
        struct Named: TextFieldStyle { func _body(configuration: TextField<Self._Label>) -> some View { VStack { Text("name"); configuration } } }
        #expect(host(300, 200, Label("a", systemImage: "star").labelStyle(Reversed())).labels == ["before", "a"])
        #expect(host(300, 200, Label("a", systemImage: "star").labelStyle(Wrapped())).labels == ["a"])
        #expect(host(300, 200, TextField("type", text: .constant("")).textFieldStyle(Named())).labels.contains("name"))
        #expect(host(300, 200, GroupBox("Box") { Text("inside") }).labels == ["Box", "inside"])
    }
    private struct Pages: View {
        @State var page = "a"
        var body: some View {
            VStack(spacing: 0) {
                TabView(selection: $page) { ForEach(["a", "b", "c"], id: \.self) { Box($0).tag($0) } }.tabViewStyle(.page(indexDisplayMode: .never))
                Button(page) { page = "c" }.frame(height: 20)
            }
        }
    }
    @Test func pagesFollowSwipesAndTheSelection() {
        let host = host(100, 200, Pages())
        func swipe(_ from: CGFloat, _ to: CGFloat, at time: Double) {
            host.touchBegan(at: CGPoint(x: from, y: 50), time: time)
            for i in 1...6 { host.touchMoved(at: CGPoint(x: from + (to - from) * CGFloat(i) / 6, y: 50), time: time + Double(i) / 60) }
            host.touchEnded(at: CGPoint(x: to, y: 50), time: time + 0.1)
            host.advance(to: time + 5)
        }
        #expect(host.frame("a") == [0, 0, 100, 180])
        // Even a long, fast swipe moves one page.
        swipe(95, 5, at: 0)
        #expect(host.frame("b") == [0, 0, 100, 180] && host.labels.contains("b"))
        host.tap(host.element(label: "b")!)
        #expect(host.frame("c") == [0, 0, 100, 180])
        swipe(5, 95, at: 10)
        #expect(host.frame("b") == [0, 0, 100, 180] && host.labels.contains("b"))
    }
    @Test func dismissThroughPresentationMode() {
        struct Sheet: View { @Environment(\.presentationMode) var mode; var body: some View { Button("close") { mode.wrappedValue.dismiss() } } }
        struct Page: View { @State var shows = true; var body: some View { Text(shows ? "open" : "closed").sheet(isPresented: $shows) { Sheet() } } }
        let host = phone(Page())
        host.tap(host.element(label: "close")!)
        #expect(host.labels.contains("closed"))
    }
}

@Suite struct CombineTests {
    @Test func publishedAndNotifications() {
        final class Model: ObservableObject { @Published var name = "a" }
        let model = Model(), center = NotificationCenter()
        var names: [String] = [], posts = 0
        var bag = Set<AnyCancellable>()
        model.$name.removeDuplicates().sink { names.append($0) }.store(in: &bag)
        center.publisher(for: .init("post")).sink { _ in posts += 1 }.store(in: &bag)
        (model.name, model.name) = ("b", "b")
        center.post(name: .init("post"), object: nil)
        #expect(names == ["a", "b"] && posts == 1)
        bag = []
        model.name = "c"
        #expect(names == ["a", "b"])
    }
    @Test func mergingKeepsEveryValue() {
        let a = PassthroughSubject<Int, Never>(), b = PassthroughSubject<Int, Never>(), c = [7, 8].publisher
        var values: [Int] = [], isOver = false
        let merged = a.merge(with: b, c).sink(receiveCompletion: { _ in isOver = true }, receiveValue: { values.append($0) })
        a.send(1); b.send(2); a.send(completion: .finished); b.send(3)
        #expect(values == [7, 8, 1, 2, 3] && !isOver)
        b.send(completion: .finished)
        #expect(isOver)
        merged.cancel()
        // With limited demand nothing is lost either.
        var two: [Int] = [], finished = false
        Publishers.Merge([1, 2].publisher, [3, 4].publisher).prefix(3).sink(receiveCompletion: { _ in finished = true }, receiveValue: { two.append($0) }).cancel()
        #expect(two.count == 3 && finished)
        var slow: (any Subscription)?, got: [Int] = [], ended = false
        Publishers.MergeMany([1, 2].publisher, [3].publisher).subscribe(AnySubscriber(receiveSubscription: { slow = $0; $0.request(.max(1)) }, receiveValue: { got.append($0); return .none }, receiveCompletion: { _ in ended = true }))
        #expect(got.count == 1)
        slow?.request(.max(2))
        #expect(got.sorted() == [1, 2, 3] && ended)
        enum Broken: Error { case it }
        var failures = 0
        let bad = PassthroughSubject<Int, Broken>(), good = PassthroughSubject<Int, Broken>()
        let sink = bad.merge(with: good).sink(receiveCompletion: { if case .failure = $0 { failures += 1 } }, receiveValue: { _ in failures += 10 })
        bad.send(completion: .failure(.it)); good.send(1)
        #expect(failures == 1)
        sink.cancel()
    }
    @Test func schedulersFuturesAndValues() async throws {
        let subject = PassthroughSubject<Int, Never>()
        async let last = subject.debounce(for: .milliseconds(30), scheduler: DispatchQueue.global()).first().values.first { _ in true }
        try await Task.sleep(for: .milliseconds(50))
        for i in 1...3 { subject.send(i) }
        #expect(await last == 3)
        let future = Future<Int, any Error> { $0(.success(7)) }
        #expect(try await future.value == 7)
        #expect(Subscribers.Demand.max(1) < .unlimited)
        struct Point: Codable, Equatable { var x = 1 }
        let decoded = try await Just(try JSONEncoder().encode(Point())).decode(type: Point.self, decoder: JSONDecoder()).values.first { _ in true }
        #expect(decoded == Point())
    }
}

@MainActor @Suite struct WheelTests {
    @Test func placesAreReversible() {
        for rows in [-3.2, -1, 0, 0.4, 2, 4] {
            let place = WheelPlace(rows: rows, rowHeight: 32, pickerHeight: 216, x: -90), p = CGPoint(x: 12, y: -7), back = place.unproject(place.project(p))
            #expect(abs(back.x - p.x) < 1e-6 && abs(back.y - p.y) < 1e-6)
        }
        #expect(WheelPlace(rows: 0, rowHeight: 32, pickerHeight: 216, x: 50).project(.zero) == .zero)
    }
    @Test func tapsFindTheRowsWhereTheyAreDrawn() async throws {
        struct Page: View { @State var n = 5; var body: some View { VStack(spacing: 0) { Picker("n", selection: $n) { ForEach(0..<20) { Text("\($0)") } }.pickerStyle(.wheel).labelsHidden().frame(height: 216); Text("n\(n)") } } }
        let host = host(300, 300, Page())
        // The third row below the band is drawn 81 points down, not 96.
        host.tap(at: CGPoint(x: 150, y: 32 + 108 + 76))
        for _ in 0..<60 where !host.labels.contains("n8") { try await Task.sleep(nanoseconds: 50_000_000) }
        #expect(host.labels.contains("n8"))
    }
    @Test func aWheelKeepsItsHeight() {
        struct Wheel: View { var body: some View { Picker("n", selection: .constant(5)) { ForEach(0..<20) { Text("\($0)") } }.pickerStyle(.wheel).labelsHidden(); Text("below") } }
        // A scroll view offers no height, and a page more than the wheel takes.
        for host in [host(300, 600, ScrollView { VStack(spacing: 0) { Wheel() } }), host(300, 600, VStack(alignment: .leading, spacing: 0) { Wheel(); Spacer(minLength: 0) })] {
            #expect(host.element(label: "below").map { abs($0.frame.minY - 216) < 1 } == true)
        }
    }
}
