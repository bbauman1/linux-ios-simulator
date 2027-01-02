// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension CXAction: _SimArchived, _SimCopied {}
extension CXCallUpdate: _SimCopied {}
extension CXHandle: _SimArchived {}
extension CXProviderConfiguration: _SimCopied {}
extension CXTransaction: _SimArchived, _SimCopied {}
#endif
