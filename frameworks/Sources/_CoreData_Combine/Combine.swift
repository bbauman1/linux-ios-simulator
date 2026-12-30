import Combine
@_exported import CoreData
import FoundationAdditions

// Every managed object tells before it changes, so views can watch one with @ObservedObject.
extension NSManagedObject: ObservableObject {
  public var objectWillChange: ObservableObjectPublisher {
    if let made = _publisher as? ObservableObjectPublisher { return made }
    let new = ObservableObjectPublisher(); _publisher = new; _observers[ObjectIdentifier(new)] = { [unowned new] in new.send() }
    return new
  }
}

#if !SIM_OBJC_RUNTIME
extension NSObjectProtocol where Self: NSManagedObject {
  public func publisher<Value>(for keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [.initial, .new]) -> AnyPublisher<Value, Never> {
    Deferred { [self] in
      let subject = PassthroughSubject<Value, Never>()
      let watch = observe(keyPath) { object, _ in subject.send(object[keyPath: keyPath]) }
      let changes = subject.handleEvents(receiveCancel: { watch.invalidate() })
      return options.contains(.initial) ? changes.prepend(self[keyPath: keyPath]).eraseToAnyPublisher() : changes.eraseToAnyPublisher()
    }.eraseToAnyPublisher()
  }
}
#endif
