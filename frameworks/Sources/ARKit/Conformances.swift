// Which protocols its types follow: the list of names does not say it.
extension ARAnchor: ARAnchorCopying { public func copy(with zone: NSZone? = nil) -> Any { self } }
extension ARImageAnchor: ARTrackable {}
extension ARFaceAnchor: ARTrackable {}
extension ARBodyAnchor: ARTrackable {}
extension ARGeoAnchor: ARTrackable {}
extension ARSCNView: ARSessionProviding {}
