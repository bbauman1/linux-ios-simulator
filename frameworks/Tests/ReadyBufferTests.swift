import CoreAudioTypes
import CoreMedia
import CoreVideo
import Foundation

// Block buffers and samples that are safe to hand between threads.
@main struct Main {
  static func main() throws {
    var m = CMMutableDataBlockBuffer(count: 6)
    m.replaceAll(repeating: 7); m.replaceSubrange(1..<3, with: Data([1, 2])); m[5] = 9
    same(m.count, 6, "bytes"); same(m[0], 7, "filled"); same(m[2], 2, "replaced")
    var more = CMMutableDataBlockBuffer(count: 2); more.replaceAll(with: Data([20, 21])); m.append(referenceOf: more)
    same(m.isContiguous, false, "two stretches"); same(m.isRangeContiguous(1..<4), true, "inside the first"); same(m.isRangeContiguous(5..<7), false, "across")
    let none = m.withContiguousStorageIfAvailable { $0.count }; same(none, nil, "not in one stretch")
    m.replaceSubrange(5..<7, with: Data([50, 60])); let count = m.withUnsafeBlockRegions { $0.map(\.count) }; same(count, [6, 2], "stretches")
    let r = CMReadOnlyDataBlockBuffer(m)
    same(Array(r), [7, 1, 2, 7, 7, 50, 60, 21], "read"); same(Data(r).count, 8, "as data"); same(Array(r[4..<7]), [7, 50, 60], "a slice"); same(r.regions.map(\.startIndex), [0, 6], "regions")
    let both = r + CMReadOnlyDataBlockBuffer(Data([99])); same(both.count, 9, "joined"); same(r.count, 8, "the first stays"); same(both.last, 99, "the end")
    let pool = CMMutableDataBlockBuffer.MemoryPool(ageOutDuration: 5)
    func place() -> UnsafeRawPointer? { let b = pool.makeBlockBuffer(count: 1000); return b.withContiguousStorageIfAvailable { $0.baseAddress } ?? nil }
    let one = place(), two = place(); same(one, two, "memory used again")

    var about = AudioStreamBasicDescription(mSampleRate: 1000, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked, mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2, mChannelsPerFrame: 1, mBitsPerChannel: 16, mReserved: 0)
    let format = try CMFormatDescription(audioStreamBasicDescription: about); about.mReserved = 0
    let sound = try CMReadySampleBuffer(audioDataBuffer: r, formatDescription: format, sampleCount: 4, presentationTimeStamp: CMTime(value: 5, timescale: 1))
    same(sound.sampleCount, 4, "samples"); same(sound.duration.seconds, 0.004, "length"); same(sound.totalSampleSize, 8, "size"); same(sound.content.count, 8, "its bytes")
    same(sound.sampleProperties[2].timing.presentationTimeStamp.seconds, 5.002, "time of one"); same(sound.sampleProperties[2].size, 2, "size of one")
    let any = CMReadySampleBuffer<CMSampleBuffer.DynamicContent>(sound); same(any.contentType, .dataBuffer, "kind")
    if case .dataBuffer(let d) = any.content { same(d.count, 8, "content") } else { check(false, "content") }
    check(CMReadySampleBuffer<CVReadOnlyPixelBuffer>(any) == nil, "no picture"); check(CMReadySampleBuffer<CMReadOnlyDataBlockBuffer>(any) != nil, "data again")

    let picture = CVReadOnlyPixelBuffer(try CVMutablePixelBuffer(.init(pixelFormatType: .init(rawValue: kCVPixelFormatType_32BGRA), size: .init(width: 4, height: 2))))
    let frame = try CMReadySampleBuffer(pixelBuffer: picture, presentationTimeStamp: .zero, duration: CMTime(value: 1, timescale: 30))
    same(frame.formatDescription.dimensions.width, 4, "format from the picture"); frame.outputPresentationTimeStamp = CMTime(value: 2, timescale: 1); same(frame.outputPresentationTimeStamp.seconds, 2, "shown later")
    let marker = CMReadySampleBuffer<Never>(markerAt: CMTime(value: 3, timescale: 1)); same(marker.markerTimeStamp.seconds, 3, "marker"); same(marker.contentType, .markerOnly, "only a marker")
    let eyes = [CMTaggedDynamicBuffer(tags: [], content: picture), CMTaggedDynamicBuffer(tags: [], content: frame)]
    let tagged = try CMReadySampleBuffer(taggedBuffers: eyes, presentationTimeStamp: .zero); same(tagged.content.count, 2, "two eyes"); same(tagged.contentType, .taggedBuffers, "kind")
    let kind = eyes[1].withUnsafeTaggedBuffer { b in if case .sampleBuffer = b.buffer { true } else { false } }; same(kind, true, "a sample inside")
    finish("Ready buffers")
  }
}
