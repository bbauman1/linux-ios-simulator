import Foundation

public let NSDetailedErrorsKey = "NSDetailedErrors", NSValidationObjectErrorKey = "NSValidationErrorObject", NSValidationKeyErrorKey = "NSValidationErrorKey", NSValidationPredicateErrorKey = "NSValidationErrorPredicate", NSValidationValueErrorKey = "NSValidationErrorValue"
public let NSAffectedStoresErrorKey = "NSAffectedStoresErrorKey", NSAffectedObjectsErrorKey = "NSAffectedObjectsErrorKey", NSPersistentStoreSaveConflictsErrorKey = "conflictList", NSSQLiteErrorDomain = "NSSQLiteErrorDomain"
public let NSManagedObjectValidationError = 1550, NSManagedObjectConstraintValidationError = 1551, NSValidationMultipleErrorsError = 1560, NSValidationMissingMandatoryPropertyError = 1570, NSValidationRelationshipLacksMinimumCountError = 1580
public let NSValidationRelationshipExceedsMaximumCountError = 1590, NSValidationRelationshipDeniedDeleteError = 1600, NSValidationNumberTooLargeError = 1610, NSValidationNumberTooSmallError = 1620, NSValidationDateTooLateError = 1630
public let NSValidationDateTooSoonError = 1640, NSValidationInvalidDateError = 1650, NSValidationStringTooLongError = 1660, NSValidationStringTooShortError = 1670, NSValidationStringPatternMatchingError = 1680, NSValidationInvalidURIError = 1690
public let NSManagedObjectContextLockingError = 132000, NSPersistentStoreCoordinatorLockingError = 132010, NSManagedObjectReferentialIntegrityError = 133000, NSManagedObjectExternalRelationshipError = 133010, NSManagedObjectMergeError = 133020, NSManagedObjectConstraintMergeError = 133021
public let NSPersistentStoreInvalidTypeError = 134000, NSPersistentStoreTypeMismatchError = 134010, NSPersistentStoreIncompatibleSchemaError = 134020, NSPersistentStoreSaveError = 134030, NSPersistentStoreIncompleteSaveError = 134040, NSPersistentStoreSaveConflictsError = 134050
public let NSCoreDataError = 134060, NSPersistentStoreOperationError = 134070, NSPersistentStoreOpenError = 134080, NSPersistentStoreTimeoutError = 134090, NSPersistentStoreUnsupportedRequestTypeError = 134091, NSPersistentStoreIncompatibleVersionHashError = 134100
public let NSMigrationError = 134110, NSMigrationMissingSourceModelError = 134130, NSMigrationMissingMappingModelError = 134140, NSInferredMappingModelError = 134190, NSSQLiteError = 134180, NSExternalRecordImportError = 134200

public let NSInsertedObjectsKey = "inserted", NSUpdatedObjectsKey = "updated", NSDeletedObjectsKey = "deleted", NSRefreshedObjectsKey = "refreshed", NSInvalidatedObjectsKey = "invalidated", NSInvalidatedAllObjectsKey = "invalidatedAll"
public let NSInsertedObjectIDsKey = "inserted_objectIDs", NSUpdatedObjectIDsKey = "updated_objectIDs", NSDeletedObjectIDsKey = "deleted_objectIDs", NSRefreshedObjectIDsKey = "refreshed_objectIDs", NSInvalidatedObjectIDsKey = "invalidated_objectIDs"
extension Notification.Name {
  public static let NSManagedObjectContextWillSave = Self("NSManagedObjectContextWillSaveNotification"), NSManagedObjectContextDidSave = Self("NSManagingContextDidSaveChangesNotification"), NSManagedObjectContextObjectsDidChange = Self("NSObjectsChangedInManagingContextNotification")
  public static let NSManagedObjectContextDidSaveObjectIDs = Self("NSManagedObjectContextDidSaveObjectIDsNotification"), NSManagedObjectContextDidMergeChangesObjectIDs = Self("NSManagedObjectContextDidMergeChangesObjectIDsNotification")
  public static let NSPersistentStoreCoordinatorStoresDidChange = Self("NSPersistentStoreCoordinatorStoresDidChangeNotification"), NSPersistentStoreCoordinatorStoresWillChange = Self("NSPersistentStoreCoordinatorStoresWillChangeNotification")
  public static let NSPersistentStoreRemoteChange = Self("NSPersistentStoreRemoteChangeNotification"), NSPersistentStoreDidImportUbiquitousContentChanges = Self("NSPersistentStoreDidImportUbiquitousContentChangesNotification")
}
func failure(_ code: Int, _ text: String, _ more: [String: Any] = [:]) -> NSError { NSError(domain: NSCocoaErrorDomain, code: code, userInfo: more.merging([NSLocalizedDescriptionKey: text]) { $1 }) }

public struct CoreDataError: Error, Hashable, Sendable {
  public struct Code: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue } }
  public let code: Code
}
extension CocoaError.Code {
  public static var managedObjectValidation: Self { .init(rawValue: NSManagedObjectValidationError) }
  public static var validationMultipleErrors: Self { .init(rawValue: NSValidationMultipleErrorsError) }
  public static var validationMissingMandatoryProperty: Self { .init(rawValue: NSValidationMissingMandatoryPropertyError) }
  public static var validationRelationshipDeniedDelete: Self { .init(rawValue: NSValidationRelationshipDeniedDeleteError) }
  public static var managedObjectMerge: Self { .init(rawValue: NSManagedObjectMergeError) }
  public static var managedObjectConstraintMerge: Self { .init(rawValue: NSManagedObjectConstraintMergeError) }
  public static var persistentStoreIncompatibleVersionHash: Self { .init(rawValue: NSPersistentStoreIncompatibleVersionHashError) }
  public static var persistentStoreOpen: Self { .init(rawValue: NSPersistentStoreOpenError) }
  public static var persistentStoreSave: Self { .init(rawValue: NSPersistentStoreSaveError) }
  public static var coreData: Self { .init(rawValue: NSCoreDataError) }
}

public enum NSMergePolicyType: UInt, Sendable { case errorMergePolicyType = 0, mergeByPropertyStoreTrumpMergePolicyType, mergeByPropertyObjectTrumpMergePolicyType, overwriteMergePolicyType, rollbackMergePolicyType }
/// The five built-in policies. What a subclass overrides is not called.
open class NSMergePolicy: NSObject, @unchecked Sendable {
  public let mergeType: NSMergePolicyType
  public init(merge type: NSMergePolicyType) { mergeType = type }
  public class var error: NSMergePolicy { NSErrorMergePolicy }
  public class var rollback: NSMergePolicy { NSRollbackMergePolicy }
  public class var overwrite: NSMergePolicy { NSOverwriteMergePolicy }
  public class var mergeByPropertyObjectTrump: NSMergePolicy { NSMergeByPropertyObjectTrumpMergePolicy }
  public class var mergeByPropertyStoreTrump: NSMergePolicy { NSMergeByPropertyStoreTrumpMergePolicy }
}
public let NSErrorMergePolicy = NSMergePolicy(merge: .errorMergePolicyType), NSMergeByPropertyStoreTrumpMergePolicy = NSMergePolicy(merge: .mergeByPropertyStoreTrumpMergePolicyType), NSMergeByPropertyObjectTrumpMergePolicy = NSMergePolicy(merge: .mergeByPropertyObjectTrumpMergePolicyType)
public let NSOverwriteMergePolicy = NSMergePolicy(merge: .overwriteMergePolicyType), NSRollbackMergePolicy = NSMergePolicy(merge: .rollbackMergePolicyType)
open class NSMergeConflict: NSObject, @unchecked Sendable {
  public let sourceObject: NSManagedObject, newVersionNumber: Int, oldVersionNumber: Int, objectSnapshot: [String: Any]?, cachedSnapshot: [String: Any]?, persistedSnapshot: [String: Any]?
  init(_ object: NSManagedObject, _ stored: Snapshot?) {
    sourceObject = object; newVersionNumber = Int(stored?.version ?? 0); oldVersionNumber = Int(object.version); objectSnapshot = object.dictionaryWithValues(forKeys: Array(object.entity.attributesByName.keys)); cachedSnapshot = object.committed; persistedSnapshot = stored?.values
  }
}
open class NSConstraintConflict: NSObject, @unchecked Sendable {
  public let constraint: [String], constraintValues: [String: Any], databaseObject: NSManagedObject?, conflictingObjects: [NSManagedObject]
  init(_ constraint: [String], _ database: NSManagedObject?, _ objects: [NSManagedObject]) { self.constraint = constraint; databaseObject = database; conflictingObjects = objects; constraintValues = objects.first?.dictionaryWithValues(forKeys: constraint) ?? [:] }
}
