// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension HKActivityMoveModeObject: _SimArchived, _SimUnchanging {}
extension HKActivitySummary: _SimArchived, _SimUnchanging {}
extension HKAttachment: _SimArchived, _SimUnchanging {}
extension HKAudiogramSensitivityPoint: _SimArchived {}
extension HKAudiogramSensitivityPointClampingRange: _SimArchived, _SimUnchanging {}
extension HKAudiogramSensitivityTest: _SimArchived, _SimUnchanging {}
extension HKBiologicalSexObject: _SimArchived, _SimUnchanging {}
extension HKBloodTypeObject: _SimArchived, _SimUnchanging {}
extension HKClinicalCoding: _SimArchived, _SimUnchanging {}
extension HKClinicalRecord: _SimUnchanging {}
extension HKContactsLensSpecification: _SimArchived, _SimUnchanging {}
extension HKDeletedObject: _SimArchived {}
extension HKDevice: _SimArchived, _SimUnchanging {}
extension HKElectrocardiogram.VoltageMeasurement: _SimUnchanging {}
extension HKFHIRResource: _SimArchived, _SimUnchanging {}
extension HKFHIRVersion: _SimArchived, _SimUnchanging {}
extension HKFitzpatrickSkinTypeObject: _SimArchived, _SimUnchanging {}
extension HKGlassesLensSpecification: _SimArchived, _SimUnchanging {}
extension HKMedicationConcept: _SimArchived, _SimUnchanging {}
extension HKMedicationDoseEvent: _SimUnchanging {}
extension HKObject: _SimArchived {}
extension HKObjectType: _SimArchived, _SimUnchanging {}
extension HKQuantity: _SimArchived, _SimUnchanging {}
extension HKQueryDescriptor: _SimArchived, _SimCopied {}
extension HKScoredAssessment: _SimUnchanging {}
extension HKSource: _SimArchived, _SimUnchanging {}
extension HKSourceRevision: _SimArchived, _SimUnchanging {}
extension HKStateOfMind: _SimUnchanging {}
extension HKStatistics: _SimArchived, _SimUnchanging {}
extension HKUnit: _SimArchived, _SimUnchanging {}
extension HKUserAnnotatedMedication: _SimArchived, _SimUnchanging {}
extension HKVerifiableClinicalRecordSubject: _SimArchived, _SimUnchanging {}
extension HKVisionPrescription: _SimUnchanging {}
extension HKVisionPrism: _SimArchived, _SimUnchanging {}
extension HKWheelchairUseObject: _SimArchived, _SimUnchanging {}
extension HKWorkoutActivity: _SimArchived, _SimUnchanging {}
extension HKWorkoutConfiguration: _SimArchived, _SimCopied {}
extension HKWorkoutEffortRelationship: _SimArchived, _SimUnchanging {}
extension HKWorkoutEvent: _SimArchived, _SimUnchanging {}
extension HKWorkoutSession: _SimArchived {}
#endif
