// Apps that also run on Macs give AppKit's types UIKit's names there. That must not hide UIKit's own.
import SwiftUI
#if os(macOS)
typealias UIImage = NSImage
#endif

@main struct MacNames {
  static func main() { precondition(UIImage(systemName: "star") != nil); print("macnames passed") }
}
