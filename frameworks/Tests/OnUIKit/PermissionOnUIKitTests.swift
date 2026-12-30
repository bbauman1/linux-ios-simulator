import AVFoundation
import Foundation
import MediaPlayer
import MusicKit
import Photos
import Speech
typealias Asked = @convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void
@_silgen_name("tapsim_on_question") func onQuestion(_ handler: Asked?)
@_silgen_name("tapsim_answer_question") func answerQuestion(_ identifier: UnsafePointer<CChar>, _ allowed: Int32)
nonisolated(unsafe) var questions: [String] = [], isYes: Int32 = 0
@main struct Main {
  @MainActor static func main() async throws {
    for key in ["SimulatorPhotosAccess1", "SimulatorPhotosAccess2", "simulator.AVCameraAccess", "simulator.AVMicrophoneAccess", "simulator.SpeechAsked", "simulator.SpeechRefused", "simulator.MusicAccess"] { UserDefaults.standard.removeObject(forKey: key) }
    for name in ["SIM_PHOTOS_ACCESS", "SIM_CAMERA", "SIM_MICROPHONE", "SIM_SPEECH", "SIM_MUSIC"] { unsetenv(name) }
    onQuestion { id, title, _, _, _ in questions.append(String(cString: id)); answerQuestion(id, isYes) }
    same(await PHPhotoLibrary.requestAuthorization(for: .addOnly), .denied, "adding pictures refused"); same(PHPhotoLibrary.authorizationStatus(for: .readWrite), .notDetermined, "reading not asked")
    isYes = 1; same(await PHPhotoLibrary.requestAuthorization(for: .readWrite), .authorized, "reading"); same(PHPhotoLibrary.authorizationStatus(for: .addOnly), .authorized, "who reads may add")
    same(AVCaptureDevice.authorizationStatus(for: .video), .notDetermined, "camera"); same(await AVCaptureDevice.requestAccess(for: .video), true, "camera allowed"); same(AVCaptureDevice.authorizationStatus(for: .video), .authorized, "kept"); same(AVCaptureDevice.default(for: .video) == nil, true, "no camera all the same")
    same(AVAudioApplication.shared.recordPermission, .undetermined, "microphone"); same(await AVAudioApplication.requestRecordPermission(), true, "microphone allowed"); same(AVAudioSession.sharedInstance().recordPermission, .granted, "kept too")
    isYes = 0; let speech = await withCheckedContinuation { done in SFSpeechRecognizer.requestAuthorization { done.resume(returning: $0) } }; same(speech, .denied, "speech refused"); same(SFSpeechRecognizer.authorizationStatus(), .denied, "kept")
    same(MPMediaLibrary.authorizationStatus(), .notDetermined, "music"); check(MPMediaQuery.songs().items == nil, "no songs yet"); isYes = 1; same(await MusicAuthorization.request(), .authorized, "music allowed")
    same(await MPMediaLibrary.requestAuthorization(), .authorized, "for both"); same(MPMediaQuery.songs().items?.count, 0, "an empty library"); same(try await MusicSubscription.current.canPlayCatalogContent, false, "no subscription")
    same(questions, ["photos-adding", "photos", "camera", "microphone", "speech", "music"], "each asked once")
    finish("PermissionOnUIKit")
  }
}
