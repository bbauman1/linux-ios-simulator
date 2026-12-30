import CoreGraphics
import Foundation
import simd

// Written by scripts/pixel_buffer.py. The operations of vImage.PixelBuffer for each pixel format.

extension vImage.PixelBuffer where Format == vImage.Planar8 {
  /// Without a background, the edges go on.
  public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_8? = nil, destination: vImage.PixelBuffer<Format>) {
    let (quarter, angle) = rotation.turn, flags: vImage_Flags = backgroundColor == nil ? 8 : 4
    let c = backgroundColor ?? 0; if let quarter { each(destination, sameSize: false) { vImageRotate90_Planar8($0, $1, quarter, c, quarter % 2 == 1 || backgroundColor != nil ? 4 : flags) } } else { each(destination, sameSize: false) { vImageRotate_Planar8($0, $1, nil, angle, c, flags) } }
  }
  public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_8? = nil, destination: vImage.PixelBuffer<Format>) { var t = vImage_AffineTransform_Double(a: Double(transform.a), b: Double(transform.b), c: Double(transform.c), d: Double(transform.d), tx: Double(transform.tx), ty: Double(transform.ty)); let flags: vImage_Flags = backgroundColor == nil ? 8 : 4; let c = backgroundColor ?? 0; each(destination, sameSize: false) { vImageAffineWarpD_Planar8($0, $1, nil, &t, c, flags) } }
  public func scale(destination: vImage.PixelBuffer<Format>) { each(destination, sameSize: false) { vImageScale_Planar8($0, $1, nil, 32) } }
  public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter, backgroundColor: Pixel_8? = nil, destination: vImage.PixelBuffer<Format>) {
    let flags: vImage_Flags = backgroundColor == nil ? 8 : 4, move = Float(translate), slope = Float(slope)
    let c = backgroundColor ?? 0; each(destination, sameSize: false) { direction == .horizontal ? vImageHorizontalShear_Planar8($0, $1, 0, 0, move, slope, resamplingFilter, c, flags) : vImageVerticalShear_Planar8($0, $1, 0, 0, move, slope, resamplingFilter, c, flags) }
  }
  public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) { each(destination) { axis == .horizontal ? vImageHorizontalReflect_Planar8($0, $1, 0) : vImageVerticalReflect_Planar8($0, $1, 0) } }
  public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation, backgroundColor: Pixel_8, destination: vImage.PixelBuffer<Format>) { var t = transform; let color: Pixel_8? = backgroundColor; let c = color ?? 0; each(destination, sameSize: false) { vImagePerspectiveWarp_Planar8($0, $1, nil, &t, interpolation.number, c, 4) } }
  public func convolve(with kernel: vImage.ConvolutionKernel2D<Int16>, divisor: Int32? = nil, bias: Int32? = nil, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) { let c = edgeMode.color ?? 0; each(destination) { vImageConvolveWithBias_Planar8($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), divisor ?? max(kernel.values.reduce(0) { $0 + Int32($1) }, 1), bias ?? 0, c, edgeMode.flag) } }
  public func boxConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) { let c = edgeMode.color ?? 0; each(destination) { vImageBoxConvolve_Planar8($0, $1, nil, 0, 0, UInt32(kernelSize.height), UInt32(kernelSize.width), c, edgeMode.flag) } }
  public func boxConvolved(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>) -> vImage.PixelBuffer<Format> { let out = Self(size: size); boxConvolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: out); return out }
  public func tentConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) { let c = edgeMode.color ?? 0; each(destination) { vImageTentConvolve_Planar8($0, $1, nil, 0, 0, UInt32(kernelSize.height), UInt32(kernelSize.width), c, edgeMode.flag) } }
  public func tentConvolved(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>) -> vImage.PixelBuffer<Format> { let out = Self(size: size); tentConvolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: out); return out }
  public func separableConvolve(horizontalKernel: [Float], verticalKernel: [Float], bias: Float = 0, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) { let c = edgeMode.color ?? 0; each(destination) { vImageSepConvolve_Planar8($0, $1, nil, 0, 0, horizontalKernel, UInt32(horizontalKernel.count), verticalKernel, UInt32(verticalKernel.count), bias, UInt16(c), edgeMode.flag) } }
  public func applyMorphology(operation: vImage.MorphologyOperation<UInt8>, destination: vImage.PixelBuffer<Format>) {
    let w = operation.width, h = operation.height
    each(destination) { switch operation { case .dilate(let e): vImageDilate_Planar8($0, $1, 0, 0, e.values, h, w, 0); case .erode(let e): vImageErode_Planar8($0, $1, 0, 0, e.values, h, w, 0); case .maximize: vImageMax_Planar8($0, $1, nil, 0, 0, h, w, 0); case .minimize: vImageMin_Planar8($0, $1, nil, 0, 0, h, w, 0) } }
  }
  func counts() -> [vImagePixelCount] { var h = [vImagePixelCount](repeating: 0, count: 256); own { vImageHistogramCalculation_Planar8($0, &h, 0) }; return h }
  func specify(_ h: [vImagePixelCount], _ d: Self) { each(d) { vImageHistogramSpecification_Planar8($0, $1, h, 0) } }
  public func equalizeHistogram(destination: vImage.PixelBuffer<Format>) { each(destination) { vImageEqualization_Planar8($0, $1, 0) } }
  public func contrastStretch(destination: vImage.PixelBuffer<Format>) { each(destination) { vImageContrastStretch_Planar8($0, $1, 0) } }
  public func overwriteChannels(withScalar scalar: Pixel_8) { own { vImageOverwriteChannelsWithScalar_Planar8(scalar, $0, 0) } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Planar16U>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Planar16F>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.PlanarF>) { map(destination) { $0 } }
  /// In place
  public func premultiply(alpha: vImage.PixelBuffer<Format>) { var a = alpha.planes[0]; own { vImagePremultiplyData_Planar8($0, &a, $0, 0) } }
  /// In place
  public func unpremultiply(alpha: vImage.PixelBuffer<Format>) { var a = alpha.planes[0]; own { vImageUnpremultiplyData_Planar8($0, &a, $0, 0) } }
  public func floodFill(from seed: CGPoint, newColor: Pixel_8, connectivity: vImage.FloodFillConnectivity) { let x = UInt(seed.x), y = UInt(seed.y), color: Pixel_8? = newColor; let c = color ?? 0; own { vImageFloodFill_Planar8($0, nil, x, y, c, connectivity.number, 0) } }
  public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<vImage.PlanarF>) { map(destination) { gamma($0) } }
  /// The intermediate buffer isn't needed here.
  public func applyGamma(_ gamma: vImage.Gamma, intermediateBuffer: vImage.PixelBuffer<vImage.PlanarF>? = nil, destination: vImage.PixelBuffer<vImage.Planar8>) { map(destination) { gamma($0) } }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.PlanarF>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.Planar8>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func linearInterpolate(bufferB: vImage.PixelBuffer<Format>, interpolationConstant: Float, destination: vImage.PixelBuffer<Format>) { mix(bufferB, interpolationConstant, destination) }
  /// scale * value + bias below the boundary, and (scale * value + preBias)^gamma + postBias from there on
  public func applyGamma(linearParameters: (scale: Float, bias: Float), exponentialParameters: (scale: Float, preBias: Float, gamma: Float, postBias: Float), boundary: Pixel_8, destination: vImage.PixelBuffer<Format>) { let l = linearParameters, e = exponentialParameters, edge = Float(boundary) / 255; map(destination) { $0 < edge ? l.scale * $0 + l.bias : powf(max(e.scale * $0 + e.preBias, 0), e.gamma) + e.postBias } }
  public func applyLookup(_ lookupTable: [Pixel_8], destination: vImage.PixelBuffer<vImage.Planar8>) { precondition(lookupTable.count >= 256, "The table needs 256 entries"); each(destination) { vImageTableLookUp_Planar8($0, $1, lookupTable, 0) } }
  public func applyLookup(_ lookupTable: [Pixel_16U], destination: vImage.PixelBuffer<vImage.Planar16U>) { precondition(lookupTable.count >= 256, "The table needs 256 entries"); each(destination) { vImageLookupTable_Planar8toPlanar16($0, $1, lookupTable, 0) } }
  public func applyLookup(_ lookupTable: [Pixel_F], destination: vImage.PixelBuffer<vImage.PlanarF>) { precondition(lookupTable.count >= 256, "The table needs 256 entries"); each(destination) { vImageLookupTable_Planar8toPlanarF($0, $1, lookupTable, 0) } }
  /// Each entry has its color in the last three of its numbers.
  public func applyLookup(_ lookupTable: [Pixel_8888], destination: vImage.PixelBuffer<vImage.Interleaved8x3>) { colors(lookupTable.map { ($0.1, $0.2, $0.3) }, destination) }
  /// Each entry has its color in the first three of its numbers.
  public func applyLookup(_ lookupTable: [Pixel_FFFF], destination: vImage.PixelBuffer<vImage.InterleavedFx3>) { colors(lookupTable.map { ($0.0, $0.1, $0.2) }, destination) }
  private func colors<C, D: StaticPixelFormat>(_ table: [(C, C, C)], _ d: vImage.PixelBuffer<D>) { precondition(table.count >= 256, "The table needs 256 entries"); each(d) { a, b in for y in 0..<Int(a.pointee.height) { let p = a.pointee.data + y * a.pointee.rowBytes, q = (b.pointee.data + y * b.pointee.rowBytes).assumingMemoryBound(to: C.self); for x in 0..<Int(a.pointee.width) { let c = table[Int(p.load(fromByteOffset: x, as: UInt8.self))]; q[3 * x] = c.0; q[3 * x + 1] = c.1; q[3 * x + 2] = c.2 } }; return 0 } }
  public func multiply(by value: Int, divisor: Int, preBias: Int = 0, postBias: Int = 0, destination: vImage.PixelBuffer<vImage.Planar8>) { let table = (0...255).map { v in UInt8(min(max((Double((v + preBias) * value + postBias) / Double(divisor)).rounded(), 0), 255)) }; applyLookup(table, destination: destination) }
}

extension vImage.PixelBuffer where Format == vImage.Planar16U {
  public func scale(destination: vImage.PixelBuffer<Format>) { each(destination, sameSize: false) { vImageScale_Planar16U($0, $1, nil, 32) } }
  public func shear(direction: vImage.ShearDirection, translate: Float, slope: Float, resamplingFilter: ResamplingFilter, backgroundColor: Pixel_16U? = nil, destination: vImage.PixelBuffer<Format>) {
    let flags: vImage_Flags = backgroundColor == nil ? 8 : 4, move = Float(translate), slope = Float(slope)
    let c = backgroundColor ?? 0; each(destination, sameSize: false) { direction == .horizontal ? vImageHorizontalShear_Planar16U($0, $1, 0, 0, move, slope, resamplingFilter, c, flags) : vImageVerticalShear_Planar16U($0, $1, 0, 0, move, slope, resamplingFilter, c, flags) }
  }
  public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) { each(destination) { axis == .horizontal ? vImageHorizontalReflect_Planar16U($0, $1, 0) : vImageVerticalReflect_Planar16U($0, $1, 0) } }
  public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation, backgroundColor: Pixel_16U, destination: vImage.PixelBuffer<Format>) { var t = transform; let color: Pixel_16U? = backgroundColor; let c = color ?? 0; each(destination, sameSize: false) { vImagePerspectiveWarp_Planar16U($0, $1, nil, &t, interpolation.number, c, 4) } }
  public func separableConvolve(horizontalKernel: [Float], verticalKernel: [Float], bias: Float = 0, edgeMode: vImage.EdgeMode<Pixel_16U>, destination: vImage.PixelBuffer<Format>) { let c = edgeMode.color ?? 0; each(destination) { vImageSepConvolve_Planar16U($0, $1, nil, 0, 0, horizontalKernel, UInt32(horizontalKernel.count), verticalKernel, UInt32(verticalKernel.count), bias, c, edgeMode.flag) } }
  public func overwriteChannels(withScalar scalar: Pixel_16U) { own { vImageOverwriteChannelsWithScalar_Planar16U(scalar, $0, 0) } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Planar8>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Planar16F>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.PlanarF>) { map(destination) { $0 } }
  public func floodFill(from seed: CGPoint, newColor: Pixel_16U, connectivity: vImage.FloodFillConnectivity) { let x = UInt(seed.x), y = UInt(seed.y), color: Pixel_16U? = newColor; let c = color ?? 0; own { vImageFloodFill_Planar16U($0, nil, x, y, c, connectivity.number, 0) } }
  public func applyLookup(_ lookupTable: [Pixel_16U], destination: vImage.PixelBuffer<vImage.Planar16U>) { precondition(lookupTable.count >= 65536, "The table needs 65,536 entries"); each(destination) { vImageLookupTable_Planar16($0, $1, lookupTable, 0) } }
}

extension vImage.PixelBuffer where Format == vImage.Planar16F {
  /// Without a background, the edges go on.
  public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_16F? = nil, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
    let (quarter, angle) = rotation.turn, flags: vImage_Flags = backgroundColor == nil ? 8 : 4
    let c = backgroundColor ?? 0; if let quarter { each(destination, sameSize: false) { vImageRotate90_Planar16F($0, $1, quarter, c, quarter % 2 == 1 || backgroundColor != nil ? 4 : flags) } } else { each(destination, sameSize: false) { vImageRotate_Planar16F($0, $1, nil, angle, c, flags) } }
  }
  public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_16F? = nil, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) { var t = vImage_AffineTransform_Double(a: Double(transform.a), b: Double(transform.b), c: Double(transform.c), d: Double(transform.d), tx: Double(transform.tx), ty: Double(transform.ty)); let flags: vImage_Flags = backgroundColor == nil ? 8 : 4; let c = backgroundColor ?? 0; each(destination, sameSize: false) { vImageAffineWarpD_Planar16F($0, $1, nil, &t, c, flags) } }
  public func scale(useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) { each(destination, sameSize: false) { vImageScale_Planar16F($0, $1, nil, 32) } }
  public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter, backgroundColor: Pixel_16F? = nil, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
    let flags: vImage_Flags = backgroundColor == nil ? 8 : 4, move = Float(translate), slope = Float(slope)
    let c = backgroundColor ?? 0; each(destination, sameSize: false) { direction == .horizontal ? vImageHorizontalShear_Planar16F($0, $1, 0, 0, move, slope, resamplingFilter, c, flags) : vImageVerticalShear_Planar16F($0, $1, 0, 0, move, slope, resamplingFilter, c, flags) }
  }
  public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) { each(destination) { axis == .horizontal ? vImageHorizontalReflect_Planar16F($0, $1, 0) : vImageVerticalReflect_Planar16F($0, $1, 0) } }
  public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation, backgroundColor: Pixel_16F, destination: vImage.PixelBuffer<Format>) { var t = transform; let color: Pixel_16F? = backgroundColor; let c = color ?? 0; each(destination, sameSize: false) { vImagePerspectiveWarp_Planar16F($0, $1, nil, &t, interpolation.number, c, 4) } }
  public func convolve(with kernel: vImage.ConvolutionKernel2D<Float>, bias: Float? = nil, edgeMode: vImage.EdgeMode<Pixel_16F>, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) { let c = edgeMode.color ?? 0; each(destination) { vImageConvolveWithBias_Planar16F($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), bias ?? 0, c, edgeMode.flag) } }
  public func separableConvolve(horizontalKernel: [Float], verticalKernel: [Float], bias: Float = 0, edgeMode: vImage.EdgeMode<Pixel_16F>, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) { let c = edgeMode.color ?? 0; each(destination) { vImageSepConvolve_Planar16F($0, $1, nil, 0, 0, horizontalKernel, UInt32(horizontalKernel.count), verticalKernel, UInt32(verticalKernel.count), bias, c, edgeMode.flag) } }
  public func overwriteChannels(withScalar scalar: Pixel_16F) { own { vImageOverwriteChannelsWithScalar_Planar16F(scalar, $0, 0) } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Planar8>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Planar16U>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.PlanarF>) { map(destination) { $0 } }
}

extension vImage.PixelBuffer where Format == vImage.PlanarF {
  /// Without a background, the edges go on.
  public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_F? = nil, destination: vImage.PixelBuffer<Format>) {
    let (quarter, angle) = rotation.turn, flags: vImage_Flags = backgroundColor == nil ? 8 : 4
    let c = backgroundColor ?? 0; if let quarter { each(destination, sameSize: false) { vImageRotate90_PlanarF($0, $1, quarter, c, quarter % 2 == 1 || backgroundColor != nil ? 4 : flags) } } else { each(destination, sameSize: false) { vImageRotate_PlanarF($0, $1, nil, angle, c, flags) } }
  }
  public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_F? = nil, destination: vImage.PixelBuffer<Format>) { var t = vImage_AffineTransform_Double(a: Double(transform.a), b: Double(transform.b), c: Double(transform.c), d: Double(transform.d), tx: Double(transform.tx), ty: Double(transform.ty)); let flags: vImage_Flags = backgroundColor == nil ? 8 : 4; let c = backgroundColor ?? 0; each(destination, sameSize: false) { vImageAffineWarpD_PlanarF($0, $1, nil, &t, c, flags) } }
  public func scale(destination: vImage.PixelBuffer<Format>) { each(destination, sameSize: false) { vImageScale_PlanarF($0, $1, nil, 32) } }
  public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter, backgroundColor: Pixel_F? = nil, destination: vImage.PixelBuffer<Format>) {
    let flags: vImage_Flags = backgroundColor == nil ? 8 : 4, move = Float(translate), slope = Float(slope)
    let c = backgroundColor ?? 0; each(destination, sameSize: false) { direction == .horizontal ? vImageHorizontalShear_PlanarF($0, $1, 0, 0, move, slope, resamplingFilter, c, flags) : vImageVerticalShear_PlanarF($0, $1, 0, 0, move, slope, resamplingFilter, c, flags) }
  }
  public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) { each(destination) { axis == .horizontal ? vImageHorizontalReflect_PlanarF($0, $1, 0) : vImageVerticalReflect_PlanarF($0, $1, 0) } }
  public func convolve(with kernel: vImage.ConvolutionKernel2D<Float>, bias: Float? = nil, edgeMode: vImage.EdgeMode<Pixel_F>, destination: vImage.PixelBuffer<Format>) { let c = edgeMode.color ?? 0; each(destination) { vImageConvolveWithBias_PlanarF($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), bias ?? 0, c, edgeMode.flag) } }
  public func separableConvolve(horizontalKernel: [Float], verticalKernel: [Float], bias: Float = 0, edgeMode: vImage.EdgeMode<Pixel_F>, destination: vImage.PixelBuffer<Format>) { let c = edgeMode.color ?? 0; each(destination) { vImageSepConvolve_PlanarF($0, $1, nil, 0, 0, horizontalKernel, UInt32(horizontalKernel.count), verticalKernel, UInt32(verticalKernel.count), bias, c, edgeMode.flag) } }
  public func applyMorphology(operation: vImage.MorphologyOperation<Float>, destination: vImage.PixelBuffer<Format>) {
    let w = operation.width, h = operation.height
    each(destination) { switch operation { case .dilate(let e): vImageDilate_PlanarF($0, $1, 0, 0, e.values, h, w, 0); case .erode(let e): vImageErode_PlanarF($0, $1, 0, 0, e.values, h, w, 0); case .maximize: vImageMax_PlanarF($0, $1, nil, 0, 0, h, w, 0); case .minimize: vImageMin_PlanarF($0, $1, nil, 0, 0, h, w, 0) } }
  }
  func counts(_ n: Int) -> [vImagePixelCount] { var h = [vImagePixelCount](repeating: 0, count: n); own { vImageHistogramCalculation_PlanarF($0, &h, UInt32(n), 0, 1, 0) }; return h }
  func specify(_ h: [vImagePixelCount], _ d: Self) { each(d) { vImageHistogramSpecification_PlanarF($0, $1, nil, h, UInt32(h.count), 0, 1, 0) } }
  public func equalizeHistogram(binCount: Int, destination: vImage.PixelBuffer<Format>) { each(destination) { vImageEqualization_PlanarF($0, $1, nil, UInt32(binCount), 0, 1, 0) } }
  public func contrastStretch(binCount: Int, destination: vImage.PixelBuffer<Format>) { each(destination) { vImageContrastStretch_PlanarF($0, $1, nil, UInt32(binCount), 0, 1, 0) } }
  public func overwriteChannels(withScalar scalar: Pixel_F) { own { vImageOverwriteChannelsWithScalar_PlanarF(scalar, $0, 0) } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Planar8>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Planar16U>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Planar16F>) { map(destination) { $0 } }
  /// In place
  public func premultiply(alpha: vImage.PixelBuffer<Format>) { var a = alpha.planes[0]; own { vImagePremultiplyData_PlanarF($0, &a, $0, 0) } }
  /// In place
  public func unpremultiply(alpha: vImage.PixelBuffer<Format>) { var a = alpha.planes[0]; own { vImageUnpremultiplyData_PlanarF($0, &a, $0, 0) } }
  public func clip(to range: ClosedRange<Float>, destination: vImage.PixelBuffer<Format>) { map(destination) { min(max($0, range.lowerBound), range.upperBound) } }
  /// 1 where a value is above the threshold, and 0 elsewhere
  public func colorThreshold(_ threshold: Float, destination: vImage.PixelBuffer<Format>) { map(destination) { $0 > threshold ? 1 : 0 } }
  public func linearInterpolate(bufferB: vImage.PixelBuffer<Format>, interpolationConstant: Float, destination: vImage.PixelBuffer<Format>) { mix(bufferB, interpolationConstant, destination) }
  public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<vImage.PlanarF>) { map(destination) { gamma($0) } }
  public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<vImage.Planar8>) { map(destination) { gamma($0) } }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.PlanarF>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.Planar8>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  /// scale * value + bias below the boundary, and (scale * value + preBias)^gamma + postBias from there on
  public func applyGamma(linearParameters: (scale: Float, bias: Float), exponentialParameters: (scale: Float, preBias: Float, gamma: Float, postBias: Float), boundary: Float, destination: vImage.PixelBuffer<Format>) { let l = linearParameters, e = exponentialParameters; map(destination) { $0 < boundary ? l.scale * $0 + l.bias : powf(max(e.scale * $0 + e.preBias, 0), e.gamma) + e.postBias } }
  /// Values between two entries are interpolated.
  public func applyLookup(_ lookupTable: [Pixel_F], destination: vImage.PixelBuffer<vImage.PlanarF>) { each(destination) { vImageInterpolatedLookupTable_PlanarF($0, $1, lookupTable, UInt(lookupTable.count), 1, 0, 0) } }
  public func multiply(by value: Float, preBias: Float = 0, postBias: Float = 0, destination: vImage.PixelBuffer<vImage.PlanarF>) { map(destination) { ($0 + preBias) * value + postBias } }
}

extension vImage.PixelBuffer where Format == vImage.Interleaved8x2 {
  public func scale(destination: vImage.PixelBuffer<Format>) { each(destination, sameSize: false) { vImageScale_CbCr8($0, $1, nil, 32) } }
  public func shear(direction: vImage.ShearDirection, translate: Float, slope: Float, resamplingFilter: ResamplingFilter, backgroundColor: Pixel_88? = nil, destination: vImage.PixelBuffer<Format>) {
    let flags: vImage_Flags = backgroundColor == nil ? 8 : 4, move = Float(translate), slope = Float(slope)
    let c: Pixel_88 = backgroundColor ?? (0, 0); components(c, UInt8.self) { back in each(destination, sameSize: false) { direction == .horizontal ? vImageHorizontalShear_CbCr8($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) : vImageVerticalShear_CbCr8($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) } }
  }
  public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.Planar8>]) { split(planarDestinationBuffers) }
  public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.Planar8>]) { join(planarSourceBuffers) }
  public init(planarBuffers: [vImage.PixelBuffer<vImage.Planar8>]) { self.init(size: planarBuffers[0].size); join(planarBuffers) }
  public func planarBuffers() -> [vImage.PixelBuffer<vImage.Planar8>] { let out = (0..<2).map { _ in vImage.PixelBuffer<vImage.Planar8>(size: size) }; split(out); return out }
  public func extractChannel(at channelIndex: Int, destination: vImage.PixelBuffer<vImage.Planar8>) { precondition((0..<2).contains(channelIndex), "There is no such channel"); pick(destination, [channelIndex], full: 0) }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Ux2>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Fx2>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx2>) { map(destination) { $0 } }
  public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<vImage.InterleavedFx2>) { map(destination) { gamma($0) } }
  /// The intermediate buffer isn't needed here.
  public func applyGamma(_ gamma: vImage.Gamma, intermediateBuffer: vImage.PixelBuffer<vImage.InterleavedFx2>? = nil, destination: vImage.PixelBuffer<vImage.Interleaved8x2>) { map(destination) { gamma($0) } }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.InterleavedFx2>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.Interleaved8x2>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func linearInterpolate(bufferB: vImage.PixelBuffer<Format>, interpolationConstant: Float, destination: vImage.PixelBuffer<Format>) { mix(bufferB, interpolationConstant, destination) }
}

extension vImage.PixelBuffer where Format == vImage.Interleaved8x3 {
  public func histogram() -> Histogram888 { let h = planar().map { $0.counts() }; return (h[0], h[1], h[2]) }
  public func specifyHistogram(_ histogram: Histogram888, destination: vImage.PixelBuffer<Format>) { let h = [histogram.0, histogram.1, histogram.2]; let all = planar(); for (a, h) in zip(all, h) { a.specify(h, a) }; destination.join(all) }
  private func planar() -> [vImage.PixelBuffer<vImage.Planar8>] { let out = (0..<3).map { _ in vImage.PixelBuffer<vImage.Planar8>(size: size) }; split(out); return out }
  public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.Planar8>]) { split(planarDestinationBuffers) }
  public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.Planar8>]) { join(planarSourceBuffers) }
  public init(planarBuffers: [vImage.PixelBuffer<vImage.Planar8>]) { self.init(size: planarBuffers[0].size); join(planarBuffers) }
  public func planarBuffers() -> [vImage.PixelBuffer<vImage.Planar8>] { let out = (0..<3).map { _ in vImage.PixelBuffer<vImage.Planar8>(size: size) }; split(out); return out }
  public func extractChannel(at channelIndex: Int, destination: vImage.PixelBuffer<vImage.Planar8>) { precondition((0..<3).contains(channelIndex), "There is no such channel"); pick(destination, [channelIndex], full: 0) }
  public func deinterleave(destination: vImage.PixelBuffer<vImage.Planar8x3>) { split(destination.parts) }
  public func permuteChannels(to permuteMap: (UInt8, UInt8, UInt8), destination: vImage.PixelBuffer<Format>) { pick(destination, [Int(permuteMap.0), Int(permuteMap.1), Int(permuteMap.2)], full: 255) }
  public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx3>) { map(destination) { $0 } }
  /// The alpha is full.
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x4>, channelOrdering: vImage.ChannelOrdering) { pick(destination, channelOrdering == .ARGB ? [nil, 0, 1, 2] : [0, 1, 2, nil], full: 255) }
  public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<vImage.InterleavedFx3>) { map(destination) { gamma($0) } }
  /// The intermediate buffer isn't needed here.
  public func applyGamma(_ gamma: vImage.Gamma, intermediateBuffer: vImage.PixelBuffer<vImage.InterleavedFx3>? = nil, destination: vImage.PixelBuffer<vImage.Interleaved8x3>) { map(destination) { gamma($0) } }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.InterleavedFx3>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.Interleaved8x3>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func linearInterpolate(bufferB: vImage.PixelBuffer<Format>, interpolationConstant: Float, destination: vImage.PixelBuffer<Format>) { mix(bufferB, interpolationConstant, destination) }
}

extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
  /// Without a background, the edges go on.
  public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_8888? = nil, destination: vImage.PixelBuffer<Format>) {
    let (quarter, angle) = rotation.turn, flags: vImage_Flags = backgroundColor == nil ? 8 : 4
    let c: Pixel_8888 = backgroundColor ?? (0, 0, 0, 0); components(c, UInt8.self) { back in if let quarter { each(destination, sameSize: false) { vImageRotate90_ARGB8888($0, $1, quarter, back, quarter % 2 == 1 || backgroundColor != nil ? 4 : flags) } } else { each(destination, sameSize: false) { vImageRotate_ARGB8888($0, $1, nil, angle, back, flags) } } }
  }
  public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_8888? = nil, destination: vImage.PixelBuffer<Format>) { var t = vImage_AffineTransform_Double(a: Double(transform.a), b: Double(transform.b), c: Double(transform.c), d: Double(transform.d), tx: Double(transform.tx), ty: Double(transform.ty)); let flags: vImage_Flags = backgroundColor == nil ? 8 : 4; let c: Pixel_8888 = backgroundColor ?? (0, 0, 0, 0); components(c, UInt8.self) { back in each(destination, sameSize: false) { vImageAffineWarpD_ARGB8888($0, $1, nil, &t, back, flags) } } }
  public func scale(destination: vImage.PixelBuffer<Format>) { each(destination, sameSize: false) { vImageScale_ARGB8888($0, $1, nil, 32) } }
  public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter, backgroundColor: Pixel_8888? = nil, destination: vImage.PixelBuffer<Format>) {
    let flags: vImage_Flags = backgroundColor == nil ? 8 : 4, move = Float(translate), slope = Float(slope)
    let c: Pixel_8888 = backgroundColor ?? (0, 0, 0, 0); components(c, UInt8.self) { back in each(destination, sameSize: false) { direction == .horizontal ? vImageHorizontalShear_ARGB8888($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) : vImageVerticalShear_ARGB8888($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) } }
  }
  public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) { each(destination) { axis == .horizontal ? vImageHorizontalReflect_ARGB8888($0, $1, 0) : vImageVerticalReflect_ARGB8888($0, $1, 0) } }
  public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation, backgroundColor: Pixel_8888, destination: vImage.PixelBuffer<Format>) { var t = transform; let color: Pixel_8888? = backgroundColor; let c: Pixel_8888 = color ?? (0, 0, 0, 0); components(c, UInt8.self) { back in each(destination, sameSize: false) { vImagePerspectiveWarp_ARGB8888($0, $1, nil, &t, interpolation.number, UnsafeMutablePointer(mutating: back), 4) } } }
  public func convolve(with kernel: vImage.ConvolutionKernel2D<Int16>, divisor: Int32? = nil, bias: Int32? = nil, edgeMode: vImage.EdgeMode<Pixel_8888>, destination: vImage.PixelBuffer<Format>) { let c: Pixel_8888 = edgeMode.color ?? (0, 0, 0, 0); components(c, UInt8.self) { back in each(destination) { vImageConvolveWithBias_ARGB8888($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), divisor ?? max(kernel.values.reduce(0) { $0 + Int32($1) }, 1), bias ?? 0, back, edgeMode.flag) } } }
  public func convolve(with kernel: vImage.ConvolutionKernel2D<Float>, bias: Float? = nil, edgeMode: vImage.EdgeMode<Pixel_8888>, destination: vImage.PixelBuffer<Format>) { let c: Pixel_8888 = edgeMode.color ?? (0, 0, 0, 0); components(c, UInt8.self) { back in each(destination) { vImageConvolveFloatKernel_ARGB8888($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), bias ?? 0, back, edgeMode.flag) } } }
  /// A kernel for each channel. They have to be equally large.
  public func convolve(with kernels: (vImage.ConvolutionKernel2D<Int16>, vImage.ConvolutionKernel2D<Int16>, vImage.ConvolutionKernel2D<Int16>, vImage.ConvolutionKernel2D<Int16>), divisors: (Int32, Int32, Int32, Int32)? = nil, biases: (Int32, Int32, Int32, Int32) = (0, 0, 0, 0), edgeMode: vImage.EdgeMode<Pixel_8888>, destination: vImage.PixelBuffer<Format>) {
    let all = [kernels.0, kernels.1, kernels.2, kernels.3], h = all[0].height, w = all[0].width; precondition(all.allSatisfy { $0.height == h && $0.width == w }, "The kernels have different sizes")
    let d = divisors.map { [$0.0, $0.1, $0.2, $0.3] } ?? all.map { max($0.values.reduce(0) { $0 + Int32($1) }, 1) }, b = [biases.0, biases.1, biases.2, biases.3], n = Int(w * h), flat = all.flatMap(\.values)
    let c: Pixel_8888 = edgeMode.color ?? (0, 0, 0, 0); components(c, UInt8.self) { back in flat.withUnsafeBufferPointer { v in var p: [UnsafePointer<Int16>?] = (0..<4).map { v.baseAddress! + $0 * n }; each(destination) { vImageConvolveMultiKernel_ARGB8888($0, $1, nil, 0, 0, &p, UInt32(h), UInt32(w), d, b, back, edgeMode.flag) } } }
  }
  public func boxConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8888>, destination: vImage.PixelBuffer<Format>) { let c: Pixel_8888 = edgeMode.color ?? (0, 0, 0, 0); components(c, UInt8.self) { back in each(destination) { vImageBoxConvolve_ARGB8888($0, $1, nil, 0, 0, UInt32(kernelSize.height), UInt32(kernelSize.width), back, edgeMode.flag) } } }
  public func boxConvolved(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8888>) -> vImage.PixelBuffer<Format> { let out = Self(size: size); boxConvolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: out); return out }
  public func tentConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8888>, destination: vImage.PixelBuffer<Format>) { let c: Pixel_8888 = edgeMode.color ?? (0, 0, 0, 0); components(c, UInt8.self) { back in each(destination) { vImageTentConvolve_ARGB8888($0, $1, nil, 0, 0, UInt32(kernelSize.height), UInt32(kernelSize.width), back, edgeMode.flag) } } }
  public func tentConvolved(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8888>) -> vImage.PixelBuffer<Format> { let out = Self(size: size); tentConvolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: out); return out }
  public func separableConvolve(horizontalKernel: [Float], verticalKernel: [Float], bias: Float = 0, edgeMode: vImage.EdgeMode<Pixel_8888>, destination: vImage.PixelBuffer<Format>) { let c: Pixel_8888 = edgeMode.color ?? (0, 0, 0, 0); components(c, UInt8.self) { back in each(destination) { vImageSepConvolve_ARGB8888($0, $1, nil, 0, 0, horizontalKernel, UInt32(horizontalKernel.count), verticalKernel, UInt32(verticalKernel.count), bias, back, edgeMode.flag) } } }
  public func applyMorphology(operation: vImage.MorphologyOperation<UInt8>, destination: vImage.PixelBuffer<Format>) {
    let w = operation.width, h = operation.height
    each(destination) { switch operation { case .dilate(let e): vImageDilate_ARGB8888($0, $1, 0, 0, e.values, h, w, 0); case .erode(let e): vImageErode_ARGB8888($0, $1, 0, 0, e.values, h, w, 0); case .maximize: vImageMax_ARGB8888($0, $1, nil, 0, 0, h, w, 0); case .minimize: vImageMin_ARGB8888($0, $1, nil, 0, 0, h, w, 0) } }
  }
  public func equalizeHistogram(destination: vImage.PixelBuffer<Format>) { each(destination) { vImageEqualization_ARGB8888($0, $1, 0) } }
  public func contrastStretch(destination: vImage.PixelBuffer<Format>) { each(destination) { vImageContrastStretch_ARGB8888($0, $1, 0) } }
  public func histogram() -> Histogram8888 { let h = planar().map { $0.counts() }; return (h[0], h[1], h[2], h[3]) }
  public func specifyHistogram(_ histogram: Histogram8888, destination: vImage.PixelBuffer<Format>) { let h = [histogram.0, histogram.1, histogram.2, histogram.3]; let all = planar(); for (a, h) in zip(all, h) { a.specify(h, a) }; destination.join(all) }
  private func planar() -> [vImage.PixelBuffer<vImage.Planar8>] { let out = (0..<4).map { _ in vImage.PixelBuffer<vImage.Planar8>(size: size) }; split(out); return out }
  public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.Planar8>]) { split(planarDestinationBuffers) }
  public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.Planar8>]) { join(planarSourceBuffers) }
  public init(planarBuffers: [vImage.PixelBuffer<vImage.Planar8>]) { self.init(size: planarBuffers[0].size); join(planarBuffers) }
  public func planarBuffers() -> [vImage.PixelBuffer<vImage.Planar8>] { let out = (0..<4).map { _ in vImage.PixelBuffer<vImage.Planar8>(size: size) }; split(out); return out }
  public func extractChannel(at channelIndex: Int, destination: vImage.PixelBuffer<vImage.Planar8>) { precondition((0..<4).contains(channelIndex), "There is no such channel"); pick(destination, [channelIndex], full: 0) }
  public func deinterleave(destination: vImage.PixelBuffer<vImage.Planar8x4>) { split(destination.parts) }
  public func permuteChannels(to permuteMap: (UInt8, UInt8, UInt8, UInt8), destination: vImage.PixelBuffer<Format>) { pick(destination, [Int(permuteMap.0), Int(permuteMap.1), Int(permuteMap.2), Int(permuteMap.3)], full: 255) }
  /// The numbers of the channels to replace, from 0 to 3
  public func overwriteChannels(_ channels: [UInt8], withPixel pixel: Pixel_8888, destination: vImage.PixelBuffer<Format>) { let mask = channels.reduce(UInt8(0)) { $0 | 8 >> $1 }; components(pixel, UInt8.self) { p in each(destination) { vImageOverwriteChannelsWithPixel_ARGB8888(p, $0, $1, mask, 0) } } }
  public func overwriteChannels(_ channels: [UInt8], withScalar scalar: Pixel_8, destination: vImage.PixelBuffer<Format>) { let mask = channels.reduce(UInt8(0)) { $0 | 8 >> $1 }; each(destination) { vImageOverwriteChannelsWithScalar_ARGB8888(scalar, $0, $1, mask, 0) } }
  public func overwriteChannels(_ channels: [UInt8], withPlanarBuffer planarBuffer: vImage.PixelBuffer<vImage.Planar8>, destination: vImage.PixelBuffer<Format>) { let mask = channels.reduce(UInt8(0)) { $0 | 8 >> $1 }; var new = planarBuffer.planes[0]; each(destination) { vImageOverwriteChannels_ARGB8888(&new, $0, $1, mask, 0) } }
  public func overwriteChannels(_ channels: [UInt8], withInterleavedBuffer interleavedBuffer: vImage.PixelBuffer<Format>, destination: vImage.PixelBuffer<Format>) { let mask = channels.reduce(UInt8(0)) { $0 | 8 >> $1 }; var new = interleavedBuffer.planes[0]; each(destination) { vImageSelectChannels_ARGB8888(&new, $0, $1, mask, 0) } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Ux4>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Fx4>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx4>) { map(destination) { $0 } }
  /// Without its alpha
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x3>, channelOrdering: vImage.ChannelOrdering) { pick(destination, channelOrdering == .ARGB ? [1, 2, 3] : [0, 1, 2], full: 0) }
  /// Puts the picture on a color. The color has its channels in the picture's order.
  public func flatten(channelOrdering: vImage.ChannelOrdering, backgroundColor: Pixel_8888, isPremultiplied: Bool, destination: vImage.PixelBuffer<vImage.Interleaved8x3>) {
    let c = backgroundColor, color = [c.0, c.1, c.2, c.3]
    each(destination) { channelOrdering == .ARGB ? vImageFlatten_ARGB8888ToRGB888($0, $1, color, isPremultiplied, 0) : vImageFlatten_RGBA8888ToRGB888($0, $1, color, isPremultiplied, 0) }
  }
  /// From video with a plane of brightness and one of colors. The alpha comes first and is full.
  public func convert(lumaSource: vImage.PixelBuffer<vImage.Planar8>, chromaSource: vImage.PixelBuffer<vImage.Interleaved8x2>, conversionInfo: vImage_YpCbCrToARGB) { var info = conversionInfo, color = chromaSource.planes[0]; lumaSource.each(self) { vImageConvert_420Yp8_CbCr8ToARGB8888($0, &color, $1, &info, nil, 255, 0) } }
  public init(lumaSource: vImage.PixelBuffer<vImage.Planar8>, chromaSource: vImage.PixelBuffer<vImage.Interleaved8x2>, conversionInfo: vImage_YpCbCrToARGB) { self.init(size: lumaSource.size); convert(lumaSource: lumaSource, chromaSource: chromaSource, conversionInfo: conversionInfo) }
  /// In place
  public func premultiply(channelOrdering: vImage.ChannelOrdering) { own { channelOrdering == .ARGB ? vImagePremultiplyData_ARGB8888($0, $0, 0) : vImagePremultiplyData_RGBA8888($0, $0, 0) } }
  /// In place
  public func unpremultiply(channelOrdering: vImage.ChannelOrdering) { own { channelOrdering == .ARGB ? vImageUnpremultiplyData_ARGB8888($0, $0, 0) : vImageUnpremultiplyData_RGBA8888($0, $0, 0) } }
  /// Puts the top layer on this one. The alpha comes first.
  public func alphaComposite(_ mode: vImage.CompositeMode<Pixel_8>, topLayer: vImage.PixelBuffer<Format>, destination: vImage.PixelBuffer<Format>) {
    var top = topLayer.planes[0]; precondition(topLayer.size == size, "The layers have different sizes")
    each(destination) { switch mode { case .nonpremultiplied: vImageAlphaBlend_ARGB8888(&top, $0, $1, 0); case .premultiplied: vImagePremultipliedAlphaBlend_ARGB8888(&top, $0, $1, 0); case .nonpremultipliedToPremultiplied: vImageAlphaBlend_NonpremultipliedToPremultiplied_ARGB8888(&top, $0, $1, 0); case .premultipliedWithConstantAlpha(let a): vImagePremultipliedConstAlphaBlend_ARGB8888(&top, a, $0, $1, 0) } }
  }
  /// The alpha comes last.
  public func premultipliedAlphaBlend(_ mode: vImage.BlendMode, topLayer: vImage.PixelBuffer<Format>, destination: vImage.PixelBuffer<Format>) {
    var top = topLayer.planes[0]; precondition(topLayer.size == size, "The layers have different sizes")
    each(destination) { switch mode { case .darken: vImagePremultipliedAlphaBlendDarken_RGBA8888(&top, $0, $1, 0); case .lighten: vImagePremultipliedAlphaBlendLighten_RGBA8888(&top, $0, $1, 0); case .multiply: vImagePremultipliedAlphaBlendMultiply_RGBA8888(&top, $0, $1, 0); case .screen: vImagePremultipliedAlphaBlendScreen_RGBA8888(&top, $0, $1, 0) } }
  }
  public func floodFill(from seed: CGPoint, newColor: Pixel_8888, connectivity: vImage.FloodFillConnectivity) { let x = UInt(seed.x), y = UInt(seed.y), color: Pixel_8888? = newColor; let c: Pixel_8888 = color ?? (0, 0, 0, 0); components(c, UInt8.self) { back in own { vImageFloodFill_ARGB8888($0, nil, x, y, UnsafeMutablePointer(mutating: back), connectivity.number, 0) } } }
  public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<vImage.InterleavedFx4>) { map(destination) { gamma($0) } }
  /// The intermediate buffer isn't needed here.
  public func applyGamma(_ gamma: vImage.Gamma, intermediateBuffer: vImage.PixelBuffer<vImage.InterleavedFx4>? = nil, destination: vImage.PixelBuffer<vImage.Interleaved8x4>) { map(destination) { gamma($0) } }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.InterleavedFx4>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.Interleaved8x4>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func linearInterpolate(bufferB: vImage.PixelBuffer<Format>, interpolationConstant: Float, destination: vImage.PixelBuffer<Format>) { mix(bufferB, interpolationConstant, destination) }
  /// Channels without a table stay.
  public func applyLookup(alphaTable: [Pixel_8]?, redTable: [Pixel_8]?, greenTable: [Pixel_8]?, blueTable: [Pixel_8]?, destination: vImage.PixelBuffer<vImage.Interleaved8x4>) {
    let same = (0...255).map(UInt8.init), a = alphaTable ?? same, r = redTable ?? same, g = greenTable ?? same, b = blueTable ?? same; each(destination) { vImageTableLookUp_ARGB8888($0, $1, a, r, g, b, 0) }
  }
  public func multiply(by matrix: (Int, Int, Int, Int), divisor: Int, preBias: (Int, Int, Int, Int) = (0, 0, 0, 0), postBias: Int = 0, destination: vImage.PixelBuffer<vImage.Planar8>) { let m = [matrix.0, matrix.1, matrix.2, matrix.3].map { Int16($0) }, pre = [preBias.0, preBias.1, preBias.2, preBias.3].map { Int16($0) }; each(destination) { vImageMatrixMultiply_ARGB8888ToPlanar8($0, $1, m, Int32(divisor), pre, Int32(postBias), 0) } }
  public func multiply<Matrix: AccelerateMatrixBuffer>(by matrix: Matrix, divisor: Int, preBias: (Int, Int, Int, Int) = (0, 0, 0, 0), postBias: (Int, Int, Int, Int) = (0, 0, 0, 0), destination: vImage.PixelBuffer<vImage.Interleaved8x4>) where Matrix.Element == Int16 { let m = entries(matrix, 4, 4), pre = [preBias.0, preBias.1, preBias.2, preBias.3].map { Int16($0) }, post = [postBias.0, postBias.1, postBias.2, postBias.3].map { Int32($0) }; each(destination) { vImageMatrixMultiply_ARGB8888($0, $1, m, Int32(divisor), pre, post, 0) } }
}

extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux2 {
  public func scale(destination: vImage.PixelBuffer<Format>) { each(destination, sameSize: false) { vImageScale_CbCr16U($0, $1, nil, 32) } }
  public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter, backgroundColor: Pixel_16U16U? = nil, destination: vImage.PixelBuffer<Format>) {
    let flags: vImage_Flags = backgroundColor == nil ? 8 : 4, move = Float(translate), slope = Float(slope)
    let c: Pixel_16U16U = backgroundColor ?? (0, 0); components(c, UInt16.self) { back in each(destination, sameSize: false) { direction == .horizontal ? vImageHorizontalShear_CbCr16U($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) : vImageVerticalShear_CbCr16U($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) } }
  }
  public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.Planar16U>]) { split(planarDestinationBuffers) }
  public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.Planar16U>]) { join(planarSourceBuffers) }
  public init(planarBuffers: [vImage.PixelBuffer<vImage.Planar16U>]) { self.init(size: planarBuffers[0].size); join(planarBuffers) }
  public func planarBuffers() -> [vImage.PixelBuffer<vImage.Planar16U>] { let out = (0..<2).map { _ in vImage.PixelBuffer<vImage.Planar16U>(size: size) }; split(out); return out }
  public func extractChannel(at channelIndex: Int, destination: vImage.PixelBuffer<vImage.Planar16U>) { precondition((0..<2).contains(channelIndex), "There is no such channel"); pick(destination, [channelIndex], full: 0) }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x2>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Fx2>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx2>) { map(destination) { $0 } }
}

extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux4 {
  /// Without a background, the edges go on.
  public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_ARGB_16U? = nil, destination: vImage.PixelBuffer<Format>) {
    let (quarter, angle) = rotation.turn, flags: vImage_Flags = backgroundColor == nil ? 8 : 4
    let c: Pixel_ARGB_16U = backgroundColor ?? (0, 0, 0, 0); components(c, UInt16.self) { back in if let quarter { each(destination, sameSize: false) { vImageRotate90_ARGB16U($0, $1, quarter, back, quarter % 2 == 1 || backgroundColor != nil ? 4 : flags) } } else { each(destination, sameSize: false) { vImageRotate_ARGB16U($0, $1, nil, angle, back, flags) } } }
  }
  public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_ARGB_16U? = nil, destination: vImage.PixelBuffer<Format>) { var t = vImage_AffineTransform_Double(a: Double(transform.a), b: Double(transform.b), c: Double(transform.c), d: Double(transform.d), tx: Double(transform.tx), ty: Double(transform.ty)); let flags: vImage_Flags = backgroundColor == nil ? 8 : 4; let c: Pixel_ARGB_16U = backgroundColor ?? (0, 0, 0, 0); components(c, UInt16.self) { back in each(destination, sameSize: false) { vImageAffineWarpD_ARGB16U($0, $1, nil, &t, back, flags) } } }
  public func scale(destination: vImage.PixelBuffer<Format>) { each(destination, sameSize: false) { vImageScale_ARGB16U($0, $1, nil, 32) } }
  public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter, backgroundColor: Pixel_ARGB_16U? = nil, destination: vImage.PixelBuffer<Format>) {
    let flags: vImage_Flags = backgroundColor == nil ? 8 : 4, move = Float(translate), slope = Float(slope)
    let c: Pixel_ARGB_16U = backgroundColor ?? (0, 0, 0, 0); components(c, UInt16.self) { back in each(destination, sameSize: false) { direction == .horizontal ? vImageHorizontalShear_ARGB16U($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) : vImageVerticalShear_ARGB16U($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) } }
  }
  public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) { each(destination) { axis == .horizontal ? vImageHorizontalReflect_ARGB16U($0, $1, 0) : vImageVerticalReflect_ARGB16U($0, $1, 0) } }
  public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation, backgroundColor: Pixel_ARGB_16U, destination: vImage.PixelBuffer<Format>) { var t = transform; let color: Pixel_ARGB_16U? = backgroundColor; let c: Pixel_ARGB_16U = color ?? (0, 0, 0, 0); components(c, UInt16.self) { back in each(destination, sameSize: false) { vImagePerspectiveWarp_ARGB16U($0, $1, nil, &t, interpolation.number, UnsafeMutablePointer(mutating: back), 4) } } }
  public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.Planar16U>]) { split(planarDestinationBuffers) }
  public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.Planar16U>]) { join(planarSourceBuffers) }
  public init(planarBuffers: [vImage.PixelBuffer<vImage.Planar16U>]) { self.init(size: planarBuffers[0].size); join(planarBuffers) }
  public func planarBuffers() -> [vImage.PixelBuffer<vImage.Planar16U>] { let out = (0..<4).map { _ in vImage.PixelBuffer<vImage.Planar16U>(size: size) }; split(out); return out }
  public func extractChannel(at channelIndex: Int, destination: vImage.PixelBuffer<vImage.Planar16U>) { precondition((0..<4).contains(channelIndex), "There is no such channel"); pick(destination, [channelIndex], full: 0) }
  public func permuteChannels(to permuteMap: (UInt8, UInt8, UInt8, UInt8), destination: vImage.PixelBuffer<Format>) { pick(destination, [Int(permuteMap.0), Int(permuteMap.1), Int(permuteMap.2), Int(permuteMap.3)], full: 65535) }
  /// The numbers of the channels to replace, from 0 to 3
  public func overwriteChannels(_ channels: [UInt8], withPixel pixel: Pixel_ARGB_16U, destination: vImage.PixelBuffer<Format>) { let mask = channels.reduce(UInt8(0)) { $0 | 8 >> $1 }; components(pixel, UInt16.self) { p in each(destination) { vImageOverwriteChannelsWithPixel_ARGB16U(p, $0, $1, mask, 0) } } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x4>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Fx4>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx4>) { map(destination) { $0 } }
  /// In place
  public func premultiply(channelOrdering: vImage.ChannelOrdering) { own { channelOrdering == .ARGB ? vImagePremultiplyData_ARGB16U($0, $0, 0) : vImagePremultiplyData_RGBA16U($0, $0, 0) } }
  /// In place
  public func unpremultiply(channelOrdering: vImage.ChannelOrdering) { own { channelOrdering == .ARGB ? vImageUnpremultiplyData_ARGB16U($0, $0, 0) : vImageUnpremultiplyData_RGBA16U($0, $0, 0) } }
  public func floodFill(from seed: CGPoint, newColor: Pixel_ARGB_16U, connectivity: vImage.FloodFillConnectivity) { let x = UInt(seed.x), y = UInt(seed.y), color: Pixel_ARGB_16U? = newColor; let c: Pixel_ARGB_16U = color ?? (0, 0, 0, 0); components(c, UInt16.self) { back in own { vImageFloodFill_ARGB16U($0, nil, x, y, UnsafeMutablePointer(mutating: back), connectivity.number, 0) } } }
}

extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx2 {
  /// Without a background, the edges go on.
  public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_16F16F? = nil, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
    let (quarter, angle) = rotation.turn, flags: vImage_Flags = backgroundColor == nil ? 8 : 4
    let c: Pixel_16F16F = backgroundColor ?? (0, 0); components(c, UInt16.self) { back in if let quarter { each(destination, sameSize: false) { vImageRotate90_CbCr16F($0, $1, quarter, back, quarter % 2 == 1 || backgroundColor != nil ? 4 : flags) } } else { each(destination, sameSize: false) { vImageRotate_CbCr16F($0, $1, nil, angle, back, flags) } } }
  }
  public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_16F16F? = nil, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) { var t = vImage_AffineTransform_Double(a: Double(transform.a), b: Double(transform.b), c: Double(transform.c), d: Double(transform.d), tx: Double(transform.tx), ty: Double(transform.ty)); let flags: vImage_Flags = backgroundColor == nil ? 8 : 4; let c: Pixel_16F16F = backgroundColor ?? (0, 0); components(c, UInt16.self) { back in each(destination, sameSize: false) { vImageAffineWarpD_CbCr16F($0, $1, nil, &t, back, flags) } } }
  public func scale(useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) { each(destination, sameSize: false) { vImageScale_CbCr16F($0, $1, nil, 32) } }
  public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter, backgroundColor: Pixel_16F16F? = nil, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
    let flags: vImage_Flags = backgroundColor == nil ? 8 : 4, move = Float(translate), slope = Float(slope)
    let c: Pixel_16F16F = backgroundColor ?? (0, 0); components(c, UInt16.self) { back in each(destination, sameSize: false) { direction == .horizontal ? vImageHorizontalShear_CbCr16F($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) : vImageVerticalShear_CbCr16F($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) } }
  }
  public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) { each(destination) { axis == .horizontal ? vImageHorizontalReflect_CbCr16F($0, $1, 0) : vImageVerticalReflect_CbCr16F($0, $1, 0) } }
  public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.Planar16F>]) { split(planarDestinationBuffers) }
  public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.Planar16F>]) { join(planarSourceBuffers) }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x2>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Ux2>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx2>) { map(destination) { $0 } }
}

extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx4 {
  /// Without a background, the edges go on.
  public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_ARGB_16F? = nil, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
    let (quarter, angle) = rotation.turn, flags: vImage_Flags = backgroundColor == nil ? 8 : 4
    let c: Pixel_ARGB_16F = backgroundColor ?? (0, 0, 0, 0); components(c, UInt16.self) { back in if let quarter { each(destination, sameSize: false) { vImageRotate90_ARGB16F($0, $1, quarter, back, quarter % 2 == 1 || backgroundColor != nil ? 4 : flags) } } else { each(destination, sameSize: false) { vImageRotate_ARGB16F($0, $1, nil, angle, back, flags) } } }
  }
  public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_ARGB_16F? = nil, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) { var t = vImage_AffineTransform_Double(a: Double(transform.a), b: Double(transform.b), c: Double(transform.c), d: Double(transform.d), tx: Double(transform.tx), ty: Double(transform.ty)); let flags: vImage_Flags = backgroundColor == nil ? 8 : 4; let c: Pixel_ARGB_16F = backgroundColor ?? (0, 0, 0, 0); components(c, UInt16.self) { back in each(destination, sameSize: false) { vImageAffineWarpD_ARGB16F($0, $1, nil, &t, back, flags) } } }
  public func scale(useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) { each(destination, sameSize: false) { vImageScale_ARGB16F($0, $1, nil, 32) } }
  public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter, backgroundColor: Pixel_ARGB_16F? = nil, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
    let flags: vImage_Flags = backgroundColor == nil ? 8 : 4, move = Float(translate), slope = Float(slope)
    let c: Pixel_ARGB_16F = backgroundColor ?? (0, 0, 0, 0); components(c, UInt16.self) { back in each(destination, sameSize: false) { direction == .horizontal ? vImageHorizontalShear_ARGB16F($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) : vImageVerticalShear_ARGB16F($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) } }
  }
  public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) { each(destination) { axis == .horizontal ? vImageHorizontalReflect_ARGB16F($0, $1, 0) : vImageVerticalReflect_ARGB16F($0, $1, 0) } }
  public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation, backgroundColor: Pixel_ARGB_16F, destination: vImage.PixelBuffer<Format>) { var t = transform; let color: Pixel_ARGB_16F? = backgroundColor; let c: Pixel_ARGB_16F = color ?? (0, 0, 0, 0); components(c, UInt16.self) { back in each(destination, sameSize: false) { vImagePerspectiveWarp_ARGB16F($0, $1, nil, &t, interpolation.number, UnsafeMutablePointer(mutating: back), 4) } } }
  public func convolve(with kernel: vImage.ConvolutionKernel2D<Float>, bias: Float? = nil, edgeMode: vImage.EdgeMode<Pixel_ARGB_16F>, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) { let c: Pixel_ARGB_16F = edgeMode.color ?? (0, 0, 0, 0); components(c, UInt16.self) { back in each(destination) { vImageConvolveWithBias_ARGB16F($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), bias ?? 0, back, edgeMode.flag) } } }
  public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.Planar16F>]) { split(planarDestinationBuffers) }
  public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.Planar16F>]) { join(planarSourceBuffers) }
  public func permuteChannels(to permuteMap: (UInt8, UInt8, UInt8, UInt8), destination: vImage.PixelBuffer<Format>) { pick(destination, [Int(permuteMap.0), Int(permuteMap.1), Int(permuteMap.2), Int(permuteMap.3)], full: 65535) }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x4>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Ux4>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx4>) { map(destination) { $0 } }
  /// In place, with the alpha last
  public func premultiply() { own { vImagePremultiplyData_RGBA16F($0, $0, 0) } }
  /// In place, with the alpha last
  public func unpremultiply() { own { vImageUnpremultiplyData_RGBA16F($0, $0, 0) } }
}

extension vImage.PixelBuffer where Format == vImage.InterleavedFx2 {
  public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) { split(planarDestinationBuffers) }
  public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) { join(planarSourceBuffers) }
  public init(planarBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) { self.init(size: planarBuffers[0].size); join(planarBuffers) }
  public func planarBuffers() -> [vImage.PixelBuffer<vImage.PlanarF>] { let out = (0..<2).map { _ in vImage.PixelBuffer<vImage.PlanarF>(size: size) }; split(out); return out }
  public func extractChannel(at channelIndex: Int, destination: vImage.PixelBuffer<vImage.PlanarF>) { precondition((0..<2).contains(channelIndex), "There is no such channel"); pick(destination, [channelIndex], full: 0) }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x2>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Ux2>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Fx2>) { map(destination) { $0 } }
  public func clip(to range: ClosedRange<Float>, destination: vImage.PixelBuffer<Format>) { map(destination) { min(max($0, range.lowerBound), range.upperBound) } }
  /// 1 where a value is above the threshold, and 0 elsewhere
  public func colorThreshold(_ threshold: Float, destination: vImage.PixelBuffer<Format>) { map(destination) { $0 > threshold ? 1 : 0 } }
  public func linearInterpolate(bufferB: vImage.PixelBuffer<Format>, interpolationConstant: Float, destination: vImage.PixelBuffer<Format>) { mix(bufferB, interpolationConstant, destination) }
  public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<vImage.InterleavedFx2>) { map(destination) { gamma($0) } }
  public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<vImage.Interleaved8x2>) { map(destination) { gamma($0) } }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.InterleavedFx2>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.Interleaved8x2>) { map(destination, polynomial(coefficientSegments, boundaries)) }
}

extension vImage.PixelBuffer where Format == vImage.InterleavedFx3 {
  public func histogram(binCount: Int) -> HistogramFFF { let h = planar().map { $0.counts(binCount) }; return (binCount: binCount, h[0], h[1], h[2]) }
  public func specifyHistogram(_ histogram: HistogramFFF, destination: vImage.PixelBuffer<Format>) { let h = [histogram.1, histogram.2, histogram.3]; let all = planar(); for (a, h) in zip(all, h) { a.specify(h, a) }; destination.join(all) }
  private func planar() -> [vImage.PixelBuffer<vImage.PlanarF>] { let out = (0..<3).map { _ in vImage.PixelBuffer<vImage.PlanarF>(size: size) }; split(out); return out }
  public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) { split(planarDestinationBuffers) }
  public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) { join(planarSourceBuffers) }
  public init(planarBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) { self.init(size: planarBuffers[0].size); join(planarBuffers) }
  public func planarBuffers() -> [vImage.PixelBuffer<vImage.PlanarF>] { let out = (0..<3).map { _ in vImage.PixelBuffer<vImage.PlanarF>(size: size) }; split(out); return out }
  public func extractChannel(at channelIndex: Int, destination: vImage.PixelBuffer<vImage.PlanarF>) { precondition((0..<3).contains(channelIndex), "There is no such channel"); pick(destination, [channelIndex], full: 0) }
  public func deinterleave(destination: vImage.PixelBuffer<vImage.PlanarFx3>) { split(destination.parts) }
  public func permuteChannels(to permuteMap: (UInt8, UInt8, UInt8), destination: vImage.PixelBuffer<Format>) { pick(destination, [Int(permuteMap.0), Int(permuteMap.1), Int(permuteMap.2)], full: 1) }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x3>) { map(destination) { $0 } }
  /// The alpha is full.
  public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx4>, channelOrdering: vImage.ChannelOrdering) { pick(destination, channelOrdering == .ARGB ? [nil, 0, 1, 2] : [0, 1, 2, nil], full: 1) }
  public func clip(to range: ClosedRange<Float>, destination: vImage.PixelBuffer<Format>) { map(destination) { min(max($0, range.lowerBound), range.upperBound) } }
  /// 1 where a value is above the threshold, and 0 elsewhere
  public func colorThreshold(_ threshold: Float, destination: vImage.PixelBuffer<Format>) { map(destination) { $0 > threshold ? 1 : 0 } }
  public func linearInterpolate(bufferB: vImage.PixelBuffer<Format>, interpolationConstant: Float, destination: vImage.PixelBuffer<Format>) { mix(bufferB, interpolationConstant, destination) }
  public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<vImage.InterleavedFx3>) { map(destination) { gamma($0) } }
  public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<vImage.Interleaved8x3>) { map(destination) { gamma($0) } }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.InterleavedFx3>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.Interleaved8x3>) { map(destination, polynomial(coefficientSegments, boundaries)) }
}

extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
  /// Without a background, the edges go on.
  public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_FFFF? = nil, destination: vImage.PixelBuffer<Format>) {
    let (quarter, angle) = rotation.turn, flags: vImage_Flags = backgroundColor == nil ? 8 : 4
    let c: Pixel_FFFF = backgroundColor ?? (0, 0, 0, 0); components(c, Float.self) { back in if let quarter { each(destination, sameSize: false) { vImageRotate90_ARGBFFFF($0, $1, quarter, back, quarter % 2 == 1 || backgroundColor != nil ? 4 : flags) } } else { each(destination, sameSize: false) { vImageRotate_ARGBFFFF($0, $1, nil, angle, back, flags) } } }
  }
  public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_FFFF? = nil, destination: vImage.PixelBuffer<Format>) { var t = vImage_AffineTransform_Double(a: Double(transform.a), b: Double(transform.b), c: Double(transform.c), d: Double(transform.d), tx: Double(transform.tx), ty: Double(transform.ty)); let flags: vImage_Flags = backgroundColor == nil ? 8 : 4; let c: Pixel_FFFF = backgroundColor ?? (0, 0, 0, 0); components(c, Float.self) { back in each(destination, sameSize: false) { vImageAffineWarpD_ARGBFFFF($0, $1, nil, &t, back, flags) } } }
  public func scale(destination: vImage.PixelBuffer<Format>) { each(destination, sameSize: false) { vImageScale_ARGBFFFF($0, $1, nil, 32) } }
  public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter, backgroundColor: Pixel_FFFF? = nil, destination: vImage.PixelBuffer<Format>) {
    let flags: vImage_Flags = backgroundColor == nil ? 8 : 4, move = Float(translate), slope = Float(slope)
    let c: Pixel_FFFF = backgroundColor ?? (0, 0, 0, 0); components(c, Float.self) { back in each(destination, sameSize: false) { direction == .horizontal ? vImageHorizontalShear_ARGBFFFF($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) : vImageVerticalShear_ARGBFFFF($0, $1, 0, 0, move, slope, resamplingFilter, back, flags) } }
  }
  public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) { each(destination) { axis == .horizontal ? vImageHorizontalReflect_ARGBFFFF($0, $1, 0) : vImageVerticalReflect_ARGBFFFF($0, $1, 0) } }
  public func convolve(with kernel: vImage.ConvolutionKernel2D<Float>, bias: Float? = nil, edgeMode: vImage.EdgeMode<Pixel_FFFF>, destination: vImage.PixelBuffer<Format>) { let c: Pixel_FFFF = edgeMode.color ?? (0, 0, 0, 0); components(c, Float.self) { back in each(destination) { vImageConvolveWithBias_ARGBFFFF($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), bias ?? 0, back, edgeMode.flag) } } }
  public func applyMorphology(operation: vImage.MorphologyOperation<Float>, destination: vImage.PixelBuffer<Format>) {
    let w = operation.width, h = operation.height
    each(destination) { switch operation { case .dilate(let e): vImageDilate_ARGBFFFF($0, $1, 0, 0, e.values, h, w, 0); case .erode(let e): vImageErode_ARGBFFFF($0, $1, 0, 0, e.values, h, w, 0); case .maximize: vImageMax_ARGBFFFF($0, $1, nil, 0, 0, h, w, 0); case .minimize: vImageMin_ARGBFFFF($0, $1, nil, 0, 0, h, w, 0) } }
  }
  public func equalizeHistogram(binCount: Int, destination: vImage.PixelBuffer<Format>) { each(destination) { vImageEqualization_ARGBFFFF($0, $1, nil, UInt32(binCount), 0, 1, 0) } }
  public func contrastStretch(binCount: Int, destination: vImage.PixelBuffer<Format>) { each(destination) { vImageContrastStretch_ARGBFFFF($0, $1, nil, UInt32(binCount), 0, 1, 0) } }
  public func histogram(binCount: Int) -> HistogramFFFF { let h = planar().map { $0.counts(binCount) }; return (binCount: binCount, h[0], h[1], h[2], h[3]) }
  public func specifyHistogram(_ histogram: HistogramFFFF, destination: vImage.PixelBuffer<Format>) { let h = [histogram.1, histogram.2, histogram.3, histogram.4]; let all = planar(); for (a, h) in zip(all, h) { a.specify(h, a) }; destination.join(all) }
  private func planar() -> [vImage.PixelBuffer<vImage.PlanarF>] { let out = (0..<4).map { _ in vImage.PixelBuffer<vImage.PlanarF>(size: size) }; split(out); return out }
  public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) { split(planarDestinationBuffers) }
  public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) { join(planarSourceBuffers) }
  public init(planarBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) { self.init(size: planarBuffers[0].size); join(planarBuffers) }
  public func planarBuffers() -> [vImage.PixelBuffer<vImage.PlanarF>] { let out = (0..<4).map { _ in vImage.PixelBuffer<vImage.PlanarF>(size: size) }; split(out); return out }
  public func extractChannel(at channelIndex: Int, destination: vImage.PixelBuffer<vImage.PlanarF>) { precondition((0..<4).contains(channelIndex), "There is no such channel"); pick(destination, [channelIndex], full: 0) }
  public func deinterleave(destination: vImage.PixelBuffer<vImage.PlanarFx4>) { split(destination.parts) }
  public func permuteChannels(to permuteMap: (UInt8, UInt8, UInt8, UInt8), destination: vImage.PixelBuffer<Format>) { pick(destination, [Int(permuteMap.0), Int(permuteMap.1), Int(permuteMap.2), Int(permuteMap.3)], full: 1) }
  /// The numbers of the channels to replace, from 0 to 3
  public func overwriteChannels(_ channels: [UInt8], withPixel pixel: Pixel_FFFF, destination: vImage.PixelBuffer<Format>) { let mask = channels.reduce(UInt8(0)) { $0 | 8 >> $1 }; components(pixel, Float.self) { p in each(destination) { vImageOverwriteChannelsWithPixel_ARGBFFFF(p, $0, $1, mask, 0) } } }
  public func overwriteChannels(_ channels: [UInt8], withScalar scalar: Pixel_F, destination: vImage.PixelBuffer<Format>) { let mask = channels.reduce(UInt8(0)) { $0 | 8 >> $1 }; each(destination) { vImageOverwriteChannelsWithScalar_ARGBFFFF(scalar, $0, $1, mask, 0) } }
  public func overwriteChannels(_ channels: [UInt8], withPlanarBuffer planarBuffer: vImage.PixelBuffer<vImage.PlanarF>, destination: vImage.PixelBuffer<Format>) { let mask = channels.reduce(UInt8(0)) { $0 | 8 >> $1 }; var new = planarBuffer.planes[0]; each(destination) { vImageOverwriteChannels_ARGBFFFF(&new, $0, $1, mask, 0) } }
  public func overwriteChannels(_ channels: [UInt8], withInterleavedBuffer interleavedBuffer: vImage.PixelBuffer<Format>, destination: vImage.PixelBuffer<Format>) { let mask = channels.reduce(UInt8(0)) { $0 | 8 >> $1 }; var new = interleavedBuffer.planes[0]; each(destination) { vImageSelectChannels_ARGBFFFF(&new, $0, $1, mask, 0) } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x4>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Ux4>) { map(destination) { $0 } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Fx4>) { map(destination) { $0 } }
  /// Without its alpha
  public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx3>, channelOrdering: vImage.ChannelOrdering) { pick(destination, channelOrdering == .ARGB ? [1, 2, 3] : [0, 1, 2], full: 0) }
  /// Puts the picture on a color. The color has its channels in the picture's order.
  public func flatten(channelOrdering: vImage.ChannelOrdering, backgroundColor: Pixel_FFFF, isPremultiplied: Bool, destination: vImage.PixelBuffer<vImage.InterleavedFx3>) {
    let c = backgroundColor, color = [c.0, c.1, c.2, c.3]
    each(destination) { channelOrdering == .ARGB ? vImageFlatten_ARGBFFFFToRGBFFF($0, $1, color, isPremultiplied, 0) : vImageFlatten_RGBAFFFFToRGBFFF($0, $1, color, isPremultiplied, 0) }
  }
  /// In place
  public func premultiply(channelOrdering: vImage.ChannelOrdering) { own { channelOrdering == .ARGB ? vImagePremultiplyData_ARGBFFFF($0, $0, 0) : vImagePremultiplyData_RGBAFFFF($0, $0, 0) } }
  /// In place
  public func unpremultiply(channelOrdering: vImage.ChannelOrdering) { own { channelOrdering == .ARGB ? vImageUnpremultiplyData_ARGBFFFF($0, $0, 0) : vImageUnpremultiplyData_RGBAFFFF($0, $0, 0) } }
  /// Puts the top layer on this one. The alpha comes first.
  public func alphaComposite(_ mode: vImage.CompositeMode<Pixel_F>, topLayer: vImage.PixelBuffer<Format>, destination: vImage.PixelBuffer<Format>) {
    var top = topLayer.planes[0]; precondition(topLayer.size == size, "The layers have different sizes")
    each(destination) { switch mode { case .nonpremultiplied: vImageAlphaBlend_ARGBFFFF(&top, $0, $1, 0); case .premultiplied: vImagePremultipliedAlphaBlend_ARGBFFFF(&top, $0, $1, 0); case .nonpremultipliedToPremultiplied: vImageAlphaBlend_NonpremultipliedToPremultiplied_ARGBFFFF(&top, $0, $1, 0); case .premultipliedWithConstantAlpha(let a): vImagePremultipliedConstAlphaBlend_ARGBFFFF(&top, a, $0, $1, 0) } }
  }
  public func clip(to range: ClosedRange<Float>, destination: vImage.PixelBuffer<Format>) { map(destination) { min(max($0, range.lowerBound), range.upperBound) } }
  /// 1 where a value is above the threshold, and 0 elsewhere
  public func colorThreshold(_ threshold: Float, destination: vImage.PixelBuffer<Format>) { map(destination) { $0 > threshold ? 1 : 0 } }
  public func linearInterpolate(bufferB: vImage.PixelBuffer<Format>, interpolationConstant: Float, destination: vImage.PixelBuffer<Format>) { mix(bufferB, interpolationConstant, destination) }
  public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<vImage.InterleavedFx4>) { map(destination) { gamma($0) } }
  public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<vImage.Interleaved8x4>) { map(destination) { gamma($0) } }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.InterleavedFx4>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.Interleaved8x4>) { map(destination, polynomial(coefficientSegments, boundaries)) }
  public func multiply(by matrix: (Float, Float, Float, Float), preBias: (Float, Float, Float, Float) = (0, 0, 0, 0), postBias: Float = 0, destination: vImage.PixelBuffer<vImage.PlanarF>) { each(destination) { vImageMatrixMultiply_ARGBFFFFToPlanarF($0, $1, [matrix.0, matrix.1, matrix.2, matrix.3], [preBias.0, preBias.1, preBias.2, preBias.3], postBias, 0) } }
  /// The matrix has a row for each channel of the source, one row after the other.
  public func multiply<Matrix: AccelerateMatrixBuffer>(by matrix: Matrix, preBias: (Float, Float, Float, Float) = (0, 0, 0, 0), postBias: (Float, Float, Float, Float) = (0, 0, 0, 0), destination: vImage.PixelBuffer<vImage.InterleavedFx4>) where Matrix.Element == Float { let m = entries(matrix, 4, 4); each(destination) { vImageMatrixMultiply_ARGBFFFF($0, $1, m, [preBias.0, preBias.1, preBias.2, preBias.3], [postBias.0, postBias.1, postBias.2, postBias.3], 0) } }
  /// The columns of the matrix are what each channel of the source becomes.
  public func multiply(by matrix: simd_float4x4, preBias: (Float, Float, Float, Float) = (0, 0, 0, 0), postBias: (Float, Float, Float, Float) = (0, 0, 0, 0), destination: vImage.PixelBuffer<vImage.InterleavedFx4>) { let m = (0..<4).flatMap { c in (0..<4).map { matrix[c][$0] } }; each(destination) { vImageMatrixMultiply_ARGBFFFF($0, $1, m, [preBias.0, preBias.1, preBias.2, preBias.3], [postBias.0, postBias.1, postBias.2, postBias.3], 0) } }
}

extension vImage.PixelBuffer where Format == vImage.Planar8x2 {
  public func boxConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.boxConvolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: b) } }
  public func tentConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.tentConvolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: b) } }
  public func applyMorphology(operation: vImage.MorphologyOperation<UInt8>, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.applyMorphology(operation: operation, destination: b) } }
  public func equalizeHistogram(destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.equalizeHistogram(destination: b) } }
  public func contrastStretch(destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.contrastStretch(destination: b) } }
  public func convert(to destination: vImage.PixelBuffer<vImage.PlanarFx2>) { for (a, b) in zip(parts, destination.parts) { a.map(b) { $0 } } }
}

extension vImage.PixelBuffer where Format == vImage.Planar8x3 {
  public func boxConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.boxConvolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: b) } }
  public func tentConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.tentConvolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: b) } }
  public func applyMorphology(operation: vImage.MorphologyOperation<UInt8>, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.applyMorphology(operation: operation, destination: b) } }
  public func equalizeHistogram(destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.equalizeHistogram(destination: b) } }
  public func contrastStretch(destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.contrastStretch(destination: b) } }
  public func histogram() -> Histogram888 { let h = parts.map { $0.counts() }; return (h[0], h[1], h[2]) }
  public func specifyHistogram(_ histogram: Histogram888, destination: vImage.PixelBuffer<Format>) { let h = [histogram.0, histogram.1, histogram.2]; for (i, (a, b)) in zip(parts, destination.parts).enumerated() { a.specify(h[i], b) } }
  public func interleave(destination: vImage.PixelBuffer<vImage.Interleaved8x3>) { destination.join(parts) }
  public init(interleavedBuffer: vImage.PixelBuffer<vImage.Interleaved8x3>) { self.init(size: interleavedBuffer.size); interleavedBuffer.split(parts) }
  public func convert(to destination: vImage.PixelBuffer<vImage.PlanarFx3>) { for (a, b) in zip(parts, destination.parts) { a.map(b) { $0 } } }
}

extension vImage.PixelBuffer where Format == vImage.Planar8x4 {
  public func boxConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.boxConvolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: b) } }
  public func tentConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.tentConvolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: b) } }
  public func applyMorphology(operation: vImage.MorphologyOperation<UInt8>, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.applyMorphology(operation: operation, destination: b) } }
  public func equalizeHistogram(destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.equalizeHistogram(destination: b) } }
  public func contrastStretch(destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.contrastStretch(destination: b) } }
  public func histogram() -> Histogram8888 { let h = parts.map { $0.counts() }; return (h[0], h[1], h[2], h[3]) }
  public func specifyHistogram(_ histogram: Histogram8888, destination: vImage.PixelBuffer<Format>) { let h = [histogram.0, histogram.1, histogram.2, histogram.3]; for (i, (a, b)) in zip(parts, destination.parts).enumerated() { a.specify(h[i], b) } }
  public func interleave(destination: vImage.PixelBuffer<vImage.Interleaved8x4>) { destination.join(parts) }
  public init(interleavedBuffer: vImage.PixelBuffer<vImage.Interleaved8x4>) { self.init(size: interleavedBuffer.size); interleavedBuffer.split(parts) }
  public func convert(to destination: vImage.PixelBuffer<vImage.PlanarFx4>) { for (a, b) in zip(parts, destination.parts) { a.map(b) { $0 } } }
}

extension vImage.PixelBuffer where Format == vImage.PlanarFx2 {
  public func applyMorphology(operation: vImage.MorphologyOperation<Float>, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.applyMorphology(operation: operation, destination: b) } }
  public func equalizeHistogram(binCount: Int, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.equalizeHistogram(binCount: binCount, destination: b) } }
  public func contrastStretch(binCount: Int, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.contrastStretch(binCount: binCount, destination: b) } }
  public func convert(to destination: vImage.PixelBuffer<vImage.Planar8x2>) { for (a, b) in zip(parts, destination.parts) { a.map(b) { $0 } } }
}

extension vImage.PixelBuffer where Format == vImage.PlanarFx3 {
  public func applyMorphology(operation: vImage.MorphologyOperation<Float>, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.applyMorphology(operation: operation, destination: b) } }
  public func equalizeHistogram(binCount: Int, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.equalizeHistogram(binCount: binCount, destination: b) } }
  public func contrastStretch(binCount: Int, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.contrastStretch(binCount: binCount, destination: b) } }
  public func histogram(binCount: Int) -> HistogramFFF { let h = parts.map { $0.counts(binCount) }; return (binCount: binCount, h[0], h[1], h[2]) }
  public func specifyHistogram(_ histogram: HistogramFFF, destination: vImage.PixelBuffer<Format>) { let h = [histogram.1, histogram.2, histogram.3]; for (i, (a, b)) in zip(parts, destination.parts).enumerated() { a.specify(h[i], b) } }
  public func interleave(destination: vImage.PixelBuffer<vImage.InterleavedFx3>) { destination.join(parts) }
  public init(interleavedBuffer: vImage.PixelBuffer<vImage.InterleavedFx3>) { self.init(size: interleavedBuffer.size); interleavedBuffer.split(parts) }
  public func convert(to destination: vImage.PixelBuffer<vImage.Planar8x3>) { for (a, b) in zip(parts, destination.parts) { a.map(b) { $0 } } }
}

extension vImage.PixelBuffer where Format == vImage.PlanarFx4 {
  public func applyMorphology(operation: vImage.MorphologyOperation<Float>, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.applyMorphology(operation: operation, destination: b) } }
  public func equalizeHistogram(binCount: Int, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.equalizeHistogram(binCount: binCount, destination: b) } }
  public func contrastStretch(binCount: Int, destination: vImage.PixelBuffer<Format>) { for (a, b) in zip(parts, destination.parts) { a.contrastStretch(binCount: binCount, destination: b) } }
  public func histogram(binCount: Int) -> HistogramFFFF { let h = parts.map { $0.counts(binCount) }; return (binCount: binCount, h[0], h[1], h[2], h[3]) }
  public func specifyHistogram(_ histogram: HistogramFFFF, destination: vImage.PixelBuffer<Format>) { let h = [histogram.1, histogram.2, histogram.3, histogram.4]; for (i, (a, b)) in zip(parts, destination.parts).enumerated() { a.specify(h[i], b) } }
  public func interleave(destination: vImage.PixelBuffer<vImage.InterleavedFx4>) { destination.join(parts) }
  public init(interleavedBuffer: vImage.PixelBuffer<vImage.InterleavedFx4>) { self.init(size: interleavedBuffer.size); interleavedBuffer.split(parts) }
  public func convert(to destination: vImage.PixelBuffer<vImage.Planar8x4>) { for (a, b) in zip(parts, destination.parts) { a.map(b) { $0 } } }
}

extension vImage_PerpsectiveTransform { public enum Interpolation: Sendable { case nearest, linear; var number: vImage_WarpInterpolation { self == .nearest ? kvImageInterpolationNearest : kvImageInterpolationLinear } } }
extension vImage.PixelBuffer {
  public typealias Histogram888 = ([vImagePixelCount], [vImagePixelCount], [vImagePixelCount])
  public typealias Histogram8888 = ([vImagePixelCount], [vImagePixelCount], [vImagePixelCount], [vImagePixelCount])
  public typealias HistogramFFF = (binCount: Int, [vImagePixelCount], [vImagePixelCount], [vImagePixelCount])
  public typealias HistogramFFFF = (binCount: Int, [vImagePixelCount], [vImagePixelCount], [vImagePixelCount], [vImagePixelCount])
}
extension vImage.PixelBuffer where Format: StaticPixelFormat {
  func mix(_ b: Self, _ t: Float, _ d: Self) {
    precondition(b.size == size, "The buffers have different sizes"); let n = width * Format.channelCount, s = Format.bitCountPerComponent / 8, o = b.planes[0]
    each(d) { a, c in for y in 0..<Int(a.pointee.height) { let p = a.pointee.data + y * a.pointee.rowBytes, q = o.data + y * o.rowBytes, r = c.pointee.data + y * c.pointee.rowBytes; for i in 0..<n { let v = Format._read(p + i * s); Format._write(v + (Format._read(q + i * s) - v) * t, r + i * s) } }; return 0 }
  }
}
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat {
  /// Mixes the planes: the matrix has a row for each plane of the source and a column for each of the destination.
  public func multiply<Matrix: AccelerateMatrixBuffer, DestFormat: MultiplePlanePixelFormat>(by matrix: Matrix, preBias: [Float] = [], postBias: [Float] = [], destination: vImage.PixelBuffer<DestFormat>) where Matrix.Element == Float, Format.ComponentType == Float, DestFormat.ComponentType == Float {
    let m = entries(matrix, planes.count, destination.planes.count); mixPlanes(destination.planes) { vImageMatrixMultiply_PlanarF($0, $1, UInt32(planes.count), UInt32(destination.planes.count), m, preBias.isEmpty ? nil : preBias, postBias.isEmpty ? nil : postBias, 0) }
  }
  public func multiply<Matrix: AccelerateMatrixBuffer, DestFormat: MultiplePlanePixelFormat>(by matrix: Matrix, divisor: Int, preBias: [Int] = [], postBias: [Int] = [], destination: vImage.PixelBuffer<DestFormat>) where Matrix.Element == Int16, Format.ComponentType == UInt8, DestFormat.ComponentType == UInt8 {
    let m = entries(matrix, planes.count, destination.planes.count), pre = preBias.map { Int16($0) }, post = postBias.map { Int32($0) }; mixPlanes(destination.planes) { vImageMatrixMultiply_Planar8($0, $1, UInt32(planes.count), UInt32(destination.planes.count), m, Int32(divisor), pre.isEmpty ? nil : pre, post.isEmpty ? nil : post, 0) }
  }
  private func mixPlanes(_ to: [vImage_Buffer], _ body: (UnsafeMutablePointer<UnsafePointer<vImage_Buffer>?>, UnsafeMutablePointer<UnsafePointer<vImage_Buffer>?>) -> vImage_Error) {
    precondition(to[0].width == planes[0].width && to[0].height == planes[0].height, "The buffers have different sizes")
    let error = planes.withUnsafeBufferPointer { a in to.withUnsafeBufferPointer { b in var p: [UnsafePointer<vImage_Buffer>?] = a.indices.map { a.baseAddress! + $0 }, q: [UnsafePointer<vImage_Buffer>?] = b.indices.map { b.baseAddress! + $0 }; return body(&p, &q) } }; precondition(error == 0, "vImage error \(error)")
  }
}
/// The entries row after row
private func entries<M: AccelerateMatrixBuffer>(_ m: M, _ rows: Int, _ columns: Int) -> [M.Element] {
  precondition(m.rowCount == rows && m.columnCount == columns, "The matrix has to have \(rows) rows and \(columns) columns"); return m.withUnsafeBufferPointer { p in (0..<rows).flatMap { r in (0..<columns).map { c in M.accelerateMatrixOrder == .rowMajor ? p[r * m.leadingDimension + c] : p[c * m.leadingDimension + r] } } }
}
/// Segments of polynomials: the first covers what is below the second boundary, the last what is above the one before the last.
private func polynomial(_ parts: [[Float]], _ edges: [Float]) -> (Float) -> Float {
  precondition(!parts.isEmpty && edges.count == parts.count + 1, "There has to be one boundary more than segments"); return { x in let x = min(max(x, edges[0]), edges[edges.count - 1]); var i = 0; while i + 1 < parts.count, x >= edges[i + 1] { i += 1 }; return parts[i].reversed().reduce(0) { $0 * x + $1 } }
}

extension vImage {
  /// Colors to colors, through a table with a dimension for each channel of the source
  public final class MultidimensionalLookupTable: @unchecked Sendable {
    public enum InterpolationMethod: Sendable { case none, full, half; var number: vImage_InterpolationMethod { self == .half ? kvImageHalfInterpolation : self == .full ? kvImageFullInterpolation : kvImageNoInterpolation } }
    public let entryCountPerSourceChannel: [UInt8], sourceChannelCount: Int, destinationChannelCount: Int; private let table: vImage_MultidimensionalTable
    public init<T: AccelerateBuffer>(entryCountPerSourceChannel: [UInt8], destinationChannelCount: Int, data: T) where T.Element == UInt16 {
      self.entryCountPerSourceChannel = entryCountPerSourceChannel; sourceChannelCount = entryCountPerSourceChannel.count; self.destinationChannelCount = destinationChannelCount; precondition(data.count >= entryCountPerSourceChannel.reduce(destinationChannelCount) { $0 * Int($1) }, "The table has too few entries")
      var error = 0; table = data.withUnsafeBufferPointer { vImageMultidimensionalTable_Create($0.baseAddress!, UInt32(entryCountPerSourceChannel.count), UInt32(destinationChannelCount), entryCountPerSourceChannel, kvImageMDTableHint_Float, 0, &error) }
    }
    deinit { vImageMultidimensionalTable_Release(table) }
    public func apply(sources: [vImage.PixelBuffer<PlanarF>], destinations: [vImage.PixelBuffer<PlanarF>], interpolation: InterpolationMethod) {
      precondition(sources.count == sourceChannelCount && destinations.count == destinationChannelCount, "The numbers of buffers don't fit the table"); let a = sources.map { $0.planes[0] }, b = destinations.map { $0.planes[0] }; let error = vImageMultiDimensionalInterpolatedLookupTable_PlanarF(a, b, nil, table, interpolation.number, 0); precondition(error == 0, "vImage error \(error)")
    }
    public func apply<SrcFormat: MultiplePlanePixelFormat, DestFormat: MultiplePlanePixelFormat>(source: vImage.PixelBuffer<SrcFormat>, destination: vImage.PixelBuffer<DestFormat>, interpolation: InterpolationMethod) where SrcFormat.PlanarPixelFormat == PlanarF, DestFormat.PlanarPixelFormat == PlanarF { apply(sources: source.parts, destinations: destination.parts, interpolation: interpolation) }
  }
}
