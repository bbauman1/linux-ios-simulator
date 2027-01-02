// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension INInteraction: _SimArchived {}
extension INParameter: _SimArchived, _SimCopied {}
extension INRelevantShortcut: _SimArchived, _SimCopied {}
extension INVoiceShortcut: _SimArchived, _SimCopied {}
#endif
