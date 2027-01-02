// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension MKAddressFilter: _SimArchived, _SimCopied {}
extension MKMapCamera: _SimArchived {}
extension MKMapConfiguration: _SimArchived, _SimCopied {}
extension MKMapItem: _SimArchived {}
extension MKMapSnapshotter.Options: _SimCopied {}
extension MKPlacemark: _SimCopied {}
extension MKPointOfInterestFilter: _SimArchived, _SimCopied {}
#endif
