// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import CoreVideo
import CoreGraphics
import CoreAudioTypes
import Foundation
import CoreFoundation
import FoundationAdditions

extension CMSampleBuffer {
  public var sampleAttachments: CMSampleBuffer.SampleAttachmentsArray { get { _simKept(self, "sampleAttachments") ?? _missing() } set { _simKeep(self, "sampleAttachments", newValue) } }
  public var contentType: CMSampleBuffer.ContentType { get { _simKept(self, "contentType") ?? .dataBuffer } set { _simKeep(self, "contentType", newValue) } }
}
extension CMFormatDescription {
  public var audioFormatList: [AudioFormatListItem] { get { _simKept(self, "audioFormatList") ?? [] } set { _simKeep(self, "audioFormatList", newValue) } }
  public var frameDuration: CMTime { get { _simKept(self, "frameDuration") ?? .invalid } set { _simKeep(self, "frameDuration", newValue) } }
  public var frameQuanta: UInt32 { get { _simKept(self, "frameQuanta") ?? 0 } set { _simKeep(self, "frameQuanta", newValue) } }
  public var identifiers: [String] { get { _simKept(self, "identifiers") ?? [] } set { _simKeep(self, "identifiers", newValue) } }
  public var mostCompatibleFormat: AudioFormatListItem? { get { _simKept(self, "mostCompatibleFormat") ?? nil } set { _simKeep(self, "mostCompatibleFormat", newValue) } }
  public var richestDecodableFormat: AudioFormatListItem? { get { _simKept(self, "richestDecodableFormat") ?? nil } set { _simKeep(self, "richestDecodableFormat", newValue) } }
  public var timeCodeFlags: CMFormatDescription.TimeCode.Flag { get { _simKept(self, "timeCodeFlags") ?? _missing() } set { _simKeep(self, "timeCodeFlags", newValue) } }
  public var tagCollections: [[CMTag]]? { get { _simKept(self, "tagCollections") ?? nil } set { _simKeep(self, "tagCollections", newValue) } }
}
extension CMFormatDescription.MediaType {
}
extension CMFormatDescription.MediaSubType {
}
extension CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection.Calibration {
}
extension CMReadySampleBuffer {
  public var formatDescription: CMFormatDescription { _missing() }
}
extension CMTaggedDynamicBuffer {
  public var content: CMTaggedDynamicBuffer.Content { _missing() }
}
extension CMTimeMapping {
}
extension CMClock {
  public static var typeID: CFTypeID { _missing() }
  public var implementsPreferredStartTimePattern: Bool { get { _simKept(self, "implementsPreferredStartTimePattern") ?? false } set { _simKeep(self, "implementsPreferredStartTimePattern", newValue) } }
  public static var genlockClock: CMClock? { nil }
  public func anchorTime() throws -> (anchorTime: CMTime, referenceTime: CMTime) { throw _unavailable() }
  public func setAudioDeviceUID(_ a: String?) throws { throw _unavailable() }
  public func mightDrift(relativeTo: CMClock) -> Bool { false }
  public func nextPreferredStartTimePattern() -> CMClock.StartTimePattern? { nil }
}
extension CMTimebase {
  public static var farFuture: CFAbsoluteTime { _missing() }
  public static var veryLongTimeInterval: CFTimeInterval { 0 }
  public static var effectiveRateChanged: NSNotification.Name { Notification.Name("effectiveRateChanged") }
  public static var timeJumped: NSNotification.Name { Notification.Name("timeJumped") }
  public static var typeID: CFTypeID { _missing() }
  public var master: any CMSyncProtocol { get { _simKept(self, "master") ?? _missing() } set { _simKeep(self, "master", newValue) } }
  public func addTimer(_ a: Timer, on: RunLoop) throws { throw _unavailable() }
  public func addTimer<T>(_ a: T) throws { throw _unavailable() }
  public func removeTimer(_ a: Timer) throws { throw _unavailable() }
  public func removeTimer<T>(_ a: T) throws { throw _unavailable() }
  public func setTimerNextFireTime(_ a: Timer, fireTime: CMTime) throws { throw _unavailable() }
  public func setTimerNextFireTime<T>(_ a: T, fireTime: CMTime) throws { throw _unavailable() }
  public func setTimerToFireImmediately(_ a: Timer) throws { throw _unavailable() }
  public func setTimerToFireImmediately<T>(_ a: T) throws { throw _unavailable() }
}
extension CMCameraIntrinsicMatrix {
}
