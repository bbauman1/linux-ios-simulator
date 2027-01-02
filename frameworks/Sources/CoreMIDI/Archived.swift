// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension MIDICIDeviceInfo: _SimArchived {}
extension MIDICIDiscoveredNode: _SimArchived {}
extension MIDICIProfile: _SimArchived {}
extension MIDICIProfileState: _SimArchived {}
#endif
