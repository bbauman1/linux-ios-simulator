// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension NIAlgorithmConvergence: _SimArchived, _SimCopied {}
extension NIConfiguration: _SimArchived, _SimCopied {}
extension NIDLTDOAMeasurement: _SimArchived, _SimCopied {}
extension NIDLTDOAMeasurement.FloorElevation: _SimCopied {}
extension NIDiscoveryToken: _SimArchived, _SimCopied {}
extension NINearbyObject: _SimArchived, _SimCopied {}
#endif
