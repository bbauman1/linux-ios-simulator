// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import Dispatch
import CoreMIDI
import CoreAudioTypes
import Foundation
import CoreFoundation
import FoundationAdditions

extension AUAudioUnit {
}
extension AUAudioUnitBusArray {
  public func addObserver(toAllBusses: NSObject, forKeyPath: String, options: NSKeyValueObservingOptions, context: UnsafeMutableRawPointer? = nil) {  }
}
extension AudioComponentInstantiationOptions {
  public static let loadedRemotely = AudioComponentInstantiationOptions(rawValue: 1 << 2)
}
