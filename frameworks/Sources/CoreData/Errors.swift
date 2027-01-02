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
  public static var managedObjectConstraintValidation: Self { .init(rawValue: NSManagedObjectConstraintValidationError) }
  public static var validationMultipleErrors: Self { .init(rawValue: NSValidationMultipleErrorsError) }
  public static var validationMissingMandatoryProperty: Self { .init(rawValue: NSValidationMissingMandatoryPropertyError) }
  public static var validationRelationshipLacksMinimumCount: Self { .init(rawValue: NSValidationRelationshipLacksMinimumCountError) }
  public static var validationRelationshipExceedsMaximumCount: Self { .init(rawValue: NSValidationRelationshipExceedsMaximumCountError) }
  public static var validationRelationshipDeniedDelete: Self { .init(rawValue: NSValidationRelationshipDeniedDeleteError) }
  public static var validationNumberTooLarge: Self { .init(rawValue: NSValidationNumberTooLargeError) }
  public static var validationNumberTooSmall: Self { .init(rawValue: NSValidationNumberTooSmallError) }
  public static var validationDateTooLate: Self { .init(rawValue: NSValidationDateTooLateError) }
  public static var validationDateTooSoon: Self { .init(rawValue: NSValidationDateTooSoonError) }
  public static var validationInvalidDate: Self { .init(rawValue: NSValidationInvalidDateError) }
  public static var validationStringTooLong: Self { .init(rawValue: NSValidationStringTooLongError) }
  public static var validationStringTooShort: Self { .init(rawValue: NSValidationStringTooShortError) }
  public static var validationStringPatternMatching: Self { .init(rawValue: NSValidationStringPatternMatchingError) }
  public static var validationInvalidURI: Self { .init(rawValue: NSValidationInvalidURIError) }
  public static var managedObjectContextLocking: Self { .init(rawValue: NSManagedObjectContextLockingError) }
  public static var persistentStoreCoordinatorLocking: Self { .init(rawValue: NSPersistentStoreCoordinatorLockingError) }
  public static var managedObjectReferentialIntegrity: Self { .init(rawValue: NSManagedObjectReferentialIntegrityError) }
  public static var managedObjectExternalRelationship: Self { .init(rawValue: NSManagedObjectExternalRelationshipError) }
  public static var managedObjectMerge: Self { .init(rawValue: NSManagedObjectMergeError) }
  public static var managedObjectConstraintMerge: Self { .init(rawValue: NSManagedObjectConstraintMergeError) }
  public static var persistentStoreInvalidType: Self { .init(rawValue: NSPersistentStoreInvalidTypeError) }
  public static var persistentStoreTypeMismatch: Self { .init(rawValue: NSPersistentStoreTypeMismatchError) }
  public static var persistentStoreIncompatibleSchema: Self { .init(rawValue: NSPersistentStoreIncompatibleSchemaError) }
  public static var persistentStoreSave: Self { .init(rawValue: NSPersistentStoreSaveError) }
  public static var persistentStoreIncompleteSave: Self { .init(rawValue: NSPersistentStoreIncompleteSaveError) }
  public static var persistentStoreSaveConflicts: Self { .init(rawValue: NSPersistentStoreSaveConflictsError) }
  public static var coreData: Self { .init(rawValue: NSCoreDataError) }
  public static var persistentStoreOperation: Self { .init(rawValue: NSPersistentStoreOperationError) }
  public static var persistentStoreOpen: Self { .init(rawValue: NSPersistentStoreOpenError) }
  public static var persistentStoreTimeout: Self { .init(rawValue: NSPersistentStoreTimeoutError) }
  public static var persistentStoreUnsupportedRequestType: Self { .init(rawValue: NSPersistentStoreUnsupportedRequestTypeError) }
  public static var persistentStoreIncompatibleVersionHash: Self { .init(rawValue: NSPersistentStoreIncompatibleVersionHashError) }
  public static var migration: Self { .init(rawValue: NSMigrationError) }
  public static var migrationMissingSourceModel: Self { .init(rawValue: NSMigrationMissingSourceModelError) }
  public static var migrationMissingMappingModel: Self { .init(rawValue: NSMigrationMissingMappingModelError) }
  public static var inferredMappingModel: Self { .init(rawValue: NSInferredMappingModelError) }
  public static var sqlite: Self { .init(rawValue: NSSQLiteError) }
  public static var externalRecordImport: Self { .init(rawValue: NSExternalRecordImportError) }
}
extension CocoaError {
  public static var managedObjectValidation: CocoaError.Code { .managedObjectValidation }
  public static var managedObjectConstraintValidation: CocoaError.Code { .managedObjectConstraintValidation }
  public static var validationMultipleErrors: CocoaError.Code { .validationMultipleErrors }
  public static var validationMissingMandatoryProperty: CocoaError.Code { .validationMissingMandatoryProperty }
  public static var validationRelationshipLacksMinimumCount: CocoaError.Code { .validationRelationshipLacksMinimumCount }
  public static var validationRelationshipExceedsMaximumCount: CocoaError.Code { .validationRelationshipExceedsMaximumCount }
  public static var validationRelationshipDeniedDelete: CocoaError.Code { .validationRelationshipDeniedDelete }
  public static var validationNumberTooLarge: CocoaError.Code { .validationNumberTooLarge }
  public static var validationNumberTooSmall: CocoaError.Code { .validationNumberTooSmall }
  public static var validationDateTooLate: CocoaError.Code { .validationDateTooLate }
  public static var validationDateTooSoon: CocoaError.Code { .validationDateTooSoon }
  public static var validationInvalidDate: CocoaError.Code { .validationInvalidDate }
  public static var validationStringTooLong: CocoaError.Code { .validationStringTooLong }
  public static var validationStringTooShort: CocoaError.Code { .validationStringTooShort }
  public static var validationStringPatternMatching: CocoaError.Code { .validationStringPatternMatching }
  public static var validationInvalidURI: CocoaError.Code { .validationInvalidURI }
  public static var managedObjectContextLocking: CocoaError.Code { .managedObjectContextLocking }
  public static var persistentStoreCoordinatorLocking: CocoaError.Code { .persistentStoreCoordinatorLocking }
  public static var managedObjectReferentialIntegrity: CocoaError.Code { .managedObjectReferentialIntegrity }
  public static var managedObjectExternalRelationship: CocoaError.Code { .managedObjectExternalRelationship }
  public static var managedObjectMerge: CocoaError.Code { .managedObjectMerge }
  public static var managedObjectConstraintMerge: CocoaError.Code { .managedObjectConstraintMerge }
  public static var persistentStoreInvalidType: CocoaError.Code { .persistentStoreInvalidType }
  public static var persistentStoreTypeMismatch: CocoaError.Code { .persistentStoreTypeMismatch }
  public static var persistentStoreIncompatibleSchema: CocoaError.Code { .persistentStoreIncompatibleSchema }
  public static var persistentStoreSave: CocoaError.Code { .persistentStoreSave }
  public static var persistentStoreIncompleteSave: CocoaError.Code { .persistentStoreIncompleteSave }
  public static var persistentStoreSaveConflicts: CocoaError.Code { .persistentStoreSaveConflicts }
  public static var coreData: CocoaError.Code { .coreData }
  public static var persistentStoreOperation: CocoaError.Code { .persistentStoreOperation }
  public static var persistentStoreOpen: CocoaError.Code { .persistentStoreOpen }
  public static var persistentStoreTimeout: CocoaError.Code { .persistentStoreTimeout }
  public static var persistentStoreUnsupportedRequestType: CocoaError.Code { .persistentStoreUnsupportedRequestType }
  public static var persistentStoreIncompatibleVersionHash: CocoaError.Code { .persistentStoreIncompatibleVersionHash }
  public static var migration: CocoaError.Code { .migration }
  public static var migrationMissingSourceModel: CocoaError.Code { .migrationMissingSourceModel }
  public static var migrationMissingMappingModel: CocoaError.Code { .migrationMissingMappingModel }
  public static var inferredMappingModel: CocoaError.Code { .inferredMappingModel }
  public static var sqlite: CocoaError.Code { .sqlite }
  public static var externalRecordImport: CocoaError.Code { .externalRecordImport }
}

public enum NSMergePolicyType: UInt, Sendable { case errorMergePolicyType = 0, mergeByPropertyStoreTrumpMergePolicyType, mergeByPropertyObjectTrumpMergePolicyType, overwriteMergePolicyType, rollbackMergePolicyType }
/// The five built-in policies. What a subclass overrides is not called.
open class NSMergePolicy: NSObject, @unchecked Sendable {
  public let mergeType: NSMergePolicyType
  public init(merge type: NSMergePolicyType) { mergeType = type }
  // For subclasses. What they change in the objects counts, and what they leave is settled by the merge type afterwards.
  open func resolve(mergeConflicts list: [Any]) throws {
    let rows = list.compactMap { $0 as? NSMergeConflict }, values = list.compactMap { $0 as? NSConstraintConflict }
    if !rows.isEmpty { try resolve(optimisticLockingConflicts: rows) }; if !values.isEmpty { try resolve(constraintConflicts: values) }
  }
  open func resolve(optimisticLockingConflicts list: [NSMergeConflict]) throws { if mergeType == .errorMergePolicyType { throw failure(NSManagedObjectMergeError, "Could not merge changes.", [NSPersistentStoreSaveConflictsErrorKey: list]) } }
  open func resolve(constraintConflicts list: [NSConstraintConflict]) throws { if mergeType == .errorMergePolicyType { throw failure(NSManagedObjectConstraintMergeError, "Could not merge changes.", [NSPersistentStoreSaveConflictsErrorKey: list]) } }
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
