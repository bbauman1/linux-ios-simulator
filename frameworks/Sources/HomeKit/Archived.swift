// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension HMAccessorySetupRequest: _SimCopied {}
extension HMAccessorySetupResult: _SimCopied {}
extension HMCalendarEvent: _SimCopied {}
extension HMCharacteristicThresholdRangeEvent: _SimCopied {}
extension HMDurationEvent: _SimCopied {}
extension HMLocationEvent: _SimCopied {}
extension HMPresenceEvent: _SimCopied {}
extension HMSignificantTimeEvent: _SimCopied {}
#endif
