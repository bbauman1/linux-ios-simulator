// Members that Swift has in extensions of a protocol, where a composition gives its own kind of tracks.
import CoreMedia
import Foundation

extension AVAsset {
  @objc(tracks) public var _objc_tracks: [AVAssetTrack] { _tracks }
  @objc(tracksWithMediaType:) public func _objc_tracks(type t: AVMediaType) -> [AVAssetTrack] { _tracks.filter { $0.mediaType == t } }
  @objc(tracksWithMediaCharacteristic:) public func _objc_tracks(characteristic c: AVMediaCharacteristic) -> [AVAssetTrack] { _tracks.filter { $0.hasMediaCharacteristic(c) } }
  @objc(trackWithTrackID:) public func _objc_track(id: CMPersistentTrackID) -> AVAssetTrack? { _tracks.first { $0.trackID == id } }
}
extension NSValue {
  @objc(valueWithCMTime:) public class func _objc_make(time t: CMTime) -> NSValue { NSValue(time: t) }
  @objc(valueWithCMTimeRange:) public class func _objc_make(range r: CMTimeRange) -> NSValue { NSValue(timeRange: r) }
  @objc(CMTimeValue) public var _objc_time: CMTime { timeValue }
  @objc(CMTimeRangeValue) public var _objc_range: CMTimeRange { timeRangeValue }
}
extension AVMetadataItem {
  @objc(metadataItemsFromArray:withKey:keySpace:) public class func _objc_items(_ items: [AVMetadataItem], _ key: Any?, _ space: AVMetadataKeySpace?) -> [AVMetadataItem] { metadataItems(from: items, withKey: key, keySpace: space) }
}
extension AVCaptureDevice {
  @objc(defaultDeviceWithDeviceType:mediaType:position:) public class func _objc_default(_ d: AVCaptureDevice.DeviceType, _ t: AVMediaType?, _ p: AVCaptureDevice.Position) -> AVCaptureDevice? { self.default(d, for: t, position: p) }
}
extension AVCapturePhotoOutput {
  @objc(supportedFlashModes) public var _objc_flashModes: [NSNumber] { __supportedFlashModes }
}
extension AVAssetTrack {
  @objc(segments) public var _objc_segments: [AVAssetTrackSegment] { (self as? AVCompositionTrack)?.parts ?? segments }
}
extension AVCaptureDeviceInput {
  @objc(portsWithMediaType:sourceDeviceType:sourceDevicePosition:) public func _objc_ports(_ t: AVMediaType?, _ d: AVCaptureDevice.DeviceType?, _ p: AVCaptureDevice.Position) -> [AVCaptureInput.Port] { ports(for: t, sourceDeviceType: d, sourceDevicePosition: p) }
}
// The forms without a block, which Swift can't call anymore
extension AVPlayerItem {
  @objc(seekToTime:) public func _objc_seek(_ t: CMTime) { seek(to: t, completionHandler: nil) }
  @objc(seekToTime:toleranceBefore:toleranceAfter:) public func _objc_seek(_ t: CMTime, _ b: CMTime, _ a: CMTime) { seek(to: t, toleranceBefore: b, toleranceAfter: a, completionHandler: nil) }
}
extension AVMutableCompositionTrack {
  @objc(setSegments:) public func _objc_set(segments s: [AVCompositionTrackSegment]?) { segments = s }
}
extension AVAudioEngine {
  @objc(renderOffline:toBuffer:error:) public func _objc_render(_ frames: AVAudioFrameCount, _ b: AVAudioPCMBuffer, _ error: NSErrorPointer) -> AVAudioEngineManualRenderingStatus {
    do { return try renderOffline(frames, to: b) } catch let e { error?.pointee = e as NSError; return .error }
  }
}
extension AVCaptureVideoDataOutput {
  @objc public var availableVideoCVPixelFormatTypes: [NSNumber] { availableVideoPixelFormatTypes.map { NSNumber(value: $0) } }
}
// Objective-C has these as strings, so they turn into NSString and CFString with `as`.
extension AVMediaType: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVFileType: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVLayerVideoGravity: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVMetadataKeySpace: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVMetadataKey: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVMetadataIdentifier: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVMediaCharacteristic: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVCaptureReactionType: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVVideoCodecType: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVAudioTimePitchAlgorithm: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVMetadataExtraAttributeKey: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVMetadataFormat: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVOutputSettingsPreset: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVCaptionSettingsKey: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVFileTypeProfile: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVVideoApertureMode: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVPlayerIntegratedTimelineSnapshotsOutOfSyncReason: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVAssetPlaybackConfigurationOption: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVVideoRange: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVAssetDownloadedAssetEvictionPriority: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVContentKeySystem: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVContentKeySessionServerPlaybackContextOption: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVCaptureDeviceExposureSignal: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVCaptureSceneMonitoringStatus: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVSpatialCaptureDiscomfortReason: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
extension AVCaptureAncillaryDataUserKey: _SwiftNewtypeWrapper, _ObjectiveCBridgeable {}
