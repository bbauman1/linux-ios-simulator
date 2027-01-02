import Foundation
/// The list, if it holds values of this class. Lists of Objective-C's classes don't tell by themselves.
func listed<T: NSObject>(_ value: Any, _: T.Type) -> [CNLabeledValue<T>]? {
  guard let all = value as? NSArray, let first = all.firstObject as? NSObject, first.value(forKey: "value") is T else { return nil }
  return all as? [CNLabeledValue<T>]
}
