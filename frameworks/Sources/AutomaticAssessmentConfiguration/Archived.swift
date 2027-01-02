// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension AEAssessmentApplication: _SimCopied {}
extension AEAssessmentConfiguration: _SimCopied {}
extension AEAssessmentParticipantConfiguration: _SimCopied {}
#endif
