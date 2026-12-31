import Foundation

// In Objective-C every class can be made without arguments. Swift doesn't let an extension replace NSObject's init(), but one whose
// only argument can be left out is called in the same way.
extension NSRegularExpression { public convenience init(_ nothing: Void = ()) { try! self.init(pattern: "(?:)", options: []) } }
