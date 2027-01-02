import ARKit
import AccessorySetupKit
import AlarmKit
import CarPlay
import ClassKit
import CoreLocation
import CoreNFC
import CryptoTokenKit
import DeviceActivity
import ExternalAccessory
import FamilyControls
import FileProvider
import GroupActivities
import HomeKit
import ImagePlayground
import ManagedSettings
import MediaAccessibility
import Messages
import ModelIO
import NearbyInteraction
import NetworkExtension
import PHASE
import PushToTalk
import ReplayKit
import RoomPlan
import SafetyKit
import SensitiveContentAnalysis
import SensorKit
import SharedWithYou
import ShazamKit
import Social
import SoundAnalysis
import ThreadNetwork
import UIKit
import WeatherKit
import WorkoutKit

// What an app hears from frameworks that need a sensor, a service or another device: that it is not available, and soon enough for the app to go on.
final class Listener: NSObject, NFCNDEFReaderSessionDelegate, ARSessionDelegate, NISessionDelegate, HMHomeManagerDelegate, SHSessionDelegate {
  var log: [String] = []
  func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: any Error) { log.append("nfc \((error as? NFCReaderError)?.code == .readerErrorUnsupportedFeature)") }
  func session(_ session: ARSession, didFailWithError error: any Error) { log.append("ar \((error as? ARError)?.code == .unsupportedConfiguration)") }
  func session(_ session: NISession, didInvalidateWith error: any Error) { log.append("near \((error as? NIError)?.code == .unsupportedPlatform)") }
  func homeManagerDidUpdateHomes(_ manager: HMHomeManager) { log.append("homes \(manager.homes.count)") }
  func session(_ session: SHSession, didNotFindMatchFor signature: SHSignature, error: (any Error)?) { log.append("song \(error != nil)") }
}
struct Together: GroupActivity { static let activityIdentifier = "a.b"; var metadata: GroupActivityMetadata { var it = GroupActivityMetadata(); it.title = "Film"; it.type = .watchTogether; return it } }
final class Box: @unchecked Sendable { var log: [String] = [] }
@MainActor func run(_ seconds: Double = 0.1) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
func fails<T>(_ what: String, _ work: () async throws -> T) async { do { _ = try await work(); check(false, "\(what) should fail") } catch { check(true, what) } }

@main struct ServicesOnUIKitTests {
  @MainActor static func main() async {
    let ear = Listener(), box = Box()
    // sensors
    check(!NFCNDEFReaderSession.readingAvailable && !ARWorldTrackingConfiguration.isSupported && !NISession.isSupported && !RoomCaptureSession.isSupported && !SACrashDetectionManager.isAvailable, "not here")
    let nfc = NFCNDEFReaderSession(delegate: ear, queue: nil, invalidateAfterFirstRead: true); nfc.alertMessage = "Hold near"; nfc.begin(); let ar = ARSession(); ar.delegate = ear; ar.run(ARWorldTrackingConfiguration()); let near = NISession(); near.delegate = ear; near.run(NIConfiguration())
    let song = SHSession(); song.delegate = ear; song.match(SHSignature())
    // homes are kept while the app runs
    let homes = HMHomeManager(); homes.delegate = ear; try? await Task.sleep(nanoseconds: 100_000_000)
    same(ear.log.sorted(), ["ar true", "homes 0", "near true", "nfc true", "song true"], "each says so"); check(homes.authorizationStatus.contains(.authorized), "allowed")
    homes.addHome(withName: "Flat") { home, error in box.log.append("\(home?.name ?? "") \(error == nil)"); home?.addRoom(withName: "Kitchen") { room, _ in box.log.append(room?.name ?? "") } }; same(box.log, ["Flat true", "Kitchen"], "a home and a room"); same(homes.primaryHome?.rooms.map(\.name), ["Kitchen"], "kept"); box.log = []
    // services
    await fails("weather") { try await WeatherService.shared.weather(for: CLLocation(latitude: 1, longitude: 2)) }
    await fails("a child's device") { try await AuthorizationCenter.shared.requestAuthorization(for: .child) }; do { try await AuthorizationCenter.shared.requestAuthorization(for: .individual); same(AuthorizationCenter.shared.authorizationStatus, .approved, "screen time") } catch { check(false, "screen time: \(error)") }
    await fails("push to talk") { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in RPScreenRecorder.shared().startRecording { if let error = $0 { done.resume(throwing: error) } else { done.resume() } } } }
    await fails("a schedule of five minutes") { try DeviceActivityCenter().startMonitoring(DeviceActivityName("a"), during: DeviceActivitySchedule(intervalStart: DateComponents(hour: 1), intervalEnd: DateComponents(hour: 1, minute: 5), repeats: true), events: [:]) }
    check(!RPScreenRecorder.shared().isAvailable && RPScreenRecorder.shared() === RPScreenRecorder.shared(), "one recorder"); let answer = await Together().prepareForActivation(); check({ if case .activationDisabled = answer { true } else { false } }(), "nobody to share with"); check(!SLComposeViewController.isAvailable(forServiceType: SLServiceTypeTwitter), "no account"); same(SCSensitivityAnalyzer().analysisPolicy, .disabled, "off")
    // VPN settings are kept, a tunnel doesn't start
    let vpn = NEVPNManager.shared(); vpn.loadFromPreferences { box.log.append("load \($0 == nil)") }; vpn.localizedDescription = "Work"; vpn.saveToPreferences { box.log.append("save \($0 == nil)") }; NETunnelProviderManager.loadAllFromPreferences { all, error in box.log.append("\(all?.count ?? -1) \(error == nil)") }; try? await Task.sleep(nanoseconds: 200_000_000); same(box.log, ["load true", "save false", "0 true"], "settings without a protocol are not kept"); box.log = []
    NEHotspotNetwork.fetchCurrent { box.log.append("\($0 == nil)") }; same(box.log, ["true"], "no Wi-Fi name"); same(EAAccessoryManager.shared().connectedAccessories.count, 0, "nothing plugged in"); check(TKSmartCardSlotManager.default == nil, "no card reader")
    let kit = ASAccessorySession(); box.log = []; kit.activate(on: .global()) { box.log.append("\($0.eventType == .activated)") }; try? await Task.sleep(nanoseconds: 100_000_000); same(box.log, ["true"], "a session for accessories")
    // values that apps keep
    let tag = NFCNDEFPayload(format: .nfcWellKnown, type: Data("U".utf8), identifier: Data(), payload: Data([1])); same(tag.payload, Data([1]), "a payload"); let item = CPListItem(text: "Song", detailText: "Artist"); same(item.text, "Song", "a row for a car"); let list = CPListTemplate(title: "Music", sections: [CPListSection(items: [item])]); same(list.title, "Music", "a list for a car")
    let message = MSMessage(); message.url = URL(string: "a:b"); same(message.url?.absoluteString, "a:b", "a message"); let settings = ManagedSettingsStore(); settings.shield.applications = nil; check(settings.shield.applications == nil, "a shield"); same(MACaptionAppearanceGetRelativeCharacterSize(.user, nil), 1, "captions of the usual size")
    let invite = GroupActivitySharingController(preparationHandler: { Together() }), page: UIViewController = invite; page.loadViewIfNeeded()
    let asked = Task { await invite.result }; try? await Task.sleep(nanoseconds: 20_000_000); page.viewDidDisappear(false); let ended = await asked.value; check(ended == .cancelled, "nobody was invited")
    check(!GroupStateObserver().isEligibleForGroupSession && GroupSession<Together>.State.joined != .waiting, "on no call")
    let anchor = ARAnchor(name: "here", transform: matrix_identity_float4x4); same(anchor.name, "here", "an anchor"); let film = Together().metadata; same(film.title, "Film", "an activity")
    // Generic at Apple, and asked for with a protocol
    let light = HMCharacteristicWriteAction(characteristic: HMCharacteristic(), targetValue: 3 as NSNumber), action: HMAction = light
    same((action as? HMCharacteristicWriteAction<NSNumber>)?.targetValue, 3, "the value to write"); same(action as? HMCharacteristicWriteAction<NSCopying> == nil, true, "another type")
    finish("Services on UIKit")
  }
}
