import CoreFoundation
import Foundation
import IOSurface
import notify

@main struct Main {
  static func main() async throws {
    let s = IOSurface(properties: [.width: 10, .height: 4, .bytesPerElement: 4, .pixelFormat: 0x42475241])!
    same(s.bytesPerRow, 128, "rows"); same(s.allocationSize, 16384, "whole pages"); same(s.pixelFormat, 0x42475241, "its format"); same(s.planeCount, 0, "no planes")
    let before = s.seed; s.lock(options: [], seed: nil); s.baseAddress.storeBytes(of: 7, as: Int32.self); same(s.unlock(options: [], seed: nil), 0, "unlocked"); check(s.seed != before, "written"); check(s.unlock(options: [], seed: nil) != 0, "unlocked twice")
    let seed = s.seed; IOSurfaceLock(s, .readOnly, nil); IOSurfaceUnlock(s, .readOnly, nil); same(s.seed, seed, "only read")
    same(IOSurfaceLookup(s.surfaceID)?.baseAddress.load(as: Int32.self), 7, "found by its number"); s.setAttachment("x", forKey: "k"); same(s.attachment(forKey: "k") as? String, "x", "attached"); s.incrementUseCount(); check(s.isInUse, "used")
    check(IOSurface(properties: [:]) == nil, "nothing to hold"); check(IOSurface(properties: [.width: 10, .height: 4, .bytesPerElement: 4, .bytesPerRow: 20]) == nil, "rows too short")
    let plane = { (w: Int, h: Int, b: Int) -> [String: Int] in ["IOSurfacePlaneWidth": w, "IOSurfacePlaneHeight": h, "IOSurfacePlaneBytesPerElement": b] }
    let v = IOSurface(properties: [.width: 16, .height: 16, .planeInfo: [plane(16, 16, 1), plane(8, 8, 2)]])!
    same(v.planeCount, 2, "two planes"); same(v.widthOfPlane(at: 1), 8, "the second"); same(v.baseAddressOfPlane(at: 1) - v.baseAddress, 2048, "after the first")
    var id: UInt32 = 0; do { let gone = IOSurface(properties: [.allocSize: 100])!; id = gone.surfaceID }; check(IOSurfaceLookup(id) == nil, "gone")

    var one: Int32 = 0, two: Int32 = 0, news: Int32 = 0, state: UInt64 = 0
    same(notify_register_check("org.test", &one), 0, "registered"); notify_check(one, &news); same(news, 1, "the first check"); notify_check(one, &news); same(news, 0, "nothing new")
    let heard = DispatchSemaphore(value: 0); notify_register_dispatch("org.test", &two, .global()) { _ in heard.signal() }
    notify_post("org.test"); same(heard.wait(timeout: .now() + 2), .success, "heard"); notify_check(one, &news); same(news, 1, "something new")
    notify_set_state(one, 42); notify_get_state(two, &state); same(state, 42, "one number for a name")
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFNotificationName(rawValue: "org.test" as NSString), nil, nil, true); try? await Task.sleep(nanoseconds: 50_000_000); same(heard.wait(timeout: .now() + 2), .success, "from Core Foundation"); same(heard.wait(timeout: .now() + 0.1), .timedOut, "each once")
    notify_suspend(two); notify_post("org.test"); same(heard.wait(timeout: .now() + 0.1), .timedOut, "paused"); notify_resume(two); same(heard.wait(timeout: .now() + 2), .success, "told later")
    notify_cancel(two); notify_post("org.test"); same(heard.wait(timeout: .now() + 0.1), .timedOut, "cancelled"); same(notify_is_valid_token(two), false, "gone"); same(notify_cancel(two), UInt32(NOTIFY_STATUS_INVALID_TOKEN), "only once")
    var file: Int32 = 0, three: Int32 = 0; notify_register_file_descriptor("org.file", &file, 0, &three); notify_post("org.file"); var word: Int32 = 0; read(file, &word, 4); same(Int32(bigEndian: word), three, "in a file")
    finish("IOSurface, notify")
  }
}
