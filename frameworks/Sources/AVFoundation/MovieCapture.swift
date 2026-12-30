import CoreGraphics
import CoreMedia
import Foundation

// Recording movies from the camera. There is none, so a recording ends at once with an error, as on a phone whose session doesn't run.

public protocol AVCaptureFileOutputRecordingDelegate: NSObjectProtocol {
  func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection])
  func fileOutput(_ output: AVCaptureFileOutput, didPauseRecordingTo fileURL: URL, from connections: [AVCaptureConnection])
  func fileOutput(_ output: AVCaptureFileOutput, didResumeRecordingTo fileURL: URL, from connections: [AVCaptureConnection])
  func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: (any Error)?)
}
extension AVCaptureFileOutputRecordingDelegate {
  public func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {}
  public func fileOutput(_ output: AVCaptureFileOutput, didPauseRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {}
  public func fileOutput(_ output: AVCaptureFileOutput, didResumeRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {}
}
open class AVCaptureFileOutput: AVCaptureOutput, @unchecked Sendable {
  open var outputFileURL: URL? { nil }
  open var isRecording: Bool { false }
  open var isRecordingPaused: Bool { false }
  open var recordedDuration: CMTime { .zero }
  open var recordedFileSize: Int64 { 0 }
  open var maxRecordedDuration = CMTime.invalid, maxRecordedFileSize: Int64 = 0, minFreeDiskSpaceLimit: Int64 = 0
  open func startRecording(to file: URL, recordingDelegate delegate: any AVCaptureFileOutputRecordingDelegate) {
    nonisolated(unsafe) let delegate = delegate
    DispatchQueue.main.async { delegate.fileOutput(self, didFinishRecordingTo: file, from: self.connections, error: AVError(.sessionNotRunning)) }
  }
  open func stopRecording() {}
  open func pauseRecording() {}
  open func resumeRecording() {}
}
open class AVCaptureMovieFileOutput: AVCaptureFileOutput, @unchecked Sendable {
  open var movieFragmentInterval = CMTime(value: 10, timescale: 1), metadata: [AVMetadataItem]?
  open var availableVideoCodecTypes: [AVVideoCodecType] { [] }
  open func outputSettings(for connection: AVCaptureConnection) -> [String: Any] { [:] }
  open func setOutputSettings(_ settings: [String: Any]?, for connection: AVCaptureConnection) {}
}
extension AVCaptureDevice {
  /// The zoom factors at which a camera with several lenses changes between them. None here.
  public var virtualDeviceSwitchOverVideoZoomFactors: [NSNumber] { [] }
  public var constituentDevices: [AVCaptureDevice] { [] }
  public var isVirtualDevice: Bool { false }
}
extension AVCapturePhotoOutput {
  public var isLivePhotoCaptureSupported: Bool { false }
  /// Can't be turned on without a camera.
  public var isLivePhotoCaptureEnabled: Bool { get { false } set {} }
}
