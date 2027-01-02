// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension PHAssetResourceCreationOptions: _SimCopied {}
extension PHAssetResourceRequestOptions: _SimCopied {}
extension PHLivePhoto: _SimArchived {}
#endif
