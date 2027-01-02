// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension ILClassificationRequest: _SimArchived {}
extension ILClassificationResponse: _SimArchived {}
extension ILCommunication: _SimArchived {}
extension ILMessageFilterCapabilitiesQueryRequest: _SimArchived {}
extension ILMessageFilterCapabilitiesQueryResponse: _SimArchived {}
extension ILMessageFilterQueryRequest: _SimArchived {}
extension ILMessageFilterQueryResponse: _SimArchived {}
extension ILNetworkResponse: _SimArchived {}
#endif
