// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension CNChangeHistoryEvent: _SimArchived, _SimUnchanging {}
extension CNChangeHistoryFetchRequest: _SimArchived {}
extension CNContactFetchRequest: _SimArchived {}
extension CNContactFormatter: _SimArchived {}
extension CNContactProperty: _SimArchived, _SimCopied {}
extension CNContainer: _SimArchived, _SimUnchanging {}
extension CNGroup: _SimArchived {}
#endif
