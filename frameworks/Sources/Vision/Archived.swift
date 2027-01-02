// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension VNCircle: _SimArchived {}
extension VNFaceLandmarkRegion: _SimArchived, _SimUnchanging {}
extension VNFaceLandmarks: _SimArchived, _SimUnchanging {}
extension VNObservation: _SimArchived {}
extension VNPoint: _SimArchived {}
extension VNPoint3D: _SimArchived {}
extension VNRecognizedText: _SimArchived {}
extension VNVector: _SimArchived {}
extension VNVideoProcessor.RequestProcessingOptions: _SimCopied {}
#endif
