// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension SHMatch: _SimArchived {}
extension SHMediaItem: _SimArchived, _SimUnchanging {}
extension SHSignature: _SimArchived, _SimUnchanging {}
#endif
