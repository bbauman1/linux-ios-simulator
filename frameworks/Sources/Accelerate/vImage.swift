import Foundation

public typealias vImagePixelCount = UInt
public typealias vImage_Error = Int
public typealias vImage_Flags = UInt32
public typealias Pixel_8 = UInt8
public typealias Pixel_F = Float
public typealias Pixel_8888 = (UInt8, UInt8, UInt8, UInt8)

public struct vImage_Buffer {
    public var data: UnsafeMutableRawPointer!
    public var height, width: vImagePixelCount
    public var rowBytes: Int
    public init() { data = nil; height = 0; width = 0; rowBytes = 0 }
    public init(data: UnsafeMutableRawPointer!, height: vImagePixelCount, width: vImagePixelCount, rowBytes: Int) { self.data = data; self.height = height; self.width = width; self.rowBytes = rowBytes }
    /// Memory of its own, to be released with free().
    public init(width: Int, height: Int, bitsPerPixel: UInt32) throws {
        guard width > 0, height > 0 else { throw vImage.Error.invalidParameter }
        rowBytes = (width * Int(bitsPerPixel) / 8 + 15) / 16 * 16
        data = .allocate(byteCount: rowBytes * height, alignment: 16); self.width = UInt(width); self.height = UInt(height)
    }
    public func free() { data?.deallocate() }
}
public enum vImage { public enum Error: Int, Swift.Error {
  case noError = 0, roiLargerThanInputBuffer = -21766, invalidKernelSize = -21767, invalidEdgeStyle = -21768, invalidOffset_X = -21769, invalidOffset_Y = -21770, memoryAllocationError = -21771, nullPointerArgument = -21772, invalidParameter = -21773, bufferSizeMismatch = -21774, unknownFlagsBit = -21775
  case internalError = -21776, invalidRowBytes = -21777, invalidImageFormat = -21778, colorSyncIsAbsent = -21779, outOfPlaceOperationRequired = -21780, invalidImageObject = -21781, invalidCVImageFormat = -21782, unsupportedConversion = -21783, coreVideoIsAbsent = -21784
  public init(vImageError: vImage_Error) { self = Self(rawValue: vImageError) ?? .internalError }
} }

public let kvImageNoError = 0, kvImageRoiLargerThanInputBuffer = -21766, kvImageInvalidKernelSize = -21767, kvImageInvalidEdgeStyle = -21768, kvImageInvalidOffset_X = -21769, kvImageInvalidOffset_Y = -21770
public let kvImageMemoryAllocationError = -21771, kvImageNullPointerArgument = -21772, kvImageInvalidParameter = -21773, kvImageBufferSizeMismatch = -21774, kvImageUnknownFlagsBit = -21775
public let kvImageNoFlags = 0, kvImageLeaveAlphaUnchanged = 1, kvImageCopyInPlace = 2, kvImageBackgroundColorFill = 4, kvImageEdgeExtend = 8, kvImageDoNotTile = 16
public let kvImageHighQualityResampling = 32, kvImageTruncateKernel = 64, kvImageGetTempBufferSize = 128

/// Averages over boxes, in whole numbers. `rows` and `columns` list boxes that are applied after each other: one for a box, two for a tent.
private func blur(_ source: vImage_Buffer, _ out: vImage_Buffer, _ channels: Int, _ x0: Int, _ y0: Int, _ height: Int, _ width: Int, tent: Bool, _ background: [UInt8]?, _ flags: Int) -> vImage_Error {
    guard flags & kvImageGetTempBufferSize == 0 else { return 0 }
    guard let from = source.data?.assumingMemoryBound(to: UInt8.self), let to = out.data?.assumingMemoryBound(to: UInt8.self) else { return kvImageNullPointerArgument }
    guard height % 2 == 1, width % 2 == 1 else { return kvImageInvalidKernelSize }
    let w = Int(out.width), h = Int(out.height), sw = Int(source.width), sh = Int(source.height)
    guard x0 >= 0 else { return kvImageInvalidOffset_X }
    guard y0 >= 0 else { return kvImageInvalidOffset_Y }
    guard x0 + w <= sw, y0 + h <= sh else { return kvImageRoiLargerThanInputBuffer }
    let edge = flags & (kvImageCopyInPlace | kvImageBackgroundColorFill | kvImageEdgeExtend | kvImageTruncateKernel)
    guard edge != 0, edge & (edge - 1) == 0, edge != kvImageBackgroundColorFill || background != nil else { return kvImageInvalidEdgeStyle }
    let truncates = edge == kvImageTruncateKernel, across = width / 2, down = height / 2
    let boxesX = tent ? [(width + 1) / 2, (width + 1) / 2] : [width], boxesY = tent ? [(height + 1) / 2, (height + 1) / 2] : [height]
    func slide(_ line: inout [Int], _ boxes: [Int]) {
        for box in boxes where box > 1 {
            var sum = line[0..<box - 1].reduce(0, +)
            for i in 0...(line.count - box) { sum += line[i + box - 1]; let first = line[i]; line[i] = sum; sum -= first }
            line.removeLast(box - 1)
        }
    }
    let area = boxesX.reduce(1, *) * boxesY.reduce(1, *)
    // How much of the kernel lies on the image, for each column and row.
    func covered(_ count: Int, _ offset: Int, _ reach: Int, _ size: Int, _ boxes: [Int]) -> [Int] {
        var line = (0..<count + 2 * reach).map { (0..<size).contains($0 + offset - reach) ? 1 : 0 }; slide(&line, boxes); return line
    }
    let coverX = covered(w, x0, across, sw, boxesX), coverY = covered(h, y0, down, sh, boxesY)
    guard w > 0, h > 0 else { return kvImageNoError }
    var result = [UInt8](repeating: 0, count: w * h)
    for channel in 0..<channels {
        if channel == 0, channels == 4, flags & kvImageLeaveAlphaUnchanged != 0 {
            for y in 0..<h { for x in 0..<w { to[y * out.rowBytes + x * 4] = from[(y + y0) * source.rowBytes + (x + x0) * 4] } }
            continue
        }
        let fill = background.map { Int($0[channel]) } ?? 0
        var rows = [Int](repeating: 0, count: w * (h + 2 * down))
        for y in 0..<h + 2 * down {
            let at = y + y0 - down, inside = (0..<sh).contains(at)
            var line = [Int](repeating: edge == kvImageBackgroundColorFill ? fill : 0, count: w + 2 * across)
            if inside || edge == kvImageEdgeExtend {
                let row = from + min(max(at, 0), sh - 1) * source.rowBytes + channel
                for x in 0..<line.count {
                    let column = x + x0 - across
                    if (0..<sw).contains(column) { line[x] = Int(row[column * channels]) } else if edge == kvImageEdgeExtend { line[x] = Int(row[min(max(column, 0), sw - 1) * channels]) }
                }
            }
            slide(&line, boxesX)
            rows.replaceSubrange(y * w..<(y + 1) * w, with: line)
        }
        for x in 0..<w {
            var line = (0..<h + 2 * down).map { rows[$0 * w + x] }
            slide(&line, boxesY)
            for y in 0..<h {
                let whole = coverX[x] * coverY[y], weight = truncates ? whole : area
                result[y * w + x] = edge == kvImageCopyInPlace && whole < area ? from[(y + y0) * source.rowBytes + (x + x0) * channels + channel] : UInt8((line[y] + weight / 2) / weight)
            }
        }
        for y in 0..<h { for x in 0..<w { to[y * out.rowBytes + x * channels + channel] = result[y * w + x] } }
    }
    return kvImageNoError
}
@discardableResult public func vImageBoxConvolve_ARGB8888(_ src: UnsafePointer<vImage_Buffer>, _ dest: UnsafePointer<vImage_Buffer>, _ tempBuffer: UnsafeMutableRawPointer?, _ srcOffsetToROI_X: vImagePixelCount, _ srcOffsetToROI_Y: vImagePixelCount,
                                                          _ kernel_height: UInt32, _ kernel_width: UInt32, _ backgroundColor: UnsafePointer<UInt8>?, _ flags: vImage_Flags) -> vImage_Error {
    blur(src.pointee, dest.pointee, 4, Int(srcOffsetToROI_X), Int(srcOffsetToROI_Y), Int(kernel_height), Int(kernel_width), tent: false, backgroundColor.map { Array(UnsafeBufferPointer(start: $0, count: 4)) }, Int(flags))
}
@discardableResult public func vImageTentConvolve_ARGB8888(_ src: UnsafePointer<vImage_Buffer>, _ dest: UnsafePointer<vImage_Buffer>, _ tempBuffer: UnsafeMutableRawPointer?, _ srcOffsetToROI_X: vImagePixelCount, _ srcOffsetToROI_Y: vImagePixelCount,
                                                           _ kernel_height: UInt32, _ kernel_width: UInt32, _ backgroundColor: UnsafePointer<UInt8>?, _ flags: vImage_Flags) -> vImage_Error {
    blur(src.pointee, dest.pointee, 4, Int(srcOffsetToROI_X), Int(srcOffsetToROI_Y), Int(kernel_height), Int(kernel_width), tent: true, backgroundColor.map { Array(UnsafeBufferPointer(start: $0, count: 4)) }, Int(flags))
}
@discardableResult public func vImageBoxConvolve_Planar8(_ src: UnsafePointer<vImage_Buffer>, _ dest: UnsafePointer<vImage_Buffer>, _ tempBuffer: UnsafeMutableRawPointer?, _ srcOffsetToROI_X: vImagePixelCount, _ srcOffsetToROI_Y: vImagePixelCount,
                                                        _ kernel_height: UInt32, _ kernel_width: UInt32, _ backgroundColor: Pixel_8, _ flags: vImage_Flags) -> vImage_Error {
    blur(src.pointee, dest.pointee, 1, Int(srcOffsetToROI_X), Int(srcOffsetToROI_Y), Int(kernel_height), Int(kernel_width), tent: false, [backgroundColor], Int(flags))
}
@discardableResult public func vImageTentConvolve_Planar8(_ src: UnsafePointer<vImage_Buffer>, _ dest: UnsafePointer<vImage_Buffer>, _ tempBuffer: UnsafeMutableRawPointer?, _ srcOffsetToROI_X: vImagePixelCount, _ srcOffsetToROI_Y: vImagePixelCount,
                                                         _ kernel_height: UInt32, _ kernel_width: UInt32, _ backgroundColor: Pixel_8, _ flags: vImage_Flags) -> vImage_Error {
    blur(src.pointee, dest.pointee, 1, Int(srcOffsetToROI_X), Int(srcOffsetToROI_Y), Int(kernel_height), Int(kernel_width), tent: true, [backgroundColor], Int(flags))
}
@discardableResult public func vImagePermuteChannels_ARGB8888(_ src: UnsafePointer<vImage_Buffer>, _ dest: UnsafePointer<vImage_Buffer>, _ permuteMap: UnsafePointer<UInt8>, _ flags: vImage_Flags) -> vImage_Error {
    let from = src.pointee, to = dest.pointee
    guard from.data != nil, to.data != nil else { return kvImageNullPointerArgument }
    guard to.width <= from.width, to.height <= from.height else { return kvImageRoiLargerThanInputBuffer }
    guard (0..<4).allSatisfy({ permuteMap[$0] < 4 }) else { return kvImageInvalidParameter }
    for y in 0..<Int(to.height) { for x in 0..<Int(to.width) {
        let a = from.data.advanced(by: y * from.rowBytes + x * 4).loadUnaligned(as: SIMD4<UInt8>.self)
        to.data.advanced(by: y * to.rowBytes + x * 4).storeBytes(of: SIMD4(a[Int(permuteMap[0])], a[Int(permuteMap[1])], a[Int(permuteMap[2])], a[Int(permuteMap[3])]), as: SIMD4<UInt8>.self)
    } }
    return kvImageNoError
}

private func convert<A, B>(_ source: UnsafePointer<vImage_Buffer>, _ out: UnsafePointer<vImage_Buffer>, _ change: (A) -> B) -> vImage_Error {
    let from = source.pointee, to = out.pointee
    guard let a = from.data, let b = to.data else { return kvImageNullPointerArgument }
    guard to.width <= from.width, to.height <= from.height else { return kvImageRoiLargerThanInputBuffer }
    for y in 0..<Int(to.height) {
        let a = (a + y * from.rowBytes).assumingMemoryBound(to: A.self), b = (b + y * to.rowBytes).assumingMemoryBound(to: B.self)
        for x in 0..<Int(to.width) { b[x] = change(a[x]) }
    }
    return kvImageNoError
}
/// Half floats to floats, and back
public func vImageConvert_Planar16FtoPlanarF(_ src: UnsafePointer<vImage_Buffer>, _ dest: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { convert(src, dest) { (v: UInt16) in Float(Float16(bitPattern: v)) } }
public func vImageConvert_PlanarFtoPlanar16F(_ src: UnsafePointer<vImage_Buffer>, _ dest: UnsafePointer<vImage_Buffer>, _ flags: vImage_Flags) -> vImage_Error { convert(src, dest) { (v: Float) in Float16(v).bitPattern } }
