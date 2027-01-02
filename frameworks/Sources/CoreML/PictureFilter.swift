import CoreImage
import Foundation

// Core Image's filter that is an app's own model

extension CICoreMLModel {
    public var model: MLModel {
        get { guard let model = (self as? CIFilter)?.value(forKey: "inputModel") as? MLModel else { fatalError("The filter has no model yet") }; return model }
        set { (self as? CIFilter)?.setValue(newValue, forKey: "inputModel") }
    }
}
extension MLModel {
    static let filter: Void = {
        _modelPicture = { object, image, index, shares in
            guard let model = object as? MLModel, let (name, constraint) = model.modelDescription.inputDescriptionsByName.lazy.compactMap({ one in one.value.imageConstraint.map { (one.key, $0) } }).first,
                  let picture = CIContext().createCGImage(image, from: image.extent),
                  let input = try? MLDictionaryFeatureProvider(dictionary: [name: MLFeatureValue(cgImage: picture, constraint: constraint)]), let made = try? model.prediction(from: input) else { return nil }
            let names = model.modelDescription.outputDescriptionsByName.keys.sorted().filter { [.image, .multiArray].contains(made.featureValue(for: $0)?.type) }
            guard names.indices.contains(index), let value = made.featureValue(for: names[index]) else { return nil }
            if let buffer = value.imageBufferValue { return CIImage(cvPixelBuffer: buffer) }
            guard let t = value.multiArrayValue?.tensor else { return nil }
            // Up to four channels become colors, and a plain list becomes a line of points.
            let s = [Int](repeating: 1, count: max(0, 3 - t.shape.count)) + t.shape.suffix(3), (c, h, w) = (s[0], s[1], s[2]), one = h * w
            var all = [Float](repeating: 1, count: one * 4)
            for p in 0..<one {
                var v = (0..<c).map { t.p[$0 * one + p] }
                if shares, c > 1 { let top = v.max()!; v = v.map { exp($0 - top) }; let sum = v.reduce(0, +); v = v.map { $0 / sum } }
                for k in 0..<3 { all[p * 4 + k] = c == 1 ? v[0] : k < c ? v[k] : 0 }
                if c >= 4 { all[p * 4 + 3] = v[3] }
            }
            if shares, c == 1 { let values = (0..<one).map { t.p[$0] }, top = values.max() ?? 0, e = values.map { exp($0 - top) }, sum = e.reduce(0, +); for p in 0..<one { for k in 0..<3 { all[p * 4 + k] = e[p] / sum } } }
            return CIImage(bitmapData: all.withUnsafeBytes { Data($0) }, bytesPerRow: w * 16, size: CGSize(width: w, height: h), format: .RGBAf, colorSpace: nil)
        }
    }()
}
