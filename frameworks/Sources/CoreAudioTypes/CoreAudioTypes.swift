@_exported import Foundation

public typealias AudioFormatID = UInt32
public typealias AudioFormatFlags = UInt32
public typealias AudioChannelLayoutTag = UInt32
public let kAudioFormatLinearPCM: AudioFormatID = 0x6C70636D, kAudioFormatMPEG4AAC: AudioFormatID = 0x61616320, kAudioFormatAPAC: AudioFormatID = 0x61706163, kAudioFormatAppleLossless: AudioFormatID = 0x616C6163, kAudioFormatMPEGLayer3: AudioFormatID = 0x2E6D7033
public let kAudioFormatOpus: AudioFormatID = 0x6F707573, kAudioFormatFLAC: AudioFormatID = 0x666C6163, kAudioFormatULaw: AudioFormatID = 0x756C6177, kAudioFormatALaw: AudioFormatID = 0x616C6177, kAudioFormatMPEG4AAC_HE: AudioFormatID = 0x61616368
public let kAudioFormatFlagIsFloat: AudioFormatFlags = 1, kAudioFormatFlagIsBigEndian: AudioFormatFlags = 2, kAudioFormatFlagIsSignedInteger: AudioFormatFlags = 4, kAudioFormatFlagIsPacked: AudioFormatFlags = 8
public let kAudioFormatFlagIsNonInterleaved: AudioFormatFlags = 32, kAudioFormatFlagsNativeEndian: AudioFormatFlags = 0, kAudioFormatFlagsNativeFloatPacked: AudioFormatFlags = 9
public let kAudioChannelLayoutTag_Mono: AudioChannelLayoutTag = 100 << 16 | 1, kAudioChannelLayoutTag_Stereo: AudioChannelLayoutTag = 101 << 16 | 2

public struct AudioStreamBasicDescription: Equatable, Sendable {
  public var mSampleRate = 0.0, mFormatID: AudioFormatID = 0, mFormatFlags: AudioFormatFlags = 0, mBytesPerPacket: UInt32 = 0, mFramesPerPacket: UInt32 = 0, mBytesPerFrame: UInt32 = 0, mChannelsPerFrame: UInt32 = 0
  public var mBitsPerChannel: UInt32 = 0, mReserved: UInt32 = 0
  public init() {}
  public init(mSampleRate: Double, mFormatID: AudioFormatID, mFormatFlags: AudioFormatFlags, mBytesPerPacket: UInt32, mFramesPerPacket: UInt32, mBytesPerFrame: UInt32, mChannelsPerFrame: UInt32, mBitsPerChannel: UInt32, mReserved: UInt32) {
    self.mSampleRate = mSampleRate; self.mFormatID = mFormatID; self.mFormatFlags = mFormatFlags; self.mBytesPerPacket = mBytesPerPacket; self.mFramesPerPacket = mFramesPerPacket; self.mBytesPerFrame = mBytesPerFrame
    self.mChannelsPerFrame = mChannelsPerFrame; self.mBitsPerChannel = mBitsPerChannel; self.mReserved = mReserved
  }
}
public struct AudioBuffer {
  public var mNumberChannels: UInt32, mDataByteSize: UInt32, mData: UnsafeMutableRawPointer?
  public init(mNumberChannels: UInt32 = 0, mDataByteSize: UInt32 = 0, mData: UnsafeMutableRawPointer? = nil) { self.mNumberChannels = mNumberChannels; self.mDataByteSize = mDataByteSize; self.mData = mData }
}
/// A count, and the first of that many buffers.
public struct AudioBufferList {
  public var mNumberBuffers: UInt32, mBuffers: AudioBuffer
  public init(mNumberBuffers: UInt32 = 0, mBuffers: AudioBuffer = .init()) { self.mNumberBuffers = mNumberBuffers; self.mBuffers = mBuffers }
  public static func sizeInBytes(maximumBuffers: Int) -> Int { MemoryLayout<AudioBufferList>.size + (maximumBuffers - 1) * MemoryLayout<AudioBuffer>.stride }
  public static func allocate(maximumBuffers: Int) -> UnsafeMutableAudioBufferListPointer {
    let raw = UnsafeMutableRawPointer.allocate(byteCount: sizeInBytes(maximumBuffers: maximumBuffers), alignment: 16); raw.initializeMemory(as: UInt8.self, repeating: 0, count: sizeInBytes(maximumBuffers: maximumBuffers))
    let list = UnsafeMutableAudioBufferListPointer(raw.assumingMemoryBound(to: AudioBufferList.self)); list.count = maximumBuffers; return list
  }
}
public struct UnsafeMutableAudioBufferListPointer: MutableCollection, RandomAccessCollection {
  public var unsafeMutablePointer: UnsafeMutablePointer<AudioBufferList>
  public init(_ pointer: UnsafeMutablePointer<AudioBufferList>) { unsafeMutablePointer = pointer }
  public init?(_ pointer: UnsafeMutablePointer<AudioBufferList>?) { guard let pointer else { return nil }; unsafeMutablePointer = pointer }
  public var unsafePointer: UnsafePointer<AudioBufferList> { .init(unsafeMutablePointer) }
  public var count: Int { get { Int(unsafeMutablePointer.pointee.mNumberBuffers) } nonmutating set { unsafeMutablePointer.pointee.mNumberBuffers = UInt32(newValue) } }
  public var startIndex: Int { 0 }
  public var endIndex: Int { count }
  private var first: UnsafeMutablePointer<AudioBuffer> { (UnsafeMutableRawPointer(unsafeMutablePointer) + MemoryLayout<AudioBufferList>.offset(of: \.mBuffers)!).assumingMemoryBound(to: AudioBuffer.self) }
  public subscript(index: Int) -> AudioBuffer { get { first[index] } nonmutating set { first[index] = newValue } }
}
