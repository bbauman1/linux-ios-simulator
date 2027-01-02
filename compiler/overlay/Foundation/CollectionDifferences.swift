import ObjectiveC

// A CollectionDifference travels through Objective-C as an object, as on Apple's systems. GNUstep has no class for it.
// AppleFiles.h tells Objective-C about these.

@objc(NSCollectionChangeType) public enum NSCollectionChangeType: Int, Sendable { case insert, remove }

/// One step of a difference between two ordered collections
@objc(NSOrderedCollectionChange) public class NSOrderedCollectionChange: NSObject {
  @objc public let object: Any?
  @objc public let changeType: NSCollectionChangeType
  @objc public let index: Int
  /// Where the same object is in the other collection, or NSNotFound
  @objc public let associatedIndex: Int
  @objc(initWithObject:type:index:associatedIndex:) public init(object: Any?, type: NSCollectionChangeType, index: Int, associatedIndex: Int) {
    self.object = object; changeType = type; self.index = index; self.associatedIndex = associatedIndex
  }
}

@objc(NSOrderedCollectionDifference) public class NSOrderedCollectionDifference: NSObject {
  @objc public let insertions: [NSOrderedCollectionChange]
  @objc public let removals: [NSOrderedCollectionChange]
  @objc public var hasChanges: Bool { !insertions.isEmpty || !removals.isEmpty }
  @objc(initWithChanges:) public init(changes: [NSOrderedCollectionChange]) {
    insertions = changes.filter { $0.changeType == .insert }.sorted { $0.index < $1.index }
    removals = changes.filter { $0.changeType == .remove }.sorted { $0.index < $1.index }
  }
}

extension CollectionDifference: _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSOrderedCollectionDifference {
    NSOrderedCollectionDifference(changes: map {
      switch $0 {
      case .insert(let at, let element, let other): NSOrderedCollectionChange(object: element, type: .insert, index: at, associatedIndex: other ?? NSNotFound)
      case .remove(let at, let element, let other): NSOrderedCollectionChange(object: element, type: .remove, index: at, associatedIndex: other ?? NSNotFound)
      }
    })
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSOrderedCollectionDifference, result: inout CollectionDifference?) -> Bool {
    var changes: [Change] = []
    for change in source.removals + source.insertions {
      guard let element = change.object as? ChangeElement else { return false }
      let other = change.associatedIndex == NSNotFound ? nil : change.associatedIndex
      changes.append(change.changeType == .insert ? .insert(offset: change.index, element: element, associatedWith: other) : .remove(offset: change.index, element: element, associatedWith: other))
    }
    result = CollectionDifference(changes)
    return result != nil
  }
  public static func _forceBridgeFromObjectiveC(_ source: NSOrderedCollectionDifference, result: inout CollectionDifference?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) { fatalError("The difference holds objects that aren't \(ChangeElement.self)") }
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSOrderedCollectionDifference?) -> CollectionDifference {
    var result: CollectionDifference?
    if let source { _forceBridgeFromObjectiveC(source, result: &result) }
    return result ?? CollectionDifference([])!
  }
}
