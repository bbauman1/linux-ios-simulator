// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension PKDateComponentsRange: _SimArchived, _SimCopied {}
extension PKIdentityElement: _SimCopied {}
extension PKIdentityIntentToStore: _SimCopied {}
#endif
