import CoreGraphics
import CoreImage
import Foundation
#if canImport(UIKit)
import UIKit
private let shrunk = NSValue(cgAffineTransform: CGAffineTransform(scaleX: 0.4, y: 0.4))
#elseif os(macOS)
private let shrunk = { let t = NSAffineTransform(); t.scale(by: 0.4); return t }()
#else
private let shrunk = CGAffineTransform(scaleX: 0.4, y: 0.4)
#endif

// Every filter of Core Image with values that show what it does, for FilterTests.swift and for
// test-apps/scripts/filter_pictures.swift, which draws the same with Apple's.

/// A picture of a field with a ball and stripes, different in every corner
let photo: CIImage = {
  let c = CGContext(data: nil, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  for i in 0..<100 { c.setFillColor(red: Double(i) / 100, green: 0.5, blue: 1 - Double(i) / 100, alpha: 1); c.fill(CGRect(x: i, y: 0, width: 1, height: 100)) }
  c.setFillColor(red: 1, green: 0.9, blue: 0.2, alpha: 1); c.fillEllipse(in: CGRect(x: 30, y: 45, width: 40, height: 40)); c.setFillColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1); for i in 0..<4 { c.fill(CGRect(x: 8 + i * 10, y: 8, width: 5, height: 24)) }; c.fill(CGRect(x: 80, y: 80, width: 14, height: 14))
  return CIImage(cgImage: c.makeImage()!)
}()
let other = CIFilter(name: "CICheckerboardGenerator", parameters: ["inputColor0": CIColor.green, "inputColor1": CIColor.blue, "inputWidth": 20])!.outputImage!.cropped(to: photo.extent)


func exampleFilter(_ name: String) -> CIFilter {
  let small: [String: Any] = ["inputCenter": CIVector(x: 50, y: 50), "inputRadius": 30, "inputTargetImage": other, "inputBackgroundImage": other, "inputMaskImage": photo, "inputMask": photo, "inputTime": 0.4, "inputExtent": CIVector(x: 0, y: 0, z: 100, w: 100), "inputImage2": other,
      "inputDisplacementImage": photo, "inputTexture": photo, "inputShadingImage": photo, "inputGradientImage": photo, "inputPaletteImage": photo, "inputSmallImage": photo, "inputPoint0": CIVector(x: 20, y: 30), "inputPoint1": CIVector(x: 80, y: 60), "inputBreakpoint0": CIVector(x: 20, y: 20), "inputBreakpoint1": CIVector(x: 60, y: 60), "inputGrowAmount": CIVector(x: 30, y: 30),
      "inputTopLeft": CIVector(x: 20, y: 90), "inputTopRight": CIVector(x: 95, y: 80), "inputBottomRight": CIVector(x: 80, y: 10), "inputBottomLeft": CIVector(x: 5, y: 20), "inputMessage": Data("Hi 1234".utf8), "inputPoint": CIVector(x: 50, y: 50), "inputSize": CIVector(x: 100, y: 70)]
  let own: [String: [String: Any]] = ["CIDroste": ["inputInsetPoint0": CIVector(x: 30, y: 30), "inputInsetPoint1": CIVector(x: 70, y: 70)], "CITextImageGenerator": ["inputText": "Hello", "inputFontSize": 40], "CIAttributedTextImageGenerator": ["inputText": NSAttributedString(string: "Hello"), "inputScaleFactor": 3],
      "CIMeshGenerator": ["inputMesh": [CIVector(x: 10, y: 10, z: 90, w: 50), CIVector(x: 90, y: 50, z: 20, w: 90)]], "CIBarcodeGenerator": ["inputBarcodeDescriptor": CIQRCodeDescriptor(payload: Data([0x40, 0x54, 0x86, 0x56, 0xC6, 0xC6, 0xF0] + (0..<12).map { $0 % 2 == 0 ? 0xEC : 0x11 }), symbolVersion: 1, maskPattern: 3, errorCorrectionLevel: .levelL)!],
      "CISourceOutCompositing": ["inputBackgroundImage": other.cropped(to: CGRect(x: 0, y: 0, width: 50, height: 100))], "CIGaussianBlur": ["inputRadius": 4], "CIMorphologyGradient": ["inputRadius": 2], "CIMorphologyMaximum": ["inputRadius": 2], "CIMorphologyMinimum": ["inputRadius": 2], "CIBokehBlur": ["inputRadius": 8], "CIBloom": ["inputRadius": 6, "inputIntensity": 1], "CIEdgeWork": ["inputRadius": 3], "CIPointillize": ["inputRadius": 5], "CICrystallize": ["inputRadius": 8], "CIDepthOfField": ["inputRadius": 6], "CIVignetteEffect": ["inputRadius": 40],
      "CITriangleKaleidoscope": ["inputSize": 60], "CIStarShineGenerator": ["inputRadius": 20], "CIAffineTile": ["inputTransform": shrunk], "CIStraightenFilter": ["inputAngle": 0.3], "CIToneCurve": ["inputPoint0": CIVector(x: 0, y: 0), "inputPoint1": CIVector(x: 0.25, y: 0.1), "inputPoint3": CIVector(x: 0.75, y: 0.9)], "CIModTransition": ["inputRadius": 20, "inputCompression": 100], "CIRippleTransition": ["inputWidth": 40, "inputScale": 20],
      "CISunbeamsGenerator": ["inputSunRadius": 15], "CILenticularHaloGenerator": ["inputHaloRadius": 30, "inputHaloWidth": 20], "CIHueSaturationValueGradient": ["inputRadius": 50], "CIPageCurlTransition": ["inputRadius": 15], "CIPageCurlWithShadowTransition": ["inputRadius": 15], "CISwipeTransition": ["inputWidth": 30], "CICopyMachineTransition": ["inputWidth": 30], "CITemperatureAndTint": ["inputTargetNeutral": CIVector(x: 3500, y: 0)], "CIHighlightShadowAdjust": ["inputShadowAmount": 0.8, "inputRadius": 0], "CIDiscBlur": ["inputRadius": 6], "CIMotionBlur": ["inputRadius": 10], "CICircularWrap": ["inputRadius": 10], "CIColorPolynomial": ["inputRedCoefficients": CIVector(x: 1, y: -1, z: 0, w: 0)],
      "CIConvolution3X3": ["inputWeights": CIVector(values: [-1, -1, -1, -1, 8, -1, -1, -1, -1], count: 9), "inputBias": 0.5], "CIHistogramDisplayFilter": ["inputHeight": 80], "CISpotLight": ["inputLightPosition": CIVector(x: 90, y: 90, z: 60), "inputLightPointsAt": CIVector(x: 50, y: 50, z: 0)], "CIUnsharpMask": ["inputRadius": 3], "CISharpenLuminance": ["inputSharpness": 2], "CIVibrance": ["inputAmount": 1], "CITorusLensDistortion": ["inputWidth": 20], "CIKMeans": ["inputCount": 8], "CIRadialGradient": ["inputRadius1": 45], "CIGaussianGradient": ["inputRadius": 50], "CITwirlDistortion": ["inputRadius": 45], "CIVortexDistortion": ["inputRadius": 45, "inputAngle": 20], "CIBumpDistortion": ["inputRadius": 45], "CILightTunnel": ["inputRotation": 1, "inputRadius": 25], "CIDocumentEnhancer": [:], "CIHoleDistortion": ["inputRadius": 15]]
      let f = CIFilter(name: name)!; f.setDefaults(); if f.inputKeys.contains("inputImage") { f.setValue(photo, forKey: "inputImage") }
      for key in f.inputKeys { if let v = small[key], name != "CIToneCurve", !(key == "inputSize" && name.contains("Triangle")) { f.setValue(v, forKey: key) } }; for (key, v) in own[name] ?? [:] where f.inputKeys.contains(key) { f.setValue(v, forKey: key) }
      if name.contains("Generator") { for (k, v) in ["inputMessage": small["inputMessage"]!, "inputWidth": name.contains("Checker") || name.contains("Stripes") ? 12 : 6] as [String: Any] where f.inputKeys.contains(k) { f.setValue(v, forKey: k) } }; if name.contains("Tile") || name.contains("Screen") || name.contains("Halftone"), f.inputKeys.contains("inputWidth") { f.setValue(name.contains("Tile") ? 40 : 6, forKey: "inputWidth") }
      if name.hasPrefix("CIColorCube") { let n = 4, cube = (0..<n * n * n).flatMap { i -> [Float] in [1 - Float(i % n) / 3, Float(i / n % n) / 3, Float(i / n / n) / 3, 1] }.withUnsafeBufferPointer { Data(buffer: $0) }; f.setValue(n, forKey: "inputCubeDimension"); for k in ["inputCubeData", "inputCube0Data", "inputCube1Data"] where f.inputKeys.contains(k) { f.setValue(cube, forKey: k) } }
      if name == "CIColorCurves" { f.setValue([Float](arrayLiteral: 0, 0, 1, 1, 1, 0).withUnsafeBufferPointer { Data(buffer: $0) }, forKey: "inputCurvesData") }
      // These take digits only
      if let digits = ["CICodabarBarcodeGenerator": "A1234B", "CIEAN13BarcodeGenerator": "590123412345", "CIInterleaved2of5BarcodeGenerator": "123456"][name] { f.setValue(Data(digits.utf8), forKey: "inputMessage") }
  return f
}
/// What is shown of a filter's picture: strips of numbers are drawn out.
func exampleShown(_ out: CIImage) -> CIImage { out.extent.height == 1 && out.extent.width < 200 ? out.transformed(by: .init(scaleX: 100 / out.extent.width, y: 100)) : out }
