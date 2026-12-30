import CoreImage
import Foundation
import Vision

// Barcodes made here from their standards' tables, then turned, blurred and dimmed, and read by Vision.

/// The bars as 0 and 1, one for each module
private func ean(_ digits: String) -> String {
  let d = digits.map { $0.wholeNumberValue! }, left = ["0001101", "0011001", "0010011", "0111101", "0100011", "0110001", "0101111", "0111011", "0110111", "0001011"]
  func right(_ n: Int) -> String { String(left[n].map { $0 == "0" ? "1" : "0" }) }
  func even(_ n: Int) -> String { String(right(n).reversed()) }
  if d.count == 8 { return "101" + d[0..<4].map { left[$0] }.joined() + "01010" + d[4...].map(right).joined() + "101" }
  let first = ["LLLLLL", "LLGLGG", "LLGGLG", "LLGGGL", "LGLLGG", "LGGLLG", "LGGGLL", "LGLGLG", "LGLGGL", "LGGLGL"][d[0]]
  return "101" + zip(first, d[1...6]).map { $0 == "L" ? left[$1] : even($1) }.joined() + "01010" + d[7...].map(right).joined() + "101"
}
private func bars(_ widths: String) -> String { widths.enumerated().map { String(repeating: $0.offset % 2 == 0 ? "1" : "0", count: $0.element.wholeNumberValue!) }.joined() }
private func picture(_ modules: String, quiet: Int = 11) -> CIImage {
  let row: [UInt8] = [UInt8](repeating: 255, count: quiet) + modules.map { $0 == "1" ? 0 : 255 as UInt8 } + [UInt8](repeating: 255, count: quiet)
  let all: [UInt8] = (0..<40).flatMap { _ in row.flatMap { [$0, $0, $0, 255] as [UInt8] } }
  return CIImage(bitmapData: Data(all), bytesPerRow: row.count * 4, size: CGSize(width: row.count, height: 40), format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!)
}

@main struct BarcodeTests {
  static func read(_ image: CIImage, _ kinds: [VNBarcodeSymbology] = []) -> [VNBarcodeObservation] {
    let r = VNDetectBarcodesRequest(); r.symbologies = kinds; try? VNImageRequestHandler(ciImage: image).perform([r]); return r.results ?? []
  }
  static func main() {
    let all: [(VNBarcodeSymbology, String, CIImage)] = [
      (.ean13, "4006381333931", picture(ean("4006381333931"))), (.ean13, "0036000291452", picture(ean("0036000291452"))), (.ean8, "96385074", picture(ean("96385074"))),
      // UPC-E 01234565: the digits 1 to 6 with the check digit 5
      (.upce, "01234565", picture("101" + "0110011" + "0010011" + "0111101" + "0011101" + "0111001" + "0101111" + "010101")),
      // Code 128 with its letters, only with digits, with both, and with a tab, which is in another set
      (.code128, "tapsim 128!", picture(bars("2112141241121211241112421142121421124131112122221232212232113112222221222122222331112"))),
      (.code128, "0123456789", picture(bars("2112322221223121311131231411222121411421122331112"))),
      (.code128, "AB12345", picture(bars("2112141113231311231232211131413121311131231223122331112"))),
      (.code128, "a\tB", picture(bars("2112141211243111411421121311231312222331112"))),
      // *A1* with narrow and wide bars of 1 and 3
      (.code39, "A1", picture(["131131311", "311113113", "311311113", "131131311"].map { bars($0) }.joined(separator: "0"))),
      // 1 and 4, 0 and 0, 1 and 2, 3 and 1, 4 and 2, 6 and 0, 0 and 6: the check digit is right
      (.itf14, "14001231426006", picture(bars("1111" + ["1", "0", "1", "3", "4", "6", "0"].enumerated().map { i, a in
        let two = ["11331", "31113", "13113", "33111", "11313", "31311", "13311", "11133", "31131", "13131"]
        return zip(two[Int(a)!], two[[4, 0, 2, 1, 2, 0, 6][i]]).map { "\($0)\($1)" }.joined()
      }.joined() + "311"))),
    ]
    let white = CIImage.white.cropped(to: CGRect(x: 0, y: 0, width: 960, height: 960))
    for (kind, text, image) in all {
      for (name, change) in [("small", CGAffineTransform(scaleX: 2, y: 2)), ("large", .init(scaleX: 4.3, y: 4.3)), ("upright", .init(rotationAngle: .pi / 2).scaledBy(x: 3, y: 3)), ("upside down", .init(rotationAngle: .pi).scaledBy(x: 3, y: 3)), ("tilted", .init(rotationAngle: 0.1).scaledBy(x: 4, y: 4)), ("turned", .init(rotationAngle: 0.8).scaledBy(x: 4, y: 4))] {
        let shown = image.transformed(by: change), moved = shown.transformed(by: .init(translationX: 60 - shown.extent.minX, y: 90 - shown.extent.minY)), found = read(moved.composited(over: white))
        check(found.count == 1 && found[0].symbology == kind && found[0].payloadStringValue == text, "\(kind.rawValue.dropFirst(18)) \(text) \(name): \(found.map { "\($0.symbology.rawValue.dropFirst(18)) \($0.payloadStringValue ?? "")" })")
        if let one = found.first { let b = one.boundingBox, r = CGRect(x: b.minX * 960, y: b.minY * 960, width: b.width * 960, height: b.height * 960); check(moved.extent.insetBy(dx: -8, dy: -8).contains(r) && r.width > moved.extent.width * 0.6, "its place, \(name): \(r) in \(moved.extent)") }
      }
      // As a camera sees it: soft and dim
      let soft = image.transformed(by: .init(scaleX: 4, y: 4)).composited(over: white).applyingFilter("CIGaussianBlur", parameters: ["inputRadius": 1.6]).applyingFilter("CIColorControls", parameters: ["inputContrast": 0.5, "inputBrightness": -0.1]).cropped(to: white.extent)
      check(read(soft).first?.payloadStringValue == text, "\(text) soft and dim: \(read(soft).first?.payloadStringValue ?? "nothing")")
    }
    // Two codes in one picture, and only the kind that is asked for
    let both = all[0].2.transformed(by: .init(scaleX: 3, y: 3)).composited(over: all[4].2.transformed(by: .init(scaleX: 3, y: 3)).transformed(by: .init(translationX: 0, y: 300))).composited(over: white)
    check(Set(read(both).map(\.symbology)) == [.ean13, .code128], "two codes"); check(read(both, [.code128]).map(\.payloadStringValue) == ["tapsim 128!"], "one kind"); check(read(both, [.aztec]).isEmpty, "a kind that isn't there")
    check(Set(read(CIFilter(name: "CIQRCodeGenerator", parameters: ["inputMessage": Data("x".utf8)])!.outputImage!.transformed(by: .init(scaleX: 6, y: 6))).map(\.symbology)) == [.qr], "a QR code is no barcode")
    let noise = CIImage(bitmapData: Data((0..<400 * 400).flatMap { i -> [UInt8] in let v = UInt8(truncatingIfNeeded: (i &* 2654435761) >> 13); return [v, v, v, 255] }), bytesPerRow: 1600, size: CGSize(width: 400, height: 400), format: .RGBA8, colorSpace: nil)
    check(read(noise).isEmpty, "nothing in noise: \(read(noise).map(\.payloadStringValue))")
    finish("barcodes")
  }
}
