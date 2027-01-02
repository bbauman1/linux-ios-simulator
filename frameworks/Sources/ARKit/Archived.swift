// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension ARAnchor: _SimArchived {}
extension ARCamera: _SimCopied {}
extension ARConfiguration: _SimCopied {}
extension ARConfiguration.VideoFormat: _SimCopied {}
extension ARFaceGeometry: _SimArchived, _SimCopied {}
extension ARFrame: _SimCopied {}
extension ARGeoTrackingStatus: _SimArchived, _SimCopied {}
extension ARGeometryElement: _SimArchived {}
extension ARGeometrySource: _SimArchived {}
extension ARMeshGeometry: _SimArchived {}
extension ARPlaneExtent: _SimArchived {}
extension ARPlaneGeometry: _SimArchived {}
extension ARPointCloud: _SimArchived {}
extension ARReferenceObject: _SimArchived {}
extension ARSCNFaceGeometry: _SimArchived {}
extension ARSCNPlaneGeometry: _SimArchived {}
extension ARSession.CollaborationData: _SimArchived {}
extension ARWorldMap: _SimArchived, _SimCopied {}
#endif
