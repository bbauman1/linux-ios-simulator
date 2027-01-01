import Foundation

// Linux says that these are not Sendable. Apple's say that they are, or say nothing, and then apps share them between tasks without an error.
extension DispatchWorkItemFlags: @retroactive @unchecked Sendable {}
extension UserDefaults: @retroactive @unchecked Sendable {}
extension Thread: @retroactive @unchecked Sendable {}
extension ISO8601DateFormatter: @retroactive @unchecked Sendable {}
extension ByteCountFormatter: @retroactive @unchecked Sendable {}
extension LengthFormatter: @retroactive @unchecked Sendable {}
extension NSPredicate: @retroactive @unchecked Sendable {}
extension NSSortDescriptor: @retroactive @unchecked Sendable {}
extension NSAttributedString: @retroactive @unchecked Sendable {}
extension NSCalendar: @retroactive @unchecked Sendable {}
extension NSCharacterSet: @retroactive @unchecked Sendable {}
extension NSIndexPath: @retroactive @unchecked Sendable {}
extension NSIndexSet: @retroactive @unchecked Sendable {}
extension NSTimeZone: @retroactive @unchecked Sendable {}
extension NSTextCheckingResult: @retroactive @unchecked Sendable {}
extension NSPersonNameComponents: @retroactive @unchecked Sendable {}
extension NSString: @retroactive @unchecked Sendable {}
extension NSData: @retroactive @unchecked Sendable {}
extension NSArray: @retroactive @unchecked Sendable {}
extension NSDictionary: @retroactive @unchecked Sendable {}
extension NSSet: @retroactive @unchecked Sendable {}
