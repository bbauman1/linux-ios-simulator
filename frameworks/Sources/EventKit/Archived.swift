// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension EKParticipant: _SimCopied {}
extension EKRecurrenceDayOfWeek: _SimArchived, _SimCopied {}
extension EKRecurrenceEnd: _SimArchived, _SimCopied {}
extension EKRecurrenceRule: _SimCopied {}
extension EKStructuredLocation: _SimCopied {}
#endif
