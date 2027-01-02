// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension MTLFXFrameInterpolatorDescriptor: _SimCopied {}
extension MTLFXSpatialScalerDescriptor: _SimCopied {}
extension MTLFXTemporalDenoisedScalerDescriptor: _SimCopied {}
extension MTLFXTemporalScalerDescriptor: _SimCopied {}
#endif
