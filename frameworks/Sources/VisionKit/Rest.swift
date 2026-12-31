// Names of VisionKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import UIKit
import CoreImage

func _missing<T>(_ what: String = #function) -> T { fatalError("VisionKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("VisionKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct CameraRegionView: @unchecked Sendable {
  public init(isContrastAndVibrancyEnhancementEnabled: Bool, pixelBufferProcessor: ((Result<CameraRegionView.PixelBufferProcessingContext, any Error>) async -> CVReadOnlyPixelBuffer?)? = nil) {  }
  init() {}
}
extension CameraRegionView { public struct PixelBufferProcessingContext: @unchecked Sendable {
  private var _pixelBuffer: CVReadOnlyPixelBuffer?; public var pixelBuffer: CVReadOnlyPixelBuffer { get { _pixelBuffer ?? _missing() } set { _pixelBuffer = newValue } }
  public var timestamp: TimeInterval = 0
  init() {}
} }
extension DataScannerViewController {
}
extension DataScannerViewController.RecognizedDataType {
}
extension DataScannerViewControllerDelegate {
}
extension VNDocumentCameraViewController {
}
extension VNDocumentCameraViewControllerDelegate {
}
extension VNDocumentCameraScan {
}
