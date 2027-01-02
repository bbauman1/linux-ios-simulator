// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension CPAlertAction: _SimArchived {}
extension CPAssistantCellConfiguration: _SimArchived {}
extension CPBarButton: _SimArchived {}
extension CPChargingStationConnection: _SimArchived, _SimCopied {}
extension CPGridButton: _SimArchived {}
extension CPImageOverlay: _SimArchived {}
extension CPImageSet: _SimArchived {}
extension CPInformationItem: _SimArchived {}
extension CPLane: _SimArchived, _SimCopied {}
extension CPLaneGuidance: _SimArchived, _SimCopied {}
extension CPListImageRowItemCardElement: _SimArchived {}
extension CPListSection: _SimArchived {}
extension CPListTemplateDetailsHeader: _SimArchived {}
extension CPManeuver: _SimArchived, _SimCopied {}
extension CPMapPanelSection: _SimArchived {}
extension CPMapTemplateWaypoint: _SimArchived {}
extension CPMultiStopCardConfiguration: _SimArchived {}
extension CPNavigationAlert: _SimArchived {}
extension CPNavigationWaypoint: _SimArchived {}
extension CPNowPlayingButton: _SimArchived {}
extension CPNowPlayingMode: _SimArchived {}
extension CPNowPlayingSportsClock: _SimArchived {}
extension CPNowPlayingSportsEventStatus: _SimArchived {}
extension CPNowPlayingSportsTeam: _SimArchived {}
extension CPNowPlayingSportsTeamLogo: _SimArchived {}
extension CPPanel: _SimArchived {}
extension CPPanelButtonConfiguration: _SimArchived {}
extension CPPanelItem: _SimArchived {}
extension CPPlaybackConfiguration: _SimArchived, _SimCopied {}
extension CPPointOfInterest: _SimArchived {}
extension CPRouteChoice: _SimArchived, _SimCopied {}
extension CPRouteDetail: _SimArchived, _SimCopied {}
extension CPRouteSegment: _SimCopied {}
extension CPSportsOverlay: _SimArchived {}
extension CPTemplate: _SimArchived {}
extension CPThumbnailImage: _SimArchived {}
extension CPTravelEstimates: _SimArchived {}
extension CPTrip: _SimArchived {}
extension CPTripPreviewTextConfiguration: _SimArchived {}
extension CPVoiceControlState: _SimArchived {}
#endif
