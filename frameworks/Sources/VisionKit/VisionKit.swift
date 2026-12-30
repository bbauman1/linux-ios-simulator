@_exported import UIKit
@_exported import Vision

// Both scanners need a camera. As in Apple's simulator, they say that they aren't supported, and a scanner that is shown anyway reports an error.

public protocol VNDocumentCameraViewControllerDelegate: NSObjectProtocol {
  func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan)
  func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController)
  func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: any Error)
}
extension VNDocumentCameraViewControllerDelegate {
  public func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {}
  public func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {}
  public func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: any Error) {}
}
/// An app never gets one here.
open class VNDocumentCameraScan: NSObject {
  private let pages: [UIImage]
  init(_ pages: [UIImage]) { self.pages = pages }
  open var pageCount: Int { pages.count }
  open var title: String { "" }
  open func imageOfPage(at index: Int) -> UIImage { pages[index] }
}
@preconcurrency @MainActor open class VNDocumentCameraViewController: UIViewController {
  open class var isSupported: Bool { false }
  open weak var delegate: (any VNDocumentCameraViewControllerDelegate)?
  open override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated); view.backgroundColor = .black
    delegate?.documentCameraViewController(self, didFailWithError: NSError(domain: "com.apple.VisionKit", code: 1, userInfo: [NSLocalizedDescriptionKey: "There is no camera on this device"]))
  }
}

public enum RecognizedItem: Identifiable, Sendable {
  public struct Bounds: Sendable { public let topLeft: CGPoint, topRight: CGPoint, bottomRight: CGPoint, bottomLeft: CGPoint }
  public struct Text: Identifiable, Sendable { public let id: UUID, observation: VNRecognizedTextObservation, bounds: Bounds; public var transcript: String { observation.topCandidates(1).first?.string ?? "" } }
  public struct Barcode: Identifiable, Sendable { public let id: UUID, observation: VNBarcodeObservation, bounds: Bounds; public var payloadStringValue: String? { observation.payloadStringValue } }
  case text(Text), barcode(Barcode)
  public var id: UUID { switch self { case .text(let one): one.id; case .barcode(let one): one.id } }
  public var bounds: Bounds { switch self { case .text(let one): one.bounds; case .barcode(let one): one.bounds } }
}
@preconcurrency @MainActor public protocol DataScannerViewControllerDelegate: AnyObject {
  func dataScannerDidZoom(_ dataScanner: DataScannerViewController)
  func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem)
  func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem])
  func dataScanner(_ dataScanner: DataScannerViewController, didUpdate updatedItems: [RecognizedItem], allItems: [RecognizedItem])
  func dataScanner(_ dataScanner: DataScannerViewController, didRemove removedItems: [RecognizedItem], allItems: [RecognizedItem])
  func dataScanner(_ dataScanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable)
}
extension DataScannerViewControllerDelegate {
  public func dataScannerDidZoom(_ dataScanner: DataScannerViewController) {}
  public func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {}
  public func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {}
  public func dataScanner(_ dataScanner: DataScannerViewController, didUpdate updatedItems: [RecognizedItem], allItems: [RecognizedItem]) {}
  public func dataScanner(_ dataScanner: DataScannerViewController, didRemove removedItems: [RecognizedItem], allItems: [RecognizedItem]) {}
  public func dataScanner(_ dataScanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {}
}
@preconcurrency @MainActor open class DataScannerViewController: UIViewController {
  public enum ScanningUnavailable: Error, Sendable { case unsupported, cameraRestricted }
  public enum QualityLevel: Sendable { case balanced, fast, accurate }
  public enum TextContentType: Hashable, Sendable { case dateTimeDuration, emailAddress, flightNumber, fullStreetAddress, shipmentTrackingNumber, telephoneNumber, URL, currency }
  public struct RecognizedDataType: Hashable, Sendable {
    let languages: [String], type: TextContentType?, codes: [VNBarcodeSymbology]?
    public static func text(languages: [String] = [], textContentType: TextContentType? = nil) -> Self { Self(languages: languages, type: textContentType, codes: nil) }
    public static func barcode(symbologies: [VNBarcodeSymbology] = []) -> Self { Self(languages: [], type: nil, codes: symbologies) }
  }
  open class var isSupported: Bool { false }
  open class var isAvailable: Bool { false }
  open class var supportedTextRecognitionLanguages: [String] { [] }
  open weak var delegate: (any DataScannerViewControllerDelegate)?
  public let recognizedDataTypes: Set<RecognizedDataType>, qualityLevel: QualityLevel, recognizesMultipleItems: Bool, isHighFrameRateTrackingEnabled: Bool, isPinchToZoomEnabled: Bool, isGuidanceEnabled: Bool, isHighlightingEnabled: Bool
  open var regionOfInterest: CGRect?, zoomFactor = 1.0
  open var minZoomFactor: Double { 1 }
  open var maxZoomFactor: Double { 1 }
  public let overlayContainerView = UIView()
  open var isScanning: Bool { false }
  open var recognizedItems: AsyncStream<[RecognizedItem]> { AsyncStream { $0.finish() } }
  public init(recognizedDataTypes: Set<RecognizedDataType>, qualityLevel: QualityLevel = .balanced, recognizesMultipleItems: Bool = false, isHighFrameRateTrackingEnabled: Bool = true, isPinchToZoomEnabled: Bool = true,
              isGuidanceEnabled: Bool = true, isHighlightingEnabled: Bool = false) {
    self.recognizedDataTypes = recognizedDataTypes; self.qualityLevel = qualityLevel; self.recognizesMultipleItems = recognizesMultipleItems; self.isHighFrameRateTrackingEnabled = isHighFrameRateTrackingEnabled
    self.isPinchToZoomEnabled = isPinchToZoomEnabled; self.isGuidanceEnabled = isGuidanceEnabled; self.isHighlightingEnabled = isHighlightingEnabled
    super.init(nibName: nil, bundle: nil)
  }
  public required init?(coder: NSCoder) { fatalError("a scanner is made with what it looks for") }
  open override func viewDidLoad() { super.viewDidLoad(); view.backgroundColor = .black; overlayContainerView.frame = view.bounds; view.addSubview(overlayContainerView) }
  open func startScanning() throws { throw ScanningUnavailable.unsupported }
  open func stopScanning() {}
  open func capturePhoto() async throws -> UIImage { throw ScanningUnavailable.unsupported }
}
