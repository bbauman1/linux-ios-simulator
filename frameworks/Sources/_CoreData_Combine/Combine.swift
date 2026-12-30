@_exported import Combine
@_exported import CoreData

// Every managed object tells before it changes, so views can watch one with @ObservedObject.
extension NSManagedObject: ObservableObject {
  public var objectWillChange: ObservableObjectPublisher {
    if let made = _publisher as? ObservableObjectPublisher { return made }
    let new = ObservableObjectPublisher(); _publisher = new; _observers[ObjectIdentifier(new)] = { [unowned new] in new.send() }
    return new
  }
}
