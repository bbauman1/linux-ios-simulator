import CoreFoundation
import ActivityKit
import AdSupport
import AppTrackingTransparency
import CoreBluetooth
import CoreTelephony
import MetricKit
import WatchConnectivity

struct Delivery: ActivityAttributes {
    struct ContentState: Codable, Hashable, Sendable { var stops: Int }
    var order: String
}
final class Central: NSObject, CBCentralManagerDelegate, CBPeripheralManagerDelegate, @unchecked Sendable {
    let seen = DispatchSemaphore(value: 0)
    var states: [CBManagerState] = []
    func centralManagerDidUpdateState(_ central: CBCentralManager) { states.append(central.state); seen.signal() }
    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) { states.append(peripheral.state); seen.signal() }
}
final class Watch: NSObject, WCSessionDelegate, @unchecked Sendable {
    let seen = DispatchSemaphore(value: 0)
    var problems: [WCError.Code?] = []
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?) { seen.signal() }
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) {}
    func session(_ session: WCSession, didFinish userInfoTransfer: WCSessionUserInfoTransfer, error: (any Error)?) { problems.append((error as? WCError)?.code); seen.signal() }
}

final class Heard { nonisolated(unsafe) var names: [String] = [] }
@main struct Tests {
    static func wait(_ semaphore: DispatchSemaphore, _ what: String) { check(semaphore.wait(timeout: .now() + 5) == .success, what) }

    static func main() async throws {
        UserDefaults.standard.removeObject(forKey: "simulator.ATTrackingAsked")
        same(ATTrackingManager.trackingAuthorizationStatus, .notDetermined, "not asked")
        let answer = await ATTrackingManager.requestTrackingAuthorization()
        same(answer, .authorized, "allowed"); same(ATTrackingManager.trackingAuthorizationStatus, .authorized, "kept")
        UserDefaults.standard.removeObject(forKey: "simulator.ATTrackingAsked")
        same(ASIdentifierManager.shared().advertisingIdentifier.uuidString, "00000000-0000-0000-0000-000000000000", "no identifier")
        check(CTTelephonyNetworkInfo().serviceCurrentRadioAccessTechnology == nil, "no SIM card")
        same(MXMetricManager.shared.pastPayloads.count, 0, "no reports")
        same(CrashDiagnostic.TerminationCategory.watchdog.rawValue, "watchdog", "a crash's kind"); same([MetricReport.IntervalEntry]().fullDayEntry.values.count, 0, "nothing in a day")

        same(CBUUID(string: "180d").uuidString, "180D", "short"); same(CBUUID(string: "180D"), CBUUID(string: "0000180D-0000-1000-8000-00805F9B34FB"), "short and long")
        same(Set([CBUUID(string: "180D"), CBUUID(string: "0000180d-0000-1000-8000-00805f9b34fb")]).count, 1, "hash"); check(CBUUID(string: "180D") != CBUUID(string: "180F"), "others")
        let id = UUID(); same(CBUUID(nsuuid: id).uuidString, id.uuidString, "from a UUID")
        let central = Central(), queue = DispatchQueue(label: "bluetooth")
        let manager = CBCentralManager(delegate: central, queue: queue), peripheral = CBPeripheralManager(delegate: central, queue: queue)
        wait(central.seen, "central"); wait(central.seen, "peripheral")
        same(queue.sync { central.states }, [.unsupported, .unsupported], "no Bluetooth"); check(!manager.isScanning && !peripheral.isAdvertising, "idle")

        let watch = Watch(), session = WCSession.default
        session.delegate = watch
        do { try session.updateApplicationContext([:]); check(false, "sent") } catch { same((error as? WCError)?.code, .sessionNotActivated, "before activation") }
        session.activate(); wait(watch.seen, "activated")
        same(session.activationState, .activated, "state"); check(!session.isPaired && !session.isReachable, "no watch")
        session.transferUserInfo(["a": 1]); wait(watch.seen, "transfer"); same(watch.problems, [.deviceNotPaired], "not paired")

        let start = ActivityContent(state: Delivery.ContentState(stops: 3), staleDate: nil)
        let activity = try Activity.request(attributes: Delivery(order: "7"), content: start)
        same(Activity<Delivery>.activities.map(\.id), [activity.id], "listed"); same(activity.activityState, .active, "active")
        let states = Task { var all: [ActivityState] = []; for await state in activity.activityStateUpdates { all.append(state) }; return all }
        let contents = Task { var all: [Int] = []; for await content in activity.contentUpdates { all.append(content.state.stops) }; return all }
        try await Task.sleep(for: .milliseconds(100))
        await activity.update(ActivityContent(state: .init(stops: 2), staleDate: Date(timeIntervalSinceNow: -1)))
        same(activity.content.state.stops, 2, "changed"); same(activity.activityState, .stale, "old")
        await activity.end(ActivityContent(state: .init(stops: 0), staleDate: nil), dismissalPolicy: .immediate)
        same(Activity<Delivery>.activities.count, 0, "gone")
        let later = try Activity.request(attributes: Delivery(order: "8"), content: start, pushType: nil, style: .standard, alertConfiguration: AlertConfiguration(title: "Soon", body: "On its way", sound: .default), start: Date(timeIntervalSinceNow: 0.3))
        same(later.activityState, .pending, "waits for its start")
        try await Task.sleep(for: .seconds(0.6)); same(later.activityState, .active, "started")
        await later.end(nil, dismissalPolicy: .immediate)
        same(await states.value, [.active, .ended, .dismissed], "states"); same(await contents.value, [3, 2, 0], "contents")
        await activity.update(start); same(activity.content.state.stops, 0, "too late")
        let endless = Task { for await _ in activity.contentUpdates {} }
        try await Task.sleep(for: .milliseconds(100)); endless.cancel(); await endless.value
        do { _ = try Activity.request(attributes: Delivery(order: String(repeating: "x", count: 5000)), content: start); check(false, "large") }
        catch { check((error as? ActivityAuthorizationError) == .attributesTooLarge, "too large") }
        // Darwin notifications carry their name only, and arrive on the main run loop.
        let heard = Heard(), center = CFNotificationCenterGetDarwinNotifyCenter()
        let me = Unmanaged.passUnretained(heard).toOpaque()
        CFNotificationCenterAddObserver(center, me, { _, observer, name, object, info in
            Unmanaged<Heard>.fromOpaque(observer!).takeUnretainedValue().names.append("\(name!.rawValue) \(object == nil && info == nil)")
        }, "test.changed" as NSString, nil, .deliverImmediately)
        CFNotificationCenterPostNotification(center, CFNotificationName("test.other" as NSString), nil, nil, true)
        CFNotificationCenterPostNotification(center, CFNotificationName("test.changed" as NSString), me, ["a": 1] as NSDictionary, true)
        same(heard.names, [], "later")
        try await Task.sleep(for: .milliseconds(50)); same(heard.names, ["test.changed true"], "Darwin notification")
        CFNotificationCenterRemoveEveryObserver(center, me)
        CFNotificationCenterPostNotification(center, CFNotificationName("test.changed" as NSString), nil, nil, true)
        try await Task.sleep(for: .milliseconds(50)); same(heard.names.count, 1, "removed")
        finish("Small modules")
    }
}
