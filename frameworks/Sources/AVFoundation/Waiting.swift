import Foundation
import Glibc

extension Process {
  // Waits for the end without running this thread's run loop. Foundation's waitUntilExit() runs it,
  // so on the main thread a page could be laid out again in the middle of its own layout.
  func finish() {
    var pause: UInt32 = 100
    while isRunning { usleep(pause); pause = min(pause * 2, 4000) }
  }
}
