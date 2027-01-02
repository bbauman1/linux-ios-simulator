// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension BAAppExtensionInfo: _SimArchived {}
extension BADownload: _SimArchived, _SimCopied {}
#endif
