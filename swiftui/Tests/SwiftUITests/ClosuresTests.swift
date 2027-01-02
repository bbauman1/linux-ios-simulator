import Foundation
import Testing
@testable @_spi(Host) @_spi(Builders) import SwiftUI

/// Runtime/Closures.swift: two closures are the same if they run the same code and hold the same values.
@MainActor struct ClosuresTests {
    final class Model { var count = 0; func add() { count += 1 } }
    struct Song: Equatable {
        var id = 1, title = "A title that needs memory of its own", cover: Double? = 1.5
        static func == (a: Self, b: Self) -> Bool { a.id == b.id }
    }
    struct Action { let run: () -> Void }
    struct Naming { let name: (Int) -> String }
    struct Making<T> { let make: () -> T }
    /// A new closure each time, as a body makes them. In a struct like a view, since a closure alone is wrapped again for each call here.
    func play(_ song: Song, _ model: Model) -> Action { Action { model.count += song.title.count } }
    func add(_ step: Int, _ name: String) -> Naming { Naming { name + String($0 + step) } }
    func wrap(_ inner: Action, _ isOn: Bool) -> Action { let run = inner.run; return Action { if isOn { run() } } }
    func show<T>(_ value: T) -> Making<T> { Making { value } }
    func drawn(_ content: any View, _ style: AnyShapeStyle?) -> Making<AnyView> { Making { AnyView(content.foregroundStyle(style ?? AnyShapeStyle(.red))) } }
    func later(_ model: Model) -> Action { Action { [weak model] in model?.add() } }
    func method(_ model: Model) -> Action { Action(run: model.add) }

    @Test func holdsTheSame() {
        let model = Model(), other = Model()
        for _ in 0..<2 {
            #expect(valuesMatch(play(Song(), model), play(Song(title: "A title that needs memory of " + "its own"), model)))
            #expect(!valuesMatch(play(Song(), model), play(Song(), other)))
            #expect(valuesMatch(add(1, "a"), add(1, "a")) && !valuesMatch(add(1, "a"), add(2, "a")) && !valuesMatch(add(1, "a"), add(1, "b")))
            #expect(valuesMatch(wrap(play(Song(), model), true), wrap(play(Song(), model), true)))
            #expect(!valuesMatch(wrap(play(Song(), model), true), wrap(play(Song(), other), true)))
            #expect(!valuesMatch(wrap(play(Song(), model), true), wrap(later(model), true)))
            #expect(valuesMatch(method(model), method(model)) && !valuesMatch(method(model), method(other)))
            #expect(valuesMatch(later(model), later(model)) && !valuesMatch(later(model), later(other)))
            #expect(valuesMatch(show(7), show(7)) && !valuesMatch(show(7), show(8)))
        }
    }
    /// What a generic function makes, also one in a generic type.
    @Test func holdsGenericValues() {
        struct Pair<A> { let first: A
            func with<B, C>(_ second: B, _ third: C) -> Making<String> { Making { "\(first) \(second) \(third)" } }
            func list<B>(_ second: B?) -> Making<[Any]> { let all = (first, second); return Making { [all] } }
        }
        #expect(valuesMatch(show("a name that is long"), show("a name " + "that is long")) && !valuesMatch(show("a"), show("b")))
        #expect(valuesMatch(Pair(first: 1).with("a", 2.5), Pair(first: 1).with("a", 2.5)) && !valuesMatch(Pair(first: 1).with("a", 2.5), Pair(first: 1).with("a", 3)))
        let long = "a name that needs memory"
        #expect(valuesMatch(Pair(first: "a").with(long, 1), Pair(first: "a").with("a name " + "that needs memory", 1)))
        #expect(valuesMatch(Pair(first: long).list(2), Pair(first: "a name " + "that needs memory").list(2)) && !valuesMatch(Pair(first: 1).list(2), Pair(first: 1).list(nil as Int?)))
    }
    /// A closure may use what `==` leaves out.
    @Test func looksPastTheEqualityOfTheApp() {
        let model = Model()
        #expect(Song() == Song(title: "b") && !valuesMatch(play(Song(), model), play(Song(title: "b"), model)))
        #expect(!valuesMatch(play(Song(), model), play(Song(cover: nil), model)))
    }
    @Test func comparesVariablesByPlace() {
        func counter(_ step: Int) -> Making<Int> { var n = 0; return Making { n += step; return n } }
        func step() -> Int { Int("1")! }
        let one = counter(step()), two = counter(step())
        #expect(valuesMatch(one, one) && !valuesMatch(one, two))
    }
    @Test func comparesViews() {
        #expect(valuesMatch(AnyView(Text("a")), AnyView(Text("a"))) && !valuesMatch(AnyView(Text("a")), AnyView(Text("b"))))
        #expect(!valuesMatch(AnyView(Text("a")), AnyView(Color.red)))
        func row(_ title: String, _ size: Double) -> some View {
            HStack { Text(title).padding(size).opacity(0.5); Color.red.frame(width: size); if size > 4 { Text("large") } }.background { Color.blue }.onTapGesture {}
        }
        #expect(valuesMatch(row("a", 3), row("a", 3)) && valuesMatch(AnyView(row("a", 5)), AnyView(row("a", 5))))
        #expect(!valuesMatch(row("a", 3), row("a", 4)) && !valuesMatch(row("a", 3), row("b", 3)) && !valuesMatch(row("a", 4), row("a", 5)))
        #expect(valuesMatch(drawn(Text("a"), nil), drawn(Text("a"), nil)) && !valuesMatch(drawn(Text("a"), nil), drawn(Text("a"), AnyShapeStyle(.blue))))
    }
    /// A closure that builds something has read its objects before, and they can say something else by now.
    @Test func distrustsObjectsInBuilders() {
        struct Tree { let model: Model; var inner: [Tree] = [], name = "t" }
        struct Box { let model: Model, name = "b" }
        struct Drawing { let draw: (inout Int, Int) -> Void }
        func count(_ model: Model) -> Naming { Naming { _ in "\(model.count)" } }
        func boxed(_ box: Box) -> Making<String> { Making { "\(box.model.count)" } }
        func list(_ models: [Model]) -> Making<Int> { Making { models.reduce(0) { $0 + $1.count } } }
        func maybe(_ model: Model?) -> Making<Int> { Making { model?.count ?? 0 } }
        func unknown(_ value: Any) -> Making<Int> { Making { (value as? Model)?.count ?? 0 } }
        func inner(_ other: Making<Int>) -> Making<Int> { Making { other.make() } }
        func acting(_ action: Action) -> Making<Action> { Making { action } }
        func tree(_ tree: Tree) -> Making<Int> { Making { tree.model.count } }
        func drawing(_ model: Model) -> Drawing { Drawing { size, _ in size = model.count } }
        let model = Model(), models = [model], same = Box(model: model), made = maybe(model)
        for _ in 0..<2 {
            #expect(!valuesMatch(count(model), count(model)) && !valuesMatch(boxed(same), boxed(same)) && !valuesMatch(list(models), list(models)))
            #expect(!valuesMatch(maybe(model), maybe(model)) && valuesMatch(maybe(nil), maybe(nil)) && !valuesMatch(unknown(model), unknown(model)) && valuesMatch(unknown(1), unknown(1)))
            #expect(!valuesMatch(inner(made), inner(made)) && valuesMatch(acting(play(Song(), model)), acting(play(Song(), model))))
            #expect(!valuesMatch(drawing(model), drawing(model)) && !valuesMatch(tree(Tree(model: model)), tree(Tree(model: model))))
        }
    }
    final class Songs: ObservableObject { @Published var names = ["one"] }
    /// The page is told of the change, and the builders on it hold nothing but the object.
    @Test(arguments: 0..<5) func updatesBuildersThatReadAnObject(_ way: Int) {
        struct Page: View {
            @ObservedObject var songs: Songs
            let way: Int
            var body: some View {
                switch way {
                case 0: ScrollViewReader { _ in VStack { ForEach(songs.names, id: \.self) { Text($0) } } }
                case 1: GeometryReader { _ in VStack { ForEach(0..<1) { _ in Text("\(songs.names.count) songs") } } }
                case 2: List(0..<1, id: \.self) { _ in Text(songs.names.last!) }
                default: ViewThatFits { Text(songs.names.joined(separator: " ")) }.overlay { ForEach(0..<1) { _ in Text(songs.names.last!) } }
                }
            }
        }
        /// Its closures hold the object and nothing else.
        struct Short: View {
            @ObservedObject var songs: Songs
            var body: some View {
                if songs.names.isEmpty { Text("none") } else { AnyView(ScrollViewReader { _ in VStack { ForEach(songs.names, id: \.self) { Text($0) } } }) }
            }
        }
        let songs = Songs(), size = CGSize(width: 300, height: 300)
        let host = way < 4 ? ViewHost(size: size, rootView: Page(songs: songs, way: way)) : ViewHost(size: size, rootView: Short(songs: songs))
        host.render()
        songs.names.append("two")
        host.render()
        #expect(host.element(label: way == 1 ? "2 songs" : "two") != nil)
    }
    /// What is beside a view that changes isn't worked out again.
    @Test func leavesTheRestAlone() {
        struct Label: View { let name: String; var body: some View { Text(name) } }
        struct Page: View {
            @State var count = 0
            let model = Model()
            var body: some View {
                VStack {
                    Button { count += 1 } label: { Text("add \(count)") }
                    Button { model.add() } label: { HStack { Label(name: "fixed"); Spacer() }.padding(4) }
                }
            }
        }
        let host = ViewHost(size: CGSize(width: 200, height: 200), rootView: Page())
        host.render()
        let before = host.bodyCounts[ObjectIdentifier(Label.self)]
        #expect(before == 1 && host.tap(host.element(label: "add 0")))
        host.render()
        #expect(host.bodyCounts[ObjectIdentifier(Page.self)] == 2 && host.bodyCounts[ObjectIdentifier(Label.self)] == before)
    }
    /// The button of each row holds the whole list. It stays as it is when a row is added, and does what the newest one would.
    @Test func keepsRowsWhenOneIsAdded() {
        final class Looks { var made = 0, counted = 0 }
        struct Style: ButtonStyle {
            let looks: Looks
            func makeBody(configuration: Configuration) -> some View { looks.made += 1; return configuration.label.padding(4) }
        }
        struct Page: View {
            @State var names = ["one", "two"]
            let looks: Looks
            var body: some View { VStack { Rows(names: names, looks: looks); Button("more") { names.append("three") } } }
        }
        struct Rows: View {
            let names: [String], looks: Looks
            var body: some View {
                ForEach(names, id: \.self) { name in
                    Button { looks.counted = names.count } label: {
                        HStack { Text(name).lineLimit(1).strikethrough(false).foregroundStyle(.secondary); Text("x").disabled(true) }
                    }
                    .buttonStyle(Style(looks: looks)).accessibilityLabel(name)
                }
            }
        }
        let looks = Looks(), host = ViewHost(size: CGSize(width: 300, height: 300), rootView: Page(looks: looks))
        host.render()
        let made = looks.made
        #expect(made == 2 && host.tap(host.element(label: "more")))
        host.render()
        #expect(looks.made == made + 1 && host.element(label: "three") != nil)
        #expect(host.tap(host.element(label: "one")) && looks.counted == 3)
    }
}
