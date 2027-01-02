// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension CTCellularPlanProperties: _SimArchived {}
extension CTCellularPlanProperties.lifecycle: _SimArchived {}
extension CTCellularPlanProvisioningRequest: _SimArchived {}
#endif
