// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension NFCISO7816APDU: _SimCopied {}
extension NFCNDEFMessage: _SimArchived {}
extension NFCNDEFPayload: _SimArchived {}
extension NFCTagCommandConfiguration: _SimCopied {}
extension NFCVASCommandConfiguration: _SimCopied {}
extension NFCVASResponse: _SimCopied {}
#endif
