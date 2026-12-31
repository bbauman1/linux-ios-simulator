import CoreGraphics
import CoreMedia
import Foundation

// Recording movies from the camera. Without one, a recording ends at once with an error, as on a phone whose session doesn't run.
// With the stand-in camera (Camera.swift), ffmpeg writes the movie when the recording stops: what the film showed in that time.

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
  open var outputFileURL: URL? { tape?.file }
  open var isRecording: Bool { tape != nil }
  private var tape: (file: URL, delegate: any AVCaptureFileOutputRecordingDelegate, began: Double, view: Film.View, listens: Bool)?
  private var ending: DispatchWorkItem?
  open var isRecordingPaused: Bool { false }
  open var recordedDuration: CMTime { tape.map { CMTime(seconds: Film.seconds - $0.began, preferredTimescale: 600) } ?? .zero }
  open var recordedFileSize: Int64 { 0 }
  open var maxRecordedDuration = CMTime.invalid, maxRecordedFileSize: Int64 = 0, minFreeDiskSpaceLimit: Int64 = 0
  open func startRecording(to file: URL, recordingDelegate delegate: any AVCaptureFileOutputRecordingDelegate) {
    nonisolated(unsafe) let delegate = delegate
    if let session, session.isRunning, let made, tape == nil, Film.shared != nil {
      tape = (file, delegate, Film.seconds, session.view(made), session.listens)
      DispatchQueue.main.async { delegate.fileOutput(self, didStartRecordingTo: file, from: self.connections) }
      if maxRecordedDuration.isNumeric, maxRecordedDuration.seconds > 0 {
        let end = DispatchWorkItem { [weak self] in self?.end(AVError(.maximumDurationReached)) }
        ending = end; DispatchQueue.main.asyncAfter(deadline: .now() + maxRecordedDuration.seconds, execute: end)
      }
      return
    }
    DispatchQueue.main.async { delegate.fileOutput(self, didFinishRecordingTo: file, from: self.connections, error: AVError(.sessionNotRunning)) }
  }
  open func stopRecording() { end(nil) }
  private func end(_ why: AVError?) {
    ending?.cancel(); ending = nil
    guard let tape, let film = Film.shared else { return }
    self.tape = nil
    let length = max(0.1, Film.seconds - tape.began), sent = _Sent((tape, connections))
    DispatchQueue.global(qos: .userInitiated).async {
      let (tape, connections) = sent.value
      let ear = ProcessInfo.processInfo.environment["SIM_MICROPHONE"].flatMap { FileManager.default.fileExists(atPath: $0) ? URL(fileURLWithPath: $0) : nil }
      // As on a phone, the frames stay the way the sensor lies, and the track says how to turn them.
      let turn = tape.view.angle, raw = turn == 0 ? tape.file : FileManager.default.temporaryDirectory.appendingPathComponent("lying-\(UUID().uuidString).mov")
      var lying = tape.view; lying.angle = 0; lying.mirrored = false
      var a = ["-v", "error", "-nostdin", "-y"] + (film.isStill ? ["-loop", "1", "-framerate", "30"] : ["-stream_loop", "-1", "-ss", String(Film.place(tape.began))]) + Media.source(film.url)
      if tape.listens { a += ear.map { ["-stream_loop", "-1"] + Media.source($0) } ?? ["-f", "lavfi", "-i", "anullsrc=r=44100:cl=mono"] }
      a += ["-map", "0:v:0"] + (tape.listens ? ["-map", "1:a:0", "-c:a", "aac"] : []) + ["-t", String(length), "-vf", "fps=30," + lying.filter + (tape.view.mirrored ? turn % 180 == 0 ? ",hflip" : ",vflip" : ""), "-c:v", "libx264", "-preset", "ultrafast", "-pix_fmt", "yuv420p"] + VideoColors.hd.arguments + ["-movflags", "+faststart", "-f", tape.file.pathExtension.lowercased() == "mp4" ? "mp4" : "mov", "file:" + raw.path]
      var done = false
      if let (p, out) = Media.start("ffmpeg", a) { _ = out.readDataToEndOfFile(); p.finish(); done = p.terminationStatus == 0 }
      if turn != 0 {
        if done, let (p, out) = Media.start("ffmpeg", ["-v", "error", "-nostdin", "-y", "-display_rotation:v:0", String(-turn), "-i", "file:" + raw.path, "-map", "0", "-c", "copy", "-movflags", "+faststart", "-f", tape.file.pathExtension.lowercased() == "mp4" ? "mp4" : "mov", "file:" + tape.file.path]) { _ = out.readDataToEndOfFile(); p.finish(); done = p.terminationStatus == 0 }
        try? FileManager.default.removeItem(at: raw)
      }
      let error: AVError? = done ? why : AVError(.unknown)
      DispatchQueue.main.async { tape.delegate.fileOutput(self, didFinishRecordingTo: tape.file, from: connections, error: error) }
    }
  }
  open func pauseRecording() {}
  open func resumeRecording() {}
}
open class AVCaptureMovieFileOutput: AVCaptureFileOutput, @unchecked Sendable {
  open var movieFragmentInterval = CMTime(value: 10, timescale: 1), metadata: [AVMetadataItem]?
  open var availableVideoCodecTypes: [AVVideoCodecType] { made == nil ? [] : [.h264, .hevc] }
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
extension AVCaptureSession {
  /// Nothing interrupts the stand-in camera, so no notification has one of these.
  public enum InterruptionReason: Int, Sendable {
    case videoDeviceNotAvailableInBackground = 1, audioDeviceInUseByAnotherClient, videoDeviceInUseByAnotherClient, videoDeviceNotAvailableWithMultipleForegroundApps
    case videoDeviceNotAvailableDueToSystemPressure, sensitiveContentMitigationActivated
  }
}
public let AVCaptureSessionInterruptionReasonKey = "AVCaptureSessionInterruptionReasonKey", AVCaptureSessionErrorKey = "AVCaptureSessionErrorKey"
public let AVCaptureSessionInterruptionSystemPressureStateKey = "AVCaptureSessionInterruptionSystemPressureStateKey"
extension AVCaptureVideoDataOutput {
  /// The size of the frames that arrive. nil without a camera.
  public func recommendedVideoSettings(forVideoCodecType codec: AVVideoCodecType, assetWriterOutputFileType: AVFileType) -> [String: Any]? {
    guard let session, let made, Film.shared != nil else { return nil }
    let (width, height) = session.view(made).size
    return [AVVideoCodecKey: codec, AVVideoWidthKey: NSNumber(value: width), AVVideoHeightKey: NSNumber(value: height)]
  }
  public func recommendedVideoSettingsForAssetWriter(writingTo type: AVFileType) -> [String: Any]? { recommendedVideoSettings(forVideoCodecType: .h264, assetWriterOutputFileType: type) }
}
