import CoreGraphics
import Foundation

// Apple's module lets apps count with these, as in `.required - 1`
extension UILayoutPriority {
  nonisolated public static func + (a: Self, b: Float) -> Self { Self(rawValue: a.rawValue + b) }
  nonisolated public static func - (a: Self, b: Float) -> Self { Self(rawValue: a.rawValue - b) }
  nonisolated public static func += (a: inout Self, b: Float) { a = a + b }
  nonisolated public static func -= (a: inout Self, b: Float) { a = a - b }
}
extension UIViewControllerTransitionCoordinator {
  @discardableResult public func animate(alongsideTransition animation: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool { animate(alongsideTransition: animation, completion: nil) }
}

// MARK: Sorting with a method
extension NSSortDescriptor {
    /// With one of Foundation's methods for strings, or a method of the app's own values that takes the other one.
    public convenience init(key: String?, ascending: Bool, selector: Selector?) {
        guard let selector, selector.description != "compare:" else { self.init(key: key, ascending: ascending); return }
        let name = selector.description
        self.init(key: key, ascending: ascending) { a, b in
            func text(_ v: Any) -> String? { v as? String ?? (v as? NSString).map { $0 as String } }
            if a is NSNull || b is NSNull { return a is NSNull ? (b is NSNull ? .orderedSame : .orderedAscending) : .orderedDescending }
            if let a = text(a), let b = text(b) {
                switch name {
                case "caseInsensitiveCompare:": return a.caseInsensitiveCompare(b)
                case "localizedCompare:": return a.localizedCompare(b)
                case "localizedCaseInsensitiveCompare:": return a.localizedCaseInsensitiveCompare(b)
                case "localizedStandardCompare:": return a.localizedStandardCompare(b)
                default: break
                }
            }
            let answer = _perform(a as AnyObject, selector, [b])
            return answer as? ComparisonResult ?? (answer as? Int).flatMap(ComparisonResult.init) ?? .orderedSame
        }
    }
}
