// Draws an example of every Core Image filter with Apple's Core Image and notes its inputs. Compile together with
// frameworks/Tests/Shared/FilterExamples.swift, for the simulator or for macOS, and give a folder to write to:
//   swiftc -parse-as-library frameworks/Tests/Shared/FilterExamples.swift test-apps/scripts/filter_pictures.swift -o /tmp/filters
import CoreGraphics
import CoreImage
import Foundation

func plain(_ value: Any?) -> Any {
  switch value {
  case nil: return NSNull()
  case let v as CIVector: return (0..<v.count).map { Double(v.value(at: $0)) }
  case let v as CIColor: return ["color": (0..<v.numberOfComponents).map { Double(v.components[$0]) }]
  case let v as NSNumber: return v.doubleValue.isFinite ? v : "\(v)"
  case let v as String: return v
  case let v as [String: Any]: return v.mapValues { plain($0) }
  case let v as Data: return "\(v.count) bytes"
  default: return "\(type(of: value!)) \(value!)"
  }
}

@main struct FilterPictures {
  static func main() throws {
    let folder = URL(fileURLWithPath: CommandLine.arguments[1]), context = CIContext(); var notes: [String: Any] = [:]
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    func save(_ name: String, _ image: CIImage) throws {
      guard let data = context.pngRepresentation(of: image.cropped(to: photo.extent).composited(over: CIImage(color: .clear).cropped(to: photo.extent)), format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!) else { return }
      try data.write(to: folder.appendingPathComponent(name + ".png"))
    }
    try save("photo", photo); try save("other", other)
    for name in CIFilter.filterNames(inCategory: nil) {
      print(name); fflush(stdout)
      guard let fresh = CIFilter(name: name) else { continue }
      var note: [String: Any] = ["attributes": plain(fresh.attributes), "inputs": fresh.inputKeys, "outputs": fresh.outputKeys]
      note["defaults"] = Dictionary(uniqueKeysWithValues: fresh.inputKeys.map { ($0, plain(fresh.value(forKey: $0))) })
      if !name.contains("CoreML"), let out = exampleFilter(name).outputImage {
        let e = out.extent; note["extent"] = e.isInfinite ? "infinite" : [e.minX, e.minY, e.width, e.height].map { Double($0) }
        try save(name, exampleShown(out))
      }
      notes[name] = note
      try JSONSerialization.data(withJSONObject: notes, options: [.sortedKeys, .prettyPrinted]).write(to: folder.appendingPathComponent("filters.json"))
    }
  }
}
