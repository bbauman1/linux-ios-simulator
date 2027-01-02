// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension UNNotification: _SimArchived, _SimUnchanging {}
extension UNNotificationAction: _SimArchived, _SimCopied {}
extension UNNotificationActionIcon: _SimArchived, _SimCopied {}
extension UNNotificationAttachment: _SimArchived, _SimUnchanging {}
extension UNNotificationCategory: _SimArchived, _SimCopied {}
extension UNNotificationContent: _SimArchived {}
extension UNNotificationRequest: _SimArchived {}
extension UNNotificationResponse: _SimArchived, _SimUnchanging {}
extension UNNotificationSettings: _SimArchived, _SimUnchanging {}
extension UNNotificationSound: _SimArchived, _SimUnchanging {}
extension UNNotificationTrigger: _SimArchived, _SimUnchanging {}
#endif
