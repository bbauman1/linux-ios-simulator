import CoreImage
import Testing
import UIKit
import _Testing_CoreImage
import _Testing_UIKit

@main struct ImageAttachmentTests {
  @MainActor static func main() throws {
    let red = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 2)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 4, height: 2)) }
    func bytes<T>(_ attachment: borrowing Attachment<T>) throws -> Data { try attachment.withUnsafeBytes { Data($0) } }
    let png = Attachment(red, named: "red"), jpeg = Attachment(red, named: "red.jpg"), chosen = Attachment(red, named: "red", as: .jpeg(withEncodingQuality: 0.5))
    check(png.preferredName == "red.png" && jpeg.preferredName == "red.jpg" && chosen.preferredName.hasPrefix("red.jp"), "names: \(png.preferredName) \(jpeg.preferredName) \(chosen.preferredName)")
    let data = try bytes(png), read = UIImage(data: data)
    check(data.starts(with: [0x89, 0x50, 0x4E, 0x47]) && read?.cgImage?.width == red.cgImage?.width, "a UIImage as PNG")
    check(try bytes(jpeg).starts(with: [0xFF, 0xD8]) && bytes(chosen).starts(with: [0xFF, 0xD8]), "the format from the name or as asked")
    let turned = UIImage(cgImage: red.cgImage!, scale: red.scale, orientation: .right)
    check(UIImage(data: try bytes(Attachment(turned)))!.cgImage!.width == red.cgImage!.height, "drawn upright")
    check(try bytes(Attachment(red.cgImage!)).count > 50 && bytes(Attachment(CIImage(cgImage: red.cgImage!), named: "c")).count > 50, "CGImage and CIImage")
    Attachment.record(red, named: "recorded.png", as: .png)
    finish("Image attachments")
  }
}
