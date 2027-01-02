// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension MLDictionaryConstraint: _SimArchived {}
extension MLDictionaryFeatureProvider: _SimArchived {}
extension MLFeatureDescription: _SimArchived, _SimCopied {}
extension MLFeatureValue: _SimArchived {}
extension MLImageConstraint: _SimArchived {}
extension MLImageSize: _SimArchived {}
extension MLImageSizeConstraint: _SimArchived {}
extension MLModelConfiguration: _SimArchived {}
extension MLModelDescription: _SimArchived {}
extension MLMultiArrayConstraint: _SimArchived {}
extension MLMultiArrayShapeConstraint: _SimArchived {}
extension MLNumericConstraint: _SimArchived {}
extension MLParameterDescription: _SimArchived {}
extension MLSequenceConstraint: _SimArchived {}
extension MLStateConstraint: _SimArchived {}
#endif
