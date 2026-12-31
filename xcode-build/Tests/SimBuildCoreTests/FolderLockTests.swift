import Foundation
import Synchronization
import Testing
@testable import SimBuildCore

@Suite struct FolderLockTests {
    @Test func secondBuildWaitsForTheFirst() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("lock-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let first = try FolderLock(folder), order = Mutex<[String]>([])
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            Thread.detachNewThread {
                let second = try? FolderLock(folder) { order.withLock { $0.append("waits") } }
                order.withLock { $0.append("builds") }
                second?.release()
                done.resume()
            }
            while order.withLock({ $0.isEmpty }) { usleep(1000) }
            usleep(50_000)
            order.withLock { $0.append("first is done") }
            first.release()
        }
        #expect(order.withLock { $0 } == ["waits", "first is done", "builds"])
        // Nobody is left to wait for.
        var waited = false
        try FolderLock(folder) { waited = true }.release()
        #expect(!waited)
    }
}
