// The names of Apple's BrowserEngineCore, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import AVFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("BrowserEngineCore: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class BEAudioSession: NSObject, @unchecked Sendable {
  open var availableOutputs: Array<AVAudioSessionPortDescription> = []
  open var preferredOutput: AVAudioSessionPortDescription? = nil
  public convenience init(audioSession: AVAudioSession) { self.init() }
  open func setPreferredOutput(_ a: AVAudioSessionPortDescription?) throws { throw _unavailable() }
}
public let BE_KEVENT_NO_FLAGS: Int32 = 0
public let BE_KEVENT_RETURN_IMMEDIATELY: Int32 = 1
public let BE_JIT_WRITE_PROTECT_TAG: Int = 4868436
