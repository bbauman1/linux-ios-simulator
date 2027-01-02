// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import CoreLocation
import Foundation
import FoundationAdditions

extension CNContactStore {
}
extension CNContact {
  public var shortDebugDescription: String { get { _simKept(self, "shortDebugDescription") ?? "" } set { _simKeep(self, "shortDebugDescription", newValue) } }
}
extension CNMutableContact {
}
extension CNError {
}
