import Foundation

/// How the objects were before the changes of one event. Undoing puts them back, and what it finds there becomes the next journal, for redoing.
struct Journal {
  final class Entry { let object: NSManagedObject, wasThere: Bool; var values: [String: Any?] = [:]; init(_ object: NSManagedObject, wasThere: Bool) { self.object = object; self.wasThere = wasThere } }
  var entries: [ObjectIdentifier: Entry] = [:], order: [Entry] = []

  /// Only the first time counts: later changes in the same event start from a value that nobody goes back to.
  mutating func entry(_ object: NSManagedObject, wasThere: Bool) -> Entry {
    if let entry = entries[ObjectIdentifier(object)] { return entry }
    let entry = Entry(object, wasThere: wasThere); entries[ObjectIdentifier(object)] = entry; order.append(entry); return entry
  }
  mutating func changes(_ object: NSManagedObject, _ key: String) {
    let entry = entry(object, wasThere: true); guard entry.wasThere, entry.values.index(forKey: key) == nil else { return }
    entry.values.updateValue(object.raw(key), forKey: key)
  }
  mutating func removes(_ object: NSManagedObject) { for key in object.entity.propertiesByName.keys where !(object.entity.propertiesByName[key] is NSFetchedPropertyDescription) { changes(object, key) } }
}
