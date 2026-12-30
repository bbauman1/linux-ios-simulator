// The names of Apple's MediaToolbox, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreMedia
import CoreAudioTypes
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("MediaToolbox: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public typealias MTAudioProcessingTapCreationFlags = UInt32
public struct MTAudioProcessingTapCallbacks: @unchecked Sendable {
  public var version: Int32 = 0
  public var clientInfo: UnsafeMutableRawPointer? = nil
  public var `init`: MTAudioProcessingTapInitCallback? = nil
  public var finalize: MTAudioProcessingTapFinalizeCallback? = nil
  public var prepare: MTAudioProcessingTapPrepareCallback? = nil
  public var unprepare: MTAudioProcessingTapUnprepareCallback? = nil
  private var _process: MTAudioProcessingTapProcessCallback?; public var process: MTAudioProcessingTapProcessCallback { get { _process ?? _missing() } set { _process = newValue } }
  public init(version: Int32, clientInfo: UnsafeMutableRawPointer? = nil, init c: MTAudioProcessingTapInitCallback? = nil, finalize: MTAudioProcessingTapFinalizeCallback? = nil, prepare: MTAudioProcessingTapPrepareCallback? = nil, unprepare: MTAudioProcessingTapUnprepareCallback? = nil, process: @escaping MTAudioProcessingTapProcessCallback) { self.version = version; self.clientInfo = clientInfo; self.`init` = c; self.finalize = finalize; self.prepare = prepare; self.unprepare = unprepare; self.process = process }
  init() {}
}
public typealias MTAudioProcessingTapInitCallback = (MTAudioProcessingTap, UnsafeMutableRawPointer?, UnsafeMutablePointer<UnsafeMutableRawPointer?>) -> Void
public typealias MTAudioProcessingTapPrepareCallback = (MTAudioProcessingTap, CMItemCount, UnsafePointer<AudioStreamBasicDescription>) -> Void
public typealias MTAudioProcessingTapProcessCallback = (MTAudioProcessingTap, CMItemCount, MTAudioProcessingTapFlags, UnsafeMutablePointer<AudioBufferList>, UnsafeMutablePointer<CMItemCount>, UnsafeMutablePointer<MTAudioProcessingTapFlags>) -> Void
public typealias MTAudioProcessingTapUnprepareCallback = (MTAudioProcessingTap) -> Void
public typealias MTAudioProcessingTapFinalizeCallback = (MTAudioProcessingTap) -> Void
public typealias MTAudioProcessingTapFlags = UInt32
open class MTAudioProcessingTap: NSObject, @unchecked Sendable {
}
public func MTRegisterProfessionalVideoWorkflowFormatReaders() {  }
public func MTAudioProcessingTapCreate(_ a: CFAllocator?, _ b: UnsafePointer<MTAudioProcessingTapCallbacks>, _ c: MTAudioProcessingTapCreationFlags, _ d: UnsafeMutablePointer<MTAudioProcessingTap?>) -> OSStatus { 0 }
public let kMTAudioProcessingTapCreationFlag_PreEffects: MTAudioProcessingTapCreationFlags = 0
public let kMTAudioProcessingTapCreationFlag_PostEffects: MTAudioProcessingTapCreationFlags = 0
public let kMTAudioProcessingTapCallbacksVersion_0: Int32 = 0
public func MTAudioProcessingTapGetSourceAudio(_ a: MTAudioProcessingTap, _ b: CMItemCount, _ c: UnsafeMutablePointer<AudioBufferList>, _ d: UnsafeMutablePointer<MTAudioProcessingTapFlags>?, _ e: UnsafeMutablePointer<CMTimeRange>?, _ f: UnsafeMutablePointer<CMItemCount>?) -> OSStatus { 0 }
public func MTAudioProcessingTapGetStorage(_ a: MTAudioProcessingTap) -> UnsafeMutableRawPointer { _missing("MTAudioProcessingTapGetStorage") }
public func MTAudioProcessingTapGetTypeID() -> CFTypeID { _missing("MTAudioProcessingTapGetTypeID") }
public let kMTAudioProcessingTapFlag_EndOfStream: MTAudioProcessingTapFlags = 0
public let kMTAudioProcessingTapFlag_StartOfStream: MTAudioProcessingTapFlags = 0
public func MTCopyLocalizedNameForMediaType(_ a: CMMediaType) -> CFString? { nil }
public func MTCopyLocalizedNameForMediaSubType(_ a: CMMediaType, _ b: FourCharCode) -> CFString? { nil }
public func MTAudioProcessingTapCreateWithPreferredFormat(_ a: CFAllocator?, _ b: UnsafePointer<MTAudioProcessingTapCallbacks>, _ c: MTAudioProcessingTapCreationFlags, _ d: CMAudioFormatDescription?, _ e: UnsafeMutablePointer<MTAudioProcessingTap?>) -> OSStatus { 0 }
