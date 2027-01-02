// What Swift 6.4 adds to its collections: whether two hold the same storage, without a look at their elements.
import Foundation

#if !compiler(>=6.4)
private func same<T>(_ a: T, _ b: T) -> Bool {
    withUnsafeBytes(of: a) { a in withUnsafeBytes(of: b) { b in a.elementsEqual(b) } }
}
extension Array { public func isTriviallyIdentical(to other: Self) -> Bool { same(self, other) } }
extension ArraySlice { public func isTriviallyIdentical(to other: Self) -> Bool { same(self, other) } }
extension ContiguousArray { public func isTriviallyIdentical(to other: Self) -> Bool { same(self, other) } }
extension Dictionary { public func isTriviallyIdentical(to other: Self) -> Bool { same(self, other) } }
extension Set { public func isTriviallyIdentical(to other: Self) -> Bool { same(self, other) } }
extension String { public func isTriviallyIdentical(to other: Self) -> Bool { same(self, other) } }
extension Substring { public func isTriviallyIdentical(to other: Self) -> Bool { same(self, other) } }
extension UnsafeBufferPointer { public func isTriviallyIdentical(to other: Self) -> Bool { baseAddress == other.baseAddress && count == other.count } }
extension UnsafeMutableBufferPointer { public func isTriviallyIdentical(to other: Self) -> Bool { baseAddress == other.baseAddress && count == other.count } }
#endif
