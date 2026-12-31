// The names of Apple's CoreAudioKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import AudioToolbox

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreAudioKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

@preconcurrency @MainActor open class AUViewController: UIViewController {
}
open class AUAudioUnitViewConfiguration: NSObject, @unchecked Sendable {
  open var width: CGFloat = 0
  open var height: CGFloat = 0
  open var hostHasController: Bool = false
  public convenience init(width: CGFloat, height: CGFloat, hostHasController: Bool) { self.init(); self.width = width; self.height = height; self.hostHasController = hostHasController }
}
@preconcurrency @MainActor open class AUGenericView: UIView {
  open var showsExpertParameters: Bool = false
  private var _audioUnit: AudioUnit?; open var audioUnit: AudioUnit { get { _audioUnit ?? _missing() } set { _audioUnit = newValue } }
  public convenience init(audioUnit: AudioUnit) { self.init(); self.audioUnit = audioUnit }
  public convenience init(audioUnit: AudioUnit, displayFlags: AUGenericViewDisplayFlags) { self.init(); self.audioUnit = audioUnit }
}
public struct AUGenericViewDisplayFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let viewParametersDisplayFlag = AUGenericViewDisplayFlags(rawValue: 1 << 0)
  public static let viewPropertiesDisplayFlag = AUGenericViewDisplayFlags(rawValue: 1 << 1)
  public static let viewTitleDisplayFlag = AUGenericViewDisplayFlags(rawValue: 1 << 2)
}
@preconcurrency @MainActor open class AUPannerView: UIView {
  private var _audioUnit: AudioUnit?; open var audioUnit: AudioUnit { get { _audioUnit ?? _missing() } set { _audioUnit = newValue } }
  public convenience init(audioUnit: AudioUnit) { self.init(); self.audioUnit = audioUnit }
}
public protocol AUCustomViewPersistentData {
  var customViewPersistentData: NSDictionary? { get }
}
extension AUCustomViewPersistentData {
  public var customViewPersistentData: NSDictionary? { nil }
}
open class CABTLEMIDIWindowController: NSObject, @unchecked Sendable {
}
@preconcurrency @MainActor open class CABTMIDICentralViewController: UIViewController {
}
@preconcurrency @MainActor open class CABTMIDILocalPeripheralViewController: UIViewController {
}
open class CANetworkBrowserWindowController: NSObject, @unchecked Sendable {
  public static func isAVBSupported() -> Bool { false }
}
@preconcurrency @MainActor open class CAInterDeviceAudioViewController: UIViewController {
}
@preconcurrency @MainActor open class CAInterAppAudioSwitcherView: UIView {
  open var isShowingAppNames: Bool = false
  open func contentWidth() -> CGFloat { 0 }
  open func setOutputAudioUnit(_ a: AudioUnit?) {  }
}
@preconcurrency @MainActor open class CAInterAppAudioTransportView: UIView {
  open var isConnected: Bool = false
  private var _currentTimeLabelFont: UIFont?; open var currentTimeLabelFont: UIFont { get { _currentTimeLabelFont ?? _missing() } set { _currentTimeLabelFont = newValue } }
  open var isEnabled: Bool = false
  open var labelColor: UIColor = .clear
  open var pauseButtonColor: UIColor = .clear
  open var playButtonColor: UIColor = .clear
  open var isPlaying: Bool = false
  open var recordButtonColor: UIColor = .clear
  open var isRecording: Bool = false
  open var rewindButtonColor: UIColor = .clear
  open func setOutputAudioUnit(_ a: AudioUnit) {  }
}
open class AUGenericViewInternal: NSObject, @unchecked Sendable {
  open var owningController: UIViewController? = nil
  open var showSingleClumpIndex: Int? = nil
  public convenience init(frame: CGRect) { self.init() }
  open func removeFromSuperview() {  }
  open func removeScheduledUpdatesTimer() {  }
  open func traitCollectionDidChange(_ a: UITraitCollection?) {  }
}
// typealias AUGenericViewInternalBase
open class AUAppleCustomViewLoader: NSObject, @unchecked Sendable {
}
@preconcurrency @MainActor open class AUGenericViewController: UIViewController {
}
