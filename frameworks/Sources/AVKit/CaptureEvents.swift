@_exported import AVFoundation
import UIKit

// Presses of an iPhone's volume and camera buttons, which there are none of here: the handlers are kept and never called.

public enum AVCaptureEventPhase: UInt, Sendable { case began, ended, cancelled }
open class AVCaptureEventSound: NSObject, @unchecked Sendable {
  let url: URL?
  public init(url: URL) throws { self.url = url }
  override init() { url = nil }
  public static let cameraShutter = AVCaptureEventSound(), beginVideoRecording = AVCaptureEventSound(), endVideoRecording = AVCaptureEventSound()
}
open class AVCaptureEvent: NSObject {
  public let phase: AVCaptureEventPhase
  init(_ p: AVCaptureEventPhase) { phase = p }
  open var shouldPlaySound: Bool { false }
  @discardableResult open func play(_ sound: AVCaptureEventSound) -> Bool { false }
}
@MainActor @preconcurrency open class AVCaptureEventInteraction: NSObject, UIInteraction, @unchecked Sendable {
  public private(set) weak var view: UIView?
  open var isEnabled = true
  open class var defaultCaptureSoundDisabled: Bool { get { silent } set { silent = newValue } }
  private static var silent = false
  private let primary: (AVCaptureEvent) -> Void, secondary: (AVCaptureEvent) -> Void
  public init(primary: @escaping (AVCaptureEvent) -> Void, secondary: @escaping (AVCaptureEvent) -> Void) { self.primary = primary; self.secondary = secondary; super.init() }
  public convenience init(handler: @escaping (AVCaptureEvent) -> Void) { self.init(primary: handler, secondary: handler) }
  @_disfavoredOverload public convenience init(eventHandler: @escaping (AVCaptureEvent) -> Void) { self.init(primary: eventHandler, secondary: eventHandler) }
  @_disfavoredOverload public convenience init(primaryEventHandler: @escaping (AVCaptureEvent) -> Void, secondaryEventHandler: @escaping (AVCaptureEvent) -> Void) { self.init(primary: primaryEventHandler, secondary: secondaryEventHandler) }
  public func willMove(to view: UIView?) {}
  public func didMove(to view: UIView?) { self.view = view }
}
