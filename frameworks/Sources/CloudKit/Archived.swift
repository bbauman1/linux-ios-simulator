// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension CKAllowedSharingOptions: _SimArchived, _SimCopied {}
extension CKFetchRecordZoneChangesOperation.ZoneConfiguration: _SimArchived, _SimCopied {}
extension CKFetchRecordZoneChangesOperation.ZoneOptions: _SimArchived, _SimCopied {}
extension CKLocationSortDescriptor: _SimArchived {}
extension CKNotification.ID: _SimArchived, _SimCopied {}
extension CKOperationGroup: _SimArchived, _SimCopied {}
extension CKQuery: _SimArchived {}
extension CKQueryOperation.Cursor: _SimArchived, _SimCopied {}
extension CKRecordZone: _SimArchived {}
extension CKShare.AccessRequester: _SimArchived, _SimCopied {}
extension CKShare.BlockedIdentity: _SimArchived, _SimCopied {}
extension CKShare.Metadata: _SimArchived, _SimCopied {}
extension CKShare.Participant: _SimArchived {}
extension CKSubscription: _SimArchived {}
extension CKSubscription.NotificationInfo: _SimArchived {}
extension CKUserIdentity: _SimArchived, _SimCopied {}
extension CKUserIdentity.LookupInfo: _SimArchived, _SimCopied {}
#endif
