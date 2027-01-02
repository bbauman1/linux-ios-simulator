import AVFoundation
import CoreImage
@_exported import UIKit
@_exported import Vision

// Both scanners need a camera. Without one, as in Apple's simulator, they say that they aren't supported, and a scanner that is shown anyway reports an error.
// With a camera from SIM_CAMERA the scanner for data finds codes. It finds no text, and the one for documents stays unsupported.

@MainActor public protocol VNDocumentCameraViewControllerDelegate: NSObjectProtocol {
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
@preconcurrency @MainActor open class VNDocumentCameraViewController: UIViewController, @unchecked Sendable {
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
@preconcurrency @MainActor open class DataScannerViewController: UIViewController, @unchecked Sendable {
  public enum ScanningUnavailable: Error, Sendable { case unsupported, cameraRestricted }
  public enum QualityLevel: Sendable { case balanced, fast, accurate }
  public enum TextContentType: Hashable, Sendable { case dateTimeDuration, emailAddress, flightNumber, fullStreetAddress, shipmentTrackingNumber, telephoneNumber, URL, currency }
  public struct RecognizedDataType: Hashable, Sendable {
    let languages: [String], type: TextContentType?, codes: [VNBarcodeSymbology]?
    public static func text(languages: [String] = [], textContentType: TextContentType? = nil) -> Self { Self(languages: languages, type: textContentType, codes: nil) }
    public static func barcode(symbologies: [VNBarcodeSymbology] = []) -> Self { Self(languages: [], type: nil, codes: symbologies) }
  }
  open class var isSupported: Bool { AVCaptureDevice.default(for: .video) != nil }
  open class var isAvailable: Bool { isSupported && [.authorized, .notDetermined].contains(AVCaptureDevice.authorizationStatus(for: .video)) }
  open class var supportedTextRecognitionLanguages: [String] { [] }
  open weak var delegate: (any DataScannerViewControllerDelegate)?
  public let recognizedDataTypes: Set<RecognizedDataType>, qualityLevel: QualityLevel, recognizesMultipleItems: Bool, isHighFrameRateTrackingEnabled: Bool, isPinchToZoomEnabled: Bool, isGuidanceEnabled: Bool, isHighlightingEnabled: Bool
  /// In the view's points
  open var regionOfInterest: CGRect? { didSet { aim() } }
  open var zoomFactor: Double {
    get { camera.map { Double($0.videoZoomFactor) } ?? 1 }
    set { camera?.videoZoomFactor = CGFloat(min(maxZoomFactor, max(minZoomFactor, newValue))); delegate?.dataScannerDidZoom(self) }
  }
  open var minZoomFactor: Double { 1 }
  open var maxZoomFactor: Double { camera == nil ? 1 : 6 }
  public let overlayContainerView = UIView()
  open private(set) var isScanning = false
  open var recognizedItems: AsyncStream<[RecognizedItem]> {
    AsyncStream { c in
      let id = UUID(); listeners[id] = c; c.yield(items)
      c.onTermination = { [weak self] _ in DispatchQueue.main.async { self?.listeners[id] = nil } }
    }
  }
  private let camera = AVCaptureDevice.default(for: .video), session = AVCaptureSession(), codes = AVCaptureMetadataOutput(), photos = AVCapturePhotoOutput(), eye = Eye()
  private lazy var preview = AVCaptureVideoPreviewLayer(session: session)
  private var items: [RecognizedItem] = [], frames: [UUID: CAShapeLayer] = [:], listeners: [UUID: AsyncStream<[RecognizedItem]>.Continuation] = [:], pinched = 1.0
  public init(recognizedDataTypes: Set<RecognizedDataType>, qualityLevel: QualityLevel = .balanced, recognizesMultipleItems: Bool = false, isHighFrameRateTrackingEnabled: Bool = true, isPinchToZoomEnabled: Bool = true,
              isGuidanceEnabled: Bool = true, isHighlightingEnabled: Bool = false) {
    self.recognizedDataTypes = recognizedDataTypes; self.qualityLevel = qualityLevel; self.recognizesMultipleItems = recognizesMultipleItems; self.isHighFrameRateTrackingEnabled = isHighFrameRateTrackingEnabled
    self.isPinchToZoomEnabled = isPinchToZoomEnabled; self.isGuidanceEnabled = isGuidanceEnabled; self.isHighlightingEnabled = isHighlightingEnabled
    super.init(nibName: nil, bundle: nil)
  }
  public required init?(coder: NSCoder) { fatalError("a scanner is made with what it looks for") }
  open override func viewDidLoad() {
    super.viewDidLoad(); view.backgroundColor = .black; view.clipsToBounds = true
    if let camera, let input = try? AVCaptureDeviceInput(device: camera) {
      session.sessionPreset = .hd1920x1080; session.addInput(input); session.addOutput(codes); session.addOutput(photos)
      eye.scanner = self; codes.setMetadataObjectsDelegate(eye, queue: .main)
      let wanted = recognizedDataTypes.compactMap(\.codes), all = Eye.kinds
      codes.metadataObjectTypes = wanted.isEmpty ? [] : wanted.contains([]) ? all.map(\.0) : all.filter { kind in wanted.contains { $0.contains(kind.1) } }.map(\.0)
      preview.videoGravity = .resizeAspectFill; view.layer.addSublayer(preview)
      if isPinchToZoomEnabled { view.addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(pinch))) }
      view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tap)))
    }
    overlayContainerView.frame = view.bounds; view.addSubview(overlayContainerView)
  }
  open override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); preview.frame = view.bounds; overlayContainerView.frame = view.bounds; aim() }
  open override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); stopScanning() }
  private func aim() {
    guard camera != nil, !preview.bounds.isEmpty else { return }
    codes.rectOfInterest = regionOfInterest.map(preview.metadataOutputRectConverted(fromLayerRect:)) ?? CGRect(x: 0, y: 0, width: 1, height: 1)
  }
  @objc private func pinch(_ g: UIPinchGestureRecognizer) { if g.state == .began { pinched = zoomFactor }; zoomFactor = pinched * Double(g.scale) }
  @objc private func tap(_ g: UITapGestureRecognizer) {
    let p = g.location(in: view)
    if let item = items.first(where: { $0.path.contains(p) }) { delegate?.dataScanner(self, didTapOn: item) }
  }
  open func startScanning() throws {
    guard Self.isSupported else { throw ScanningUnavailable.unsupported }
    guard Self.isAvailable else { throw ScanningUnavailable.cameraRestricted }
    loadViewIfNeeded(); isScanning = true; session.startRunning()
  }
  open func stopScanning() { guard isScanning else { return }; isScanning = false; session.stopRunning(); see([]) }
  open func capturePhoto() async throws -> UIImage {
    guard isScanning else { throw ScanningUnavailable.unsupported }
    return try await withCheckedThrowingContinuation { c in let taker = Taker(c); photos.capturePhoto(with: AVCapturePhotoSettings(), delegate: taker) }
  }

  /// Takes what the camera sees now, in the view's points, and tells what is new, what moved and what is gone.
  fileprivate func see(_ objects: [AVMetadataMachineReadableCodeObject]) {
    var now: [RecognizedItem] = [], added: [RecognizedItem] = [], updated: [RecognizedItem] = []
    let middle = CGPoint(x: view.bounds.midX, y: view.bounds.midY), shown = objects.compactMap { preview.transformedMetadataObject(for: $0) as? AVMetadataMachineReadableCodeObject }
      .sorted { hypot($0.bounds.midX - middle.x, $0.bounds.midY - middle.y) < hypot($1.bounds.midX - middle.x, $1.bounds.midY - middle.y) }
    for o in recognizesMultipleItems ? shown : Array(shown.prefix(1)) where o.corners.count == 4 {
      let kind = Eye.kinds.first { $0.0 == o.type }?.1 ?? .qr, h = view.bounds.height, c = o.corners
      let old = items.first { if case .barcode(let b) = $0 { b.payloadStringValue == o.stringValue && b.observation.symbology == kind } else { false } }
      func up(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: h - p.y) }
      let text = o.stringValue ?? "", code = _QRCode(bytes: [UInt8](text.utf8), text: text, topLeft: up(c[0]), topRight: up(c[3]), bottomLeft: up(c[1]), bottomRight: up(c[2]), kind: String(kind.rawValue.dropFirst("VNBarcodeSymbology".count)))
      let item = RecognizedItem.barcode(.init(id: old?.id ?? UUID(), observation: VNBarcodeObservation(code, in: view.bounds), bounds: .init(topLeft: c[0], topRight: c[3], bottomRight: c[2], bottomLeft: c[1])))
      now.append(item)
      if let old { if !old.isNear(item) { updated.append(item) } } else { added.append(item) }
    }
    let gone = items.filter { one in !now.contains { $0.id == one.id } }
    guard !added.isEmpty || !updated.isEmpty || !gone.isEmpty else { return }
    items = now; outline()
    if !gone.isEmpty { delegate?.dataScanner(self, didRemove: gone, allItems: now) }
    if !added.isEmpty { delegate?.dataScanner(self, didAdd: added, allItems: now) }
    if !updated.isEmpty { delegate?.dataScanner(self, didUpdate: updated, allItems: now) }
    for l in listeners.values { l.yield(now) }
  }
  private func outline() {
    guard isHighlightingEnabled else { return }
    for (id, layer) in frames where !items.contains(where: { $0.id == id }) { layer.removeFromSuperlayer(); frames[id] = nil }
    for item in items {
      let layer = frames[item.id] ?? { let l = CAShapeLayer(); l.fillColor = UIColor.systemYellow.withAlphaComponent(0.2).cgColor; l.strokeColor = UIColor.systemYellow.cgColor; l.lineWidth = 3; l.lineJoin = .round; view.layer.insertSublayer(l, below: overlayContainerView.layer); frames[item.id] = l; return l }()
      layer.path = item.path.cgPath
    }
  }
}
extension RecognizedItem {
  var path: UIBezierPath { let b = bounds, p = UIBezierPath(); p.move(to: b.topLeft); [b.topRight, b.bottomRight, b.bottomLeft].forEach(p.addLine(to:)); p.close(); return p }
  func isNear(_ o: RecognizedItem) -> Bool {
    zip([bounds.topLeft, bounds.topRight, bounds.bottomRight, bounds.bottomLeft], [o.bounds.topLeft, o.bounds.topRight, o.bounds.bottomRight, o.bounds.bottomLeft]).allSatisfy { abs($0.x - $1.x) < 0.5 && abs($0.y - $1.y) < 0.5 }
  }
}
/// What the camera tells comes here, on the main thread.
private final class Eye: NSObject, AVCaptureMetadataOutputObjectsDelegate, @unchecked Sendable {
  static let kinds: [(AVMetadataObject.ObjectType, VNBarcodeSymbology)] = [(.qr, .qr), (.ean13, .ean13), (.ean8, .ean8), (.upce, .upce), (.code128, .code128), (.code39, .code39), (.itf14, .itf14), (.interleaved2of5, .i2of5)]
  weak var scanner: DataScannerViewController?
  func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject], from connection: AVCaptureConnection) {
    let codes = objects.compactMap { $0 as? AVMetadataMachineReadableCodeObject }
    MainActor.assumeIsolated { if let scanner, scanner.isScanning { scanner.see(codes) } }
  }
}
private final class Taker: NSObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
  private var waiting: CheckedContinuation<UIImage, any Error>?
  init(_ c: CheckedContinuation<UIImage, any Error>) { waiting = c }
  func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: (any Error)?) {
    if let image = photo.fileDataRepresentation().flatMap(UIImage.init(data:)) { waiting?.resume(returning: image) } else { waiting?.resume(throwing: error ?? AVError(.unknown)) }
    waiting = nil
  }
}
