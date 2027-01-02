// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension CSCustomAttributeKey: _SimArchived, _SimCopied {}
extension CSLocalizedString: _SimArchived, _SimCopied {}
extension CSPerson: _SimArchived, _SimCopied {}
extension CSSearchQueryContext: _SimArchived, _SimCopied {}
extension CSSearchableIndexDescription: _SimArchived, _SimCopied {}
extension CSSearchableItem: _SimArchived, _SimCopied {}
extension CSSearchableItemAttributeSet: _SimArchived {}
extension CSSuggestion: _SimArchived, _SimCopied {}
#endif
