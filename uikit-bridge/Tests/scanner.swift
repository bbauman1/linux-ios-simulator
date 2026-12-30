// VisionKit's data scanner with the stand-in camera: finds a code, says where, and tells when it is gone.
import CoreImage
import UIKit
import VisionKit

@MainActor final class Finds: DataScannerViewControllerDelegate {
    var added: [RecognizedItem] = [], removed = 0, all: [RecognizedItem] = [], zooms = 0
    func dataScanner(_ s: DataScannerViewController, didAdd a: [RecognizedItem], allItems: [RecognizedItem]) { added += a; all = allItems }
    func dataScanner(_ s: DataScannerViewController, didRemove r: [RecognizedItem], allItems: [RecognizedItem]) { removed += r.count; all = allItems }
    func dataScannerDidZoom(_ s: DataScannerViewController) { zooms += 1 }
}
@main @MainActor struct ScannerTests {
    static var failed = 0
    static func check(_ ok: Bool, _ what: String) { if !ok { failed += 1; print("FAILED:", what) } }
    static func wait(_ seconds: Double = 10, _ until: () -> Bool) { let end = Date() + seconds; while !until(), Date() < end { RunLoop.main.run(until: Date() + 0.02) } }

    static func main() {
        let film = FileManager.default.temporaryDirectory.appendingPathComponent("scanner-\(getpid()).png"); defer { try? FileManager.default.removeItem(at: film) }
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        // An EAN-13 in the middle: 4006381333931
        let bars = "10100011010100111010111101111010001001011001101010100001010000101000010111010010000101100110101"
        try! UIGraphicsImageRenderer(size: CGSize(width: 1080, height: 1920), format: format).image { c in
            UIColor.gray.setFill(); c.fill(CGRect(x: 0, y: 0, width: 1080, height: 1920)); UIColor.white.setFill(); c.fill(CGRect(x: 240, y: 800, width: 600, height: 320))
            UIColor.black.setFill(); for (i, b) in bars.enumerated() where b == "1" { c.fill(CGRect(x: 302 + i * 5, y: 860, width: 5, height: 200)) }
        }.pngData()!.write(to: film)
        setenv("SIM_CAMERA", film.path, 1)
        check(DataScannerViewController.isSupported && DataScannerViewController.isAvailable, "supported with a camera")

        let scanner = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.ean13, .qr])], isHighlightingEnabled: true), finds = Finds()
        scanner.delegate = finds; scanner.view.frame = CGRect(x: 0, y: 0, width: 540, height: 960); scanner.view.layoutIfNeeded()
        try! scanner.startScanning(); check(scanner.isScanning, "scanning")
        wait { !finds.added.isEmpty }
        if case .barcode(let code)? = finds.added.first {
            check(code.payloadStringValue == "4006381333931" && code.observation.symbology == .ean13, "the code: \(code.payloadStringValue ?? "nothing")")
            check(abs(code.bounds.topLeft.x - 151) < 6 && abs(code.bounds.bottomRight.x - 388.5) < 6 && abs(code.bounds.topLeft.y - 430) < 12 && abs(code.bounds.bottomRight.y - 530) < 12, "its place: \(code.bounds)")
        } else { check(false, "a code") }
        RunLoop.main.run(until: Date() + 0.5); check(finds.added.count == 1 && finds.all.count == 1, "found once: \(finds.added.count)")
        scanner.zoomFactor = 2; check(scanner.zoomFactor == 2 && finds.zooms == 1, "zoom"); scanner.zoomFactor = 99; check(scanner.zoomFactor == scanner.maxZoomFactor, "no further than that"); scanner.zoomFactor = 1
        var photo: UIImage?; Task { photo = try? await scanner.capturePhoto() }
        wait { photo != nil }; check(photo != nil, "a photo")
        scanner.regionOfInterest = CGRect(x: 0, y: 0, width: 540, height: 100); wait { finds.removed > 0 }; check(finds.all.isEmpty, "nothing in another part")
        scanner.regionOfInterest = nil; wait { finds.added.count == 2 }; check(finds.added.count == 2, "found again")
        scanner.stopScanning(); check(!scanner.isScanning && finds.all.isEmpty, "stopped")
        print(failed == 0 ? "scanner: all passed" : "scanner: \(failed) FAILED")
        exit(failed == 0 ? 0 : 1)
    }
}
