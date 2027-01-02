// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension SFAcousticFeature: _SimArchived, _SimCopied {}
extension SFSpeechLanguageModel.Configuration: _SimArchived, _SimCopied {}
extension SFSpeechRecognitionMetadata: _SimArchived, _SimCopied {}
extension SFSpeechRecognitionResult: _SimArchived, _SimCopied {}
extension SFTranscription: _SimArchived, _SimCopied {}
extension SFTranscriptionSegment: _SimArchived, _SimCopied {}
extension SFVoiceAnalytics: _SimArchived, _SimCopied {}
#endif
