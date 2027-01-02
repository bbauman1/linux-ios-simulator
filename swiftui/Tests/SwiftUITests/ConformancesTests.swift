import Foundation
import Testing
@testable import SwiftUI

private protocol Asked {}
private struct Plain { var number = 1 }
private struct Direct: Asked {}
private enum Cases: Asked { case one }
private struct Wrapped<T> { var value: T }
extension Wrapped: Asked where T: Asked {}
private class Parent: Asked {}
private final class Child: Parent {}

/// Where the table rules something out, Swift's own cast has to fail as well.
@Suite struct ConformancesTests {
    @Test func saysNoOnlyWhereSwiftDoes() {
        func check<T>(_ value: T, asked: Bool, equatable: Bool) {
            #expect(Conformances.rulesOut(T.self, (any Asked).self) == !asked)
            #expect(Conformances.rulesOut(T.self, (any Equatable).self) == !equatable)
            #expect(value is any Asked ? asked : true)
            #expect(value is any Equatable ? equatable : true)
        }
        check(Plain(), asked: false, equatable: false)
        check(Direct(), asked: true, equatable: false)
        check(Cases.one, asked: true, equatable: true)
        check(3, asked: false, equatable: true)
        check([Plain()], asked: false, equatable: true)  // with conditions: the cast decides
        check(Wrapped(value: Plain()), asked: true, equatable: false)
        check(Wrapped(value: Direct()), asked: true, equatable: false)
        check(CGRect.zero, asked: false, equatable: true)
        check({ (x: Int) in x }, asked: false, equatable: false)
        check(Text("a"), asked: false, equatable: true)
        check((1, 2), asked: false, equatable: false)
        check(Plain() as Plain?, asked: false, equatable: true)
        check(Direct() as Direct?, asked: true, equatable: true)
        check(Direct() as Direct??, asked: true, equatable: true)
    }
    /// Where the table says how a type conforms, that works like the answer of Swift.
    @Test func saysYesWithTheSameFunctions() {
        func check<E: Equatable>(_ type: E.Type, _ value: Any, _ other: Any) { #expect(value as? E == value as? E); #expect(value as? E != other as? E) }
        func found(_ type: Any.Type) -> (any Equatable.Type)? { Conformances.type(type, as: (any Equatable).self) { $0 as? any Equatable.Type } }
        for (value, other) in [(1, 2), ("a", "b"), (CGRect.zero, CGRect.infinite), (Cases.one, 1), ([1], [2]), (Optional(1) as Any, 3), (Edge.top, Edge.bottom), (Text("a"), Text("b"))] as [(Any, Any)] {
            guard let type = found(Swift.type(of: value)) else { Issue.record("\(value) is equatable"); continue }
            check(type, value, other)
        }
        for type in [Plain.self, [Plain].self, Wrapped<Int>.self, Plain?.self, (Int, Int).self, Parent.self] as [Any.Type] { #expect(found(type) == nil) }
        // Kinds of a generic type have functions of their own.
        for type in [State<Int>.self, State<String>.self, Binding<Text>.self] as [Any.Type] {
            let found: (any DynamicProperty.Type)? = Conformances.type(type, as: (any DynamicProperty).self) { _ in nil }
            #expect(found.map { ObjectIdentifier($0) } == ObjectIdentifier(type))
        }
        var asked = 0
        func conforms(_ type: Any.Type) -> Bool {
            let found: (any Asked.Type)? = Conformances.type(type, as: (any Asked).self) { asked += 1; return $0 as? any Asked.Type }
            return found != nil
        }
        #expect(conforms(Direct.self) && conforms(Wrapped<Direct>.self) && !conforms(Wrapped<Plain>.self))
        #expect(asked == 2)
    }
    @Test func leavesTheRestToSwift() {
        // Classes, optionals of them and `Any` can hold something that conforms.
        for type in [Parent.self, Child.self, Parent?.self, Any?.self, Any.self, Plain.Type.self] as [Any.Type] {
            #expect(!Conformances.rulesOut(type, (any Asked).self))
        }
        // More than one protocol
        #expect(!Conformances.rulesOut(Plain.self, (any Asked & Equatable).self))
    }
    /// An object counts by its own class, also where a variable says less.
    @Test func looksAtTheObjectItself() {
        final class Same: Equatable { let n: Int; init(_ n: Int) { self.n = n }; static func == (a: Same, b: Same) -> Bool { a.n == b.n } }
        class Loose {}
        final class Tight: Loose, Equatable { static func == (a: Tight, b: Tight) -> Bool { true } }
        #expect(!Conformances.rulesOut(valueOf: Child.self, (any Asked).self) && !Conformances.rulesOut(valueOf: Same.self, (any Equatable).self))
        #expect(Conformances.rulesOut(valueOf: Child.self, (any Equatable).self) && Conformances.rulesOut(valueOf: Loose.self, (any Equatable).self))
        for _ in 0..<2 {
            #expect(valuesMatch(Same(1), Same(1)) && !valuesMatch(Same(1), Same(2)))
            #expect(!valuesMatch(Loose(), Loose()) && valuesMatch(Tight() as Loose, Tight()) && !valuesMatch(Tight() as Loose, Loose()))
            #expect(valuesMatch(Same(3) as Any, Same(3)) && valuesMatch("a" as any Hashable, "a") && !valuesMatch("a" as any Hashable, 1))
            #expect(valuesMatch(1 as Int? as Any, 1 as Int?) && !valuesMatch(Plain(number: 1) as Any, Plain(number: 2)))
        }
    }
    /// Every view and modifier that the library compares by itself is still found.
    @Test func findsTypesThatCompareThemselves() {
        #expect(!Conformances.rulesOut(Int?.self, (any ViewValueComparable).self))
        #expect(!Conformances.rulesOut(_ConditionalContent<Text, Text>.self, (any ViewValueComparable).self))
        #expect(Conformances.rulesOut(Text.self, (any ViewValueComparable).self))
        #expect(!Conformances.rulesOut(Text.self, (any PrimitiveView).self))
        #expect(!Conformances.rulesOut(State<Int>.self, (any DynamicProperty).self))
    }
    /// Views of every size and alignment are read where they are.
    @Test func looksAtViewsInPlace() {
        struct Small: View { var n = 7; var body: some View { Text("a") } }
        struct Full: View { var a = 1, b = "text"; var body: some View { Text(b) } }
        struct Large: View { var name = "one", other = "two", third = [1, 2]; var body: some View { Text(name) } }
        struct Wide: View { var vector = SIMD8<Float>(repeating: 2), n = 5; var body: some View { Text("a") } }
        struct Aligned: View { var vector = SIMD4<Float>(1, 2, 3, 4); var body: some View { Text("a") } }
        struct Tiny: View { var isOn = true; var body: some View { Text("a") } }
        #expect(look(Small(), as: Small.self) { $0.pointee.n } == 7)
        #expect(look(Full(), as: Full.self) { $0.pointee.b } == "text")
        #expect(look(Large(), as: Large.self) { $0.pointee.third } == [1, 2] && look(Large(), as: Large.self) { $0.pointee.name } == "one")
        #expect(look(Wide(), as: Wide.self) { $0.pointee.vector[7] } == 2 && look(Wide(), as: Wide.self) { $0.pointee.n } == 5)
        #expect(look(Aligned(), as: Aligned.self) { $0.pointee.vector.w } == 4)
        #expect(look(Tiny(), as: Tiny.self) { $0.pointee.isOn })
        #expect(viewsMatch(Large(), Large(name: "o" + "ne"), as: Large.self) && !viewsMatch(Large(), Large(name: "x"), as: Large.self))
        #expect(viewsMatch(Small(), Small(), as: Small.self) && !viewsMatch(Small(), Small(n: 1), as: Small.self))
    }
    /// Kinds of a generic type that are seen for the first time compare like those before them.
    @Test func comparesEachKindOfAGenericType() {
        struct Row: Equatable { var name: String }
        func check<T>(_ a: T, _ same: T, _ other: T) { #expect(valuesMatch(a, same)); #expect(!valuesMatch(a, other)) }
        for _ in 0..<2 {
            check(Row(name: "a") as Row?, Row(name: "a"), nil)
            check(Row(name: "a long name for a row") as Row?, Row(name: "a long name for a " + "row"), Row(name: "b"))
            check(1.5 as Double?, 1.5, 2)
            check("a" as String??, "a", .some(nil))
            check([1, 2] as [Int]?, [1] + [2], [1])
            check((Row(name: "a") as Row?, 1), (Row(name: "a"), 1), (nil, 1))
            check(_ConditionalContent<Text, Color>(storage: .first(Text("a"))), .init(storage: .first(Text("a"))), .init(storage: .second(.red)))
            check(_ConditionalContent<Color, Text>(storage: .first(.blue)), .init(storage: .first(.blue)), .init(storage: .first(.red)))
        }
    }
}
