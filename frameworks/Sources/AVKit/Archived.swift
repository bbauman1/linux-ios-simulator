// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension AVInterstitialTimeRange: _SimArchived, _SimCopied {}
extension AVPlaybackUserInterfaceContentArtwork: _SimArchived, _SimCopied {}
extension AVPlaybackUserInterfaceMediaSelectionOption: _SimArchived, _SimCopied {}
extension AVPlaybackUserInterfacePlaybackPosition: _SimArchived, _SimCopied {}
extension AVPlaybackUserInterfaceTimelineSegment: _SimArchived, _SimCopied {}
#endif
