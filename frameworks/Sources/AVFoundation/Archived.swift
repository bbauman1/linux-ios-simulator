// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension AVAssetDownloadContentConfiguration: _SimCopied {}
extension AVAssetDownloadStorageManagementPolicy: _SimCopied {}
extension AVAssetTrack: _SimUnchanging {}
extension AVAssetTrackGroup: _SimUnchanging {}
extension AVAssetVariantQualifier: _SimCopied {}
extension AVCaption: _SimArchived, _SimCopied {}
extension AVCaption.Ruby: _SimArchived, _SimCopied {}
extension AVCaptionRegion: _SimArchived, _SimCopied {}
extension AVCaptionRenderer.Scene: _SimCopied {}
extension AVCapturePhotoSettings: _SimCopied {}
extension AVCaptureTimecode.Source: _SimCopied {}
extension AVCompositionTrackFormatDescriptionReplacement: _SimArchived {}
extension AVCustomMediaSelectionScheme: _SimCopied {}
extension AVDateRangeMetadataGroup: _SimUnchanging {}
extension AVMediaPresentationSelector: _SimCopied {}
extension AVMediaPresentationSetting: _SimCopied {}
extension AVMediaSelection: _SimUnchanging {}
extension AVMediaSelectionGroup: _SimUnchanging {}
extension AVMediaSelectionOption: _SimUnchanging {}
extension AVMetadataBodyObject: _SimUnchanging {}
extension AVMetadataCatHeadObject: _SimUnchanging {}
extension AVMetadataCinematicVideoMetadataObject: _SimUnchanging {}
extension AVMetadataDogHeadObject: _SimUnchanging {}
extension AVMetadataFaceObject: _SimUnchanging {}
extension AVMetadataFocusTrackedObject: _SimUnchanging {}
extension AVMetadataItem: _SimCopied {}
extension AVMetadataSalientObject: _SimUnchanging {}
extension AVMetricEvent: _SimArchived {}
extension AVMetricMediaRendition: _SimArchived {}
extension AVPlayerInterstitialEvent: _SimCopied {}
extension AVPlayerItemAccessLog: _SimUnchanging {}
extension AVPlayerItemAccessLogEvent: _SimUnchanging {}
extension AVPlayerItemErrorLog: _SimUnchanging {}
extension AVPlayerItemErrorLogEvent: _SimUnchanging {}
extension AVTextStyleRule: _SimCopied {}
extension AVTimedMetadataGroup: _SimUnchanging {}
extension AVVideoCompositionInstruction: _SimArchived {}
extension AVVideoCompositionLayerInstruction: _SimArchived {}
extension AVVideoOutputSpecification: _SimCopied {}
#endif
