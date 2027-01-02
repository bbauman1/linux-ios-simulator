@_exported import AppIntents
@_exported import UserNotifications

// What a notification is about, for Siri. Nothing here reads it but the app itself.
extension UNMutableNotificationContent { public var appEntityIdentifiers: [EntityIdentifier] { get { _entities.compactMap { $0 as? EntityIdentifier } } set { _entities = newValue } } }
