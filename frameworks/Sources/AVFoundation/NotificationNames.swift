import Foundation
import CoreGraphics
import CoreMedia

// The names under which the notifications had their place in NSNotification.Name.
extension NSNotification.Name {
  public static let AVCaptureSessionRuntimeError = Self("AVCaptureSessionRuntimeErrorNotification")
  public static let AVCaptureSessionDidStartRunning = Self("AVCaptureSessionDidStartRunningNotification")
  public static let AVCaptureSessionDidStopRunning = Self("AVCaptureSessionDidStopRunningNotification")
  public static let AVCaptureSessionWasInterrupted = Self("AVCaptureSessionWasInterruptedNotification")
  public static let AVCaptureSessionInterruptionEnded = Self("AVCaptureSessionInterruptionEndedNotification")
  public static let AVCaptureDeviceWasConnected = Self("AVCaptureDeviceWasConnectedNotification")
  public static let AVCaptureDeviceWasDisconnected = Self("AVCaptureDeviceWasDisconnectedNotification")
  public static let AVCaptureDeviceSubjectAreaDidChange = Self("AVCaptureDeviceSubjectAreaDidChangeNotification")
  public static let AVCaptureInputPortFormatDescriptionDidChange = Self("AVCaptureInputPortFormatDescriptionDidChangeNotification")
  public static let AVSampleBufferDisplayLayerFailedToDecode = Self("AVSampleBufferDisplayLayerFailedToDecodeNotification")
  public static let AVSampleBufferDisplayLayerRequiresFlushToResumeDecodingDidChange = Self("AVSampleBufferDisplayLayerRequiresFlushToResumeDecodingDidChangeNotification")
  public static let AVSampleBufferDisplayLayerReadyForDisplayDidChange = Self("AVSampleBufferDisplayLayerReadyForDisplayDidChangeNotification")
}

public typealias AVAudioPlayerNodeCompletionHandler = (AVAudioPlayerNodeCompletionCallbackType) -> Void
extension AVSpeechSynthesizer { public typealias MarkerCallback = ([AVSpeechSynthesisMarker]) -> Void }
