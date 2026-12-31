// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import CoreMedia
import AVFoundation
import Foundation
import FoundationAdditions

extension AnalyzerInput {
  public var bufferDuration: CMTime { .invalid }
  public var bufferFormat: AVAudioFormat { _missing() }
}
extension SFSpeechRecognitionRequest {
  public var interactionIdentifier: String? { get { _simKept(self, "interactionIdentifier") ?? nil } set { _simKeep(self, "interactionIdentifier", newValue) } }
  public var customizedLanguageModel: SFSpeechLanguageModel.Configuration? { get { _simKept(self, "customizedLanguageModel") ?? nil } set { _simKeep(self, "customizedLanguageModel", newValue) } }
}
extension SFSpeechRecognitionResult {
  public var speechRecognitionMetadata: SFSpeechRecognitionMetadata? { get { _simKept(self, "speechRecognitionMetadata") ?? nil } set { _simKeep(self, "speechRecognitionMetadata", newValue) } }
}
extension SFTranscription {
  public var averagePauseDuration: TimeInterval { get { _simKept(self, "averagePauseDuration") ?? 0 } set { _simKeep(self, "averagePauseDuration", newValue) } }
  public var speakingRate: Double { get { _simKept(self, "speakingRate") ?? 0 } set { _simKeep(self, "speakingRate", newValue) } }
}
extension SFTranscriptionSegment {
  public var voiceAnalytics: SFVoiceAnalytics? { get { _simKept(self, "voiceAnalytics") ?? nil } set { _simKeep(self, "voiceAnalytics", newValue) } }
}
