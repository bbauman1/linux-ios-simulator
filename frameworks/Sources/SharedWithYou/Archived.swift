// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension SWHighlight: _SimArchived, _SimCopied {}
extension SWHighlightChangeEvent: _SimArchived {}
extension SWHighlightMembershipEvent: _SimArchived {}
extension SWHighlightMentionEvent: _SimArchived {}
extension SWHighlightPersistenceEvent: _SimArchived {}
#endif
