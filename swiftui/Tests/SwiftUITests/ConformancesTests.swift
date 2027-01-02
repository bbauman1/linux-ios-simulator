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
    }
    @Test func leavesTheRestToSwift() {
        // Classes, tuples, optionals and `Any` can hold something that conforms.
        for type in [Parent.self, Child.self, (Int, Int).self, Int?.self, Any.self, Plain.Type.self] as [Any.Type] {
            #expect(!Conformances.rulesOut(type, (any Asked).self))
        }
        // More than one protocol
        #expect(!Conformances.rulesOut(Plain.self, (any Asked & Equatable).self))
    }
    /// Every view and modifier that the library compares by itself is still found.
    @Test func findsTypesThatCompareThemselves() {
        #expect(!Conformances.rulesOut(Int?.self, (any ViewValueComparable).self))
        #expect(!Conformances.rulesOut(_ConditionalContent<Text, Text>.self, (any ViewValueComparable).self))
        #expect(Conformances.rulesOut(Text.self, (any ViewValueComparable).self))
        #expect(!Conformances.rulesOut(Text.self, (any PrimitiveView).self))
        #expect(!Conformances.rulesOut(State<Int>.self, (any DynamicProperty).self))
    }
}
