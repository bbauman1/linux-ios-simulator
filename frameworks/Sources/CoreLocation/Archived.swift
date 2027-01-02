// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension CLBeacon: _SimArchived, _SimUnchanging {}
extension CLBeaconIdentityConstraint: _SimArchived, _SimUnchanging {}
extension CLFloor: _SimArchived, _SimUnchanging {}
extension CLHeading: _SimArchived, _SimUnchanging {}
extension CLLocationSourceInformation: _SimArchived, _SimUnchanging {}
extension CLPlacemark: _SimArchived, _SimUnchanging {}
extension CLRegion: _SimArchived, _SimUnchanging {}
extension CLVisit: _SimArchived, _SimUnchanging {}
#endif
