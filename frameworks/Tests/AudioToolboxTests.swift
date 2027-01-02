import AudioToolbox
import Foundation

private func format(_ rate: Double, _ channels: UInt32, _ bits: UInt32, float: Bool = false, big: Bool = false, separate: Bool = false) -> AudioStreamBasicDescription {
  let frame = bits / 8 * (separate ? 1 : channels)
  return .init(mSampleRate: rate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: (float ? kAudioFormatFlagIsFloat : kAudioFormatFlagIsSignedInteger) | kAudioFormatFlagIsPacked | (big ? kAudioFormatFlagIsBigEndian : 0) | (separate ? kAudioFormatFlagIsNonInterleaved : 0),
               mBytesPerPacket: frame, mFramesPerPacket: 1, mBytesPerFrame: frame, mChannelsPerFrame: channels, mBitsPerChannel: bits, mReserved: 0)
}
nonisolated(unsafe) private var rendered = 0, played: [Int] = [], buffersGiven = 0

@main struct AudioToolboxTests {
  static func main() { files(); converted(); extended(); extendedCompressed(); queues(); units(); effects(); graph(); finish("AudioToolbox") }
  static func at(_ name: String) -> NSURL { NSURL(fileURLWithPath: NSTemporaryDirectory() + "/at-\(getpid())-" + name) }

  static func property<T>(_ file: AudioFileID, _ id: AudioFilePropertyID, _ start: T) -> T { var value = start, size = UInt32(MemoryLayout<T>.size); same(AudioFileGetProperty(file, id, &size, &value), 0, "property \(id)"); return value }
  static func files() {
    let sound: [Int16] = (0..<1000).map { Int16($0 * 30) }
    for (name, type, big) in [("a.wav", kAudioFileWAVEType, false), ("a.aiff", kAudioFileAIFFType, true), ("a.aifc", kAudioFileAIFCType, false), ("a.caf", kAudioFileCAFType, false), ("b.caf", kAudioFileCAFType, true)] {
      let url = at(name); var about = format(22050, 2, 16, big: big), file: AudioFileID?, packets: UInt32 = 500
      same(AudioFileCreateWithURL(url, type, &about, .eraseFile, &file), 0, "\(name) created")
      let data = sound.map { big ? $0.bigEndian : $0 }
      same(AudioFileWritePackets(file!, false, 2000, nil, 0, &packets, data), 0, "\(name) written"); same(packets, 500, "\(name) packets written")
      let info: NSDictionary = ["title": "Test", "artist": "Somebody"]; var unmanaged = Unmanaged.passUnretained(info); same(AudioFileSetProperty(file!, kAudioFilePropertyInfoDictionary, 8, &unmanaged), 0, "\(name) info set"); same(AudioFileClose(file!), 0, "\(name) closed")
      file = nil; same(AudioFileOpenURL(url, .readPermission, 0, &file), 0, "\(name) opened"); guard let file else { continue }
      same(property(file, kAudioFilePropertyFileFormat, UInt32(0)), type, "\(name) type"); same(property(file, kAudioFilePropertyDataFormat, AudioStreamBasicDescription()), about, "\(name) format")
      same(property(file, kAudioFilePropertyAudioDataPacketCount, UInt64(0)), 500, "\(name) packet count"); same((property(file, kAudioFilePropertyEstimatedDuration, 0.0) * 1000).rounded(), 23, "\(name) milliseconds")
      same(property(file, kAudioFilePropertyBitRate, UInt32(0)), 705600, "\(name) bit rate")
      let offset = property(file, kAudioFilePropertyDataOffset, Int64(0)); same((try! Data(contentsOf: url as URL))[Int(offset) + 4..<Int(offset) + 6].map { $0 }, big ? [0, 60] : [60, 0], "\(name) offset")
      var read = [Int16](repeating: 0, count: 200), bytes: UInt32 = 400, many: UInt32 = 100
      same(AudioFileReadPacketData(file, false, &bytes, nil, 100, &many, &read), 0, "\(name) read"); same(many, 100, "\(name) packets read"); same(read.map { big ? Int16(bigEndian: $0) : $0 }, Array(sound[200..<400]), "\(name) sound")
      bytes = 400; many = 100; same(AudioFileReadPacketData(file, false, &bytes, nil, 450, &many, &read), kAudioFileEndOfFileError, "\(name) at the end"); same(many, 50, "\(name) rest")
      var dictionary: Unmanaged<CFDictionary>?, size: UInt32 = 8; same(AudioFileGetProperty(file, kAudioFilePropertyInfoDictionary, &size, &dictionary), 0, "\(name) info"); same(dictionary?.takeRetainedValue()["title"] as? String, "Test", "\(name) title")
      AudioFileClose(file); try? FileManager.default.removeItem(at: url as URL)
    }
    var file: AudioFileID?; same(AudioFileOpenURL(at("none"), .readPermission, 0, &file), kAudioFileFileNotFoundError, "no file")
    let text = at("text"); try! Data("hello there, this is text".utf8).write(to: text as URL); same(AudioFileOpenURL(text, .readPermission, 0, &file), kAudioFileUnsupportedFileTypeError, "not a sound")
    var little = format(8000, 1, 16); same(AudioFileCreateWithURL(text, kAudioFileAIFFType, &little, .eraseFile, &file), kAudioFileUnsupportedDataFormatError, "AIFF is big-endian"); try? FileManager.default.removeItem(at: text as URL)
    // MP3: ten frames of 128 kbit/s at 44.1 kHz, 417 bytes each
    let mp3 = at("a.mp3"); try! Data((0..<10).flatMap { _ in [0xFF, 0xFB, 0x90, 0x00] + [UInt8](repeating: 0, count: 413) }).write(to: mp3 as URL)
    same(AudioFileOpenURL(mp3, .readPermission, 0, &file), 0, "MP3"); let about = property(file!, kAudioFilePropertyDataFormat, AudioStreamBasicDescription())
    same([about.mFormatID, about.mFramesPerPacket, about.mChannelsPerFrame], [kAudioFormatMPEGLayer3, 1152, 2], "MP3 format"); same(property(file!, kAudioFilePropertyAudioDataPacketCount, UInt64(0)), 10, "MP3 packets"); same(property(file!, kAudioFilePropertyMaximumPacketSize, UInt32(0)), 417, "MP3 packet size")
    var descriptions = [AudioStreamPacketDescription](repeating: .init(), count: 3), bytes: UInt32 = 1000, many: UInt32 = 3, room = [UInt8](repeating: 0, count: 1000)
    same(AudioFileReadPacketData(file!, false, &bytes, &descriptions, 0, &many, &room), 0, "MP3 read"); same([many, bytes], [2, 834], "only whole packets"); same(descriptions[1].mStartOffset, 417, "second packet"); AudioFileClose(file!); try? FileManager.default.removeItem(at: mp3 as URL)
  }

  static func converted() {
    func convert<A, B>(_ from: AudioStreamBasicDescription, _ to: AudioStreamBasicDescription, _ input: [A], _ zero: B, _ count: Int) -> [B] {
      var from = from, to = to, converter: AudioConverterRef?; same(AudioConverterNew(&from, &to, &converter), 0, "converter"); guard let converter else { return [] }
      var out = [B](repeating: zero, count: count), size = UInt32(count * MemoryLayout<B>.stride)
      same(AudioConverterConvertBuffer(converter, UInt32(input.count * MemoryLayout<A>.stride), input, &size, &out), 0, "converted"); AudioConverterDispose(converter); return Array(out.prefix(Int(size) / MemoryLayout<B>.stride))
    }
    same(convert(format(8000, 1, 16), format(8000, 1, 32, float: true), [Int16(0), 16384, -32768], Float(0), 8), [0, 0.5, -1], "to float"); same(convert(format(8000, 1, 32, float: true), format(8000, 1, 16), [Float(0.5), 2, -2], Int16(0), 8), [16384, 32767, -32768], "to whole numbers, clipped")
    same(convert(format(8000, 1, 16), format(8000, 2, 16), [Int16(1), 2], Int16(0), 8), [1, 1, 2, 2], "one channel to two"); same(convert(format(8000, 2, 16), format(8000, 1, 16), [Int16(10), 20, 30, 50], Int16(0), 8), [15, 40], "two channels to one")
    same(convert(format(8000, 1, 16), format(16000, 1, 16), [Int16(0), 100, 200, 300], Int16(0), 16), [0, 50, 100, 150, 200, 250, 300, 300], "twice the rate"); same(convert(format(16000, 1, 16), format(8000, 1, 16), [Int16(0), 100, 200, 300], Int16(0), 16), [0, 200], "half the rate")
    same(convert(format(8000, 1, 24), format(8000, 1, 16), [UInt8(0), 0, 0x40, 0, 0, 0xC0], Int16(0), 4), [0x4000, -0x4000], "24 bits"); same(convert(format(8000, 1, 16), format(8000, 1, 16, big: true), [Int16(0x1234)], Int16(0), 4), [0x3412], "bytes swapped")
    let ulaw = AudioStreamBasicDescription(mSampleRate: 8000, mFormatID: kAudioFormatULaw, mFormatFlags: 0, mBytesPerPacket: 1, mFramesPerPacket: 1, mBytesPerFrame: 1, mChannelsPerFrame: 1, mBitsPerChannel: 8, mReserved: 0); var alaw = ulaw; alaw.mFormatID = kAudioFormatALaw
    same(convert(format(8000, 1, 16), ulaw, [Int16(0), 1000, -1000, 32000], UInt8(0), 8), [0xFF, 0xCE, 0x4E, 0x80], "µ-law"); same(convert(ulaw, format(8000, 1, 16), [UInt8(0xFF), 0xCE, 0x4E, 0x80], Int16(0), 8), [0, 988, -988, 32124], "from µ-law")
    for one in stride(from: -32000, through: 32000, by: 777) { let back = convert(alaw, format(8000, 1, 16), convert(format(8000, 1, 16), alaw, [Int16(one)], UInt8(0), 1), Int16(0), 1)[0]; check(abs(Int(back) - one) <= max(8, abs(one) / 30), "A-law of \(one) is \(back)") }
    var from = ulaw, to = format(8000, 1, 16), none: AudioConverterRef?; from.mFormatID = kAudioFormatMIDIStream; same(AudioConverterNew(&from, &to, &none), kAudioConverterErr_FormatNotSupported, "MIDI isn't sound")
  }

  static func extended() {
    let url = at("e.wav"); var about = format(8000, 1, 16), client = format(8000, 1, 32, float: true, separate: true), file: ExtAudioFileRef?
    same(ExtAudioFileCreateWithURL(url, kAudioFileWAVEType, &about, nil, AudioFileFlags.eraseFile.rawValue, &file), 0, "created"); same(ExtAudioFileSetProperty(file!, kExtAudioFileProperty_ClientDataFormat, 40, &client), 0, "client format")
    var wave = (0..<800).map { Float(sin(Double($0) / 10)) * 0.5 }
    wave.withUnsafeMutableBytes { raw in var list = AudioBufferList(mNumberBuffers: 1, mBuffers: .init(mNumberChannels: 1, mDataByteSize: 3200, mData: raw.baseAddress)); same(ExtAudioFileWrite(file!, 800, &list), 0, "written") }; ExtAudioFileDispose(file!)
    file = nil; same(ExtAudioFileOpenURL(url, &file), 0, "opened"); client.mSampleRate = 16000; same(ExtAudioFileSetProperty(file!, kExtAudioFileProperty_ClientDataFormat, 40, &client), 0, "twice the rate")
    var length: Int64 = 0, size: UInt32 = 8; same(ExtAudioFileGetProperty(file!, kExtAudioFileProperty_FileLengthFrames, &size, &length), 0, "length"); same(length, 800, "frames in the file")
    var out: [Float] = [], room = [Float](repeating: 0, count: 256)
    while true { var frames: UInt32 = 256; room.withUnsafeMutableBytes { raw in var list = AudioBufferList(mNumberBuffers: 1, mBuffers: .init(mNumberChannels: 1, mDataByteSize: 1024, mData: raw.baseAddress)); same(ExtAudioFileRead(file!, &frames, &list), 0, "read") }; if frames == 0 { break }; out += room.prefix(Int(frames)) }
    same(out.count, 1600, "frames read"); check((0..<800).allSatisfy { abs(out[2 * $0] - wave[$0]) < 0.0001 }, "the same sound")
    same(ExtAudioFileSeek(file!, 100), 0, "seek"); var place: Int64 = 0; same(ExtAudioFileTell(file!, &place), 0, "tell"); same(place, 100, "place"); ExtAudioFileDispose(file!); try? FileManager.default.removeItem(at: url as URL)
  }

  /// Compressed files come out as samples too, and the same ones after a jump as when read from the start.
  static func extendedCompressed() {
    for kind in ["mp3", "m4a"] {
      let url = at("tone." + kind), make = Process(); make.executableURL = URL(fileURLWithPath: "/usr/bin/env")
      make.arguments = ["ffmpeg", "-v", "error", "-nostdin", "-y", "-f", "lavfi", "-i", "aevalsrc=0.5*sin(300*t*t*6.2832)|0.25*sin(700*t*6.2832):s=44100:d=2", "-b:a", "256k"] + (kind == "m4a" ? ["-aac_pns", "0"] : []) + [(url as URL).path]
      try! make.run(); make.waitUntilExit(); defer { try? FileManager.default.removeItem(at: url as URL) }; same(make.terminationStatus, 0, kind + " made")
      var file: ExtAudioFileRef?, client = format(44100, 2, 32, float: true, separate: true); same(ExtAudioFileOpenURL(url, &file), 0, kind + " opened"); same(ExtAudioFileSetProperty(file!, kExtAudioFileProperty_ClientDataFormat, 40, &client), 0, "client format")
      func read(_ wanted: Int) -> [[Float]] {
        let room = UnsafeMutablePointer<Float>.allocate(capacity: 2 * wanted), list = AudioBufferList.allocate(maximumBuffers: 2); defer { room.deallocate(); free(list.unsafeMutablePointer) }
        for i in 0..<2 { list[i] = .init(mNumberChannels: 1, mDataByteSize: UInt32(wanted * 4), mData: room + i * wanted) }
        var frames = UInt32(wanted); same(ExtAudioFileRead(file!, &frames, list.unsafeMutablePointer), 0, kind + " read"); return (0..<2).map { Array(UnsafeBufferPointer(start: room + $0 * wanted, count: Int(frames))) }
      }
      // ffmpeg's AAC overshoots at the start, and would put in random noise
      let all = read(40000), peaks = all.map { $0.dropFirst(8000).map(abs).max() ?? 0 }; same(all[0].count, 40000, kind + " frames"); check(abs(peaks[0] - 0.5) < 0.05 && abs(peaks[1] - 0.25) < 0.05, "\(kind) is heard: \(peaks)")
      for start in [0, 777, 30000] {
        same(ExtAudioFileSeek(file!, Int64(start)), 0, "seek"); let part = read(3000); var place: Int64 = 0; ExtAudioFileTell(file!, &place); same(place, Int64(start + 3000), "place")
        check((0..<2).allSatisfy { c in (0..<3000).allSatisfy { abs(part[c][$0] - all[c][start + $0]) < 0.01 } }, "\(kind) from \(start)")
      }
      same(ExtAudioFileSeek(file!, 80000), 0, "near the end"); check((1...20000).contains(read(44100)[0].count), "the rest"); same(read(100)[0].count, 0, "nothing after the end"); ExtAudioFileDispose(file!)
    }
  }

  static func queues() {
    var about = format(8000, 1, 16), queue: AudioQueueRef?, buffers: [AudioQueueBufferRef] = []
    same(AudioQueueNewOutput(&about, { user, queue, buffer in played.append(Int(bitPattern: buffer.pointee.mUserData)); if played.count == 6 { AudioQueueStop(queue, false) } else if played.count < 4 { AudioQueueEnqueueBuffer(queue, buffer, 0, nil) } }, nil, CFRunLoopGetCurrent(), nil, 0, &queue), 0, "queue")
    AudioQueueAddPropertyListener(queue!, kAudioQueueProperty_IsRunning, { _, queue, _ in var on: UInt32 = 9, size: UInt32 = 4; _ = AudioQueueGetProperty(queue, kAudioQueueProperty_IsRunning, &on, &size); played.append(100 + Int(on)); if on == 0 { CFRunLoopStop(CFRunLoopGetMain()) } }, nil)
    for i in 1...3 { var buffer: AudioQueueBufferRef?; same(AudioQueueAllocateBuffer(queue!, 800, &buffer), 0, "buffer"); buffer!.pointee.mAudioDataByteSize = 800; buffer!.pointee.mUserData = UnsafeMutableRawPointer(bitPattern: i); buffers.append(buffer!); same(AudioQueueEnqueueBuffer(queue!, buffer!, 0, nil), 0, "enqueued") }
    same(AudioQueueEnqueueBuffer(queue!, buffers[0], 0, nil), kAudioQueueErr_BufferEnqueuedTwice, "twice"); let start = Date(); same(AudioQueueStart(queue!, nil), 0, "started")
    CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 5, false); let took = Date().timeIntervalSince(start)
    same(played, [101, 1, 2, 3, 1, 2, 100], "in order"); check(took > 0.2 && took < 1.5, "takes as long as the sound: \(took)"); AudioQueueDispose(queue!, true)
    // Recording
    played = []; let on = DispatchQueue(label: "record"); queue = nil
    same(AudioQueueNewInputWithDispatchQueue(&queue, &about, 0, on) { queue, buffer, _, frames, _ in buffersGiven += Int(frames); if buffersGiven < 1600 { AudioQueueEnqueueBuffer(queue, buffer, 0, nil) } }, 0, "input queue")
    var buffer: AudioQueueBufferRef?; _ = AudioQueueAllocateBuffer(queue!, 800, &buffer); AudioQueueEnqueueBuffer(queue!, buffer!, 0, nil); AudioQueueStart(queue!, nil); usleep(500_000); on.sync {}; same(buffersGiven, 1600, "recorded frames"); AudioQueueStop(queue!, true); AudioQueueDispose(queue!, true)
  }

  static func unit(_ type: OSType, _ subtype: OSType) -> AudioUnit { var about = AudioComponentDescription(componentType: type, componentSubType: subtype, componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0), made: AudioUnit?; same(AudioComponentInstanceNew(AudioComponentFindNext(nil, &about)!, &made), 0, "unit"); return made! }
  static func set<T>(_ unit: AudioUnit, _ property: AudioUnitPropertyID, _ scope: AudioUnitScope, _ element: UInt32, _ value: T) { var value = value; same(AudioUnitSetProperty(unit, property, scope, element, &value, UInt32(MemoryLayout<T>.size)), 0, "property \(property)") }
  static func render(_ unit: AudioUnit, _ frames: Int) -> [Float] {
    let list = AudioBufferList.allocate(maximumBuffers: 2); defer { free(list.unsafeMutablePointer) }; for i in 0..<2 { list[i] = .init(mNumberChannels: 1, mDataByteSize: UInt32(frames * 4), mData: nil) }
    var at = AudioTimeStamp(); at.mFlags = .sampleTimeValid; same(AudioUnitRender(unit, nil, &at, 0, UInt32(frames), list.unsafeMutablePointer), 0, "rendered"); return (0..<2).flatMap { Array(UnsafeBufferPointer(start: list[$0].mData!.assumingMemoryBound(to: Float.self), count: frames)) }
  }
  /// Gives the number in its context to every sample.
  nonisolated(unsafe) static let steady: AURenderCallback = { user, _, _, _, frames, list in for one in UnsafeMutableAudioBufferListPointer(list!) { for i in 0..<Int(frames) { one.mData!.assumingMemoryBound(to: Float.self)[i] = Float(Int(bitPattern: user)) / 16 } }; rendered += Int(frames); return noErr }
  static func units() {
    let mixer = unit(kAudioUnitType_Mixer, kAudioUnitSubType_MultiChannelMixer); set(mixer, kAudioUnitProperty_ElementCount, kAudioUnitScope_Input, 0, UInt32(2))
    set(mixer, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, AURenderCallbackStruct(inputProc: steady, inputProcRefCon: .init(bitPattern: 4))); set(mixer, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 1, AURenderCallbackStruct(inputProc: steady, inputProcRefCon: .init(bitPattern: 8)))
    AudioUnitSetParameter(mixer, kMultiChannelMixerParam_Volume, kAudioUnitScope_Input, 1, 0.5, 0); AudioUnitInitialize(mixer); same(render(mixer, 3), [0.5, 0.5, 0.5, 0.5, 0.5, 0.5], "mixed")
    AudioUnitSetParameter(mixer, kMultiChannelMixerParam_Pan, kAudioUnitScope_Input, 1, 1, 0); same(render(mixer, 1), [0.25, 0.5], "to the right"); AudioUnitSetParameter(mixer, kMultiChannelMixerParam_Volume, kAudioUnitScope_Output, 0, 0, 0); same(render(mixer, 1), [0, 0], "turned down"); AudioComponentInstanceDispose(mixer)
    let low = unit(kAudioUnitType_Effect, kAudioUnitSubType_LowPassFilter), high = unit(kAudioUnitType_Effect, kAudioUnitSubType_HighPassFilter)
    for one in [low, high] { set(one, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, AURenderCallbackStruct(inputProc: steady, inputProcRefCon: .init(bitPattern: 8))); AudioUnitSetParameter(one, 0, kAudioUnitScope_Global, 0, 1000, 0); AudioUnitInitialize(one) }
    check(abs(render(low, 1000)[999] - 0.5) < 0.001, "a low-pass filter lets a steady value pass"); check(abs(render(high, 1000)[999]) < 0.001, "a high-pass filter takes it away"); AudioComponentInstanceDispose(low); AudioComponentInstanceDispose(high)
    // The output asks at the pace of the sound.
    let output = unit(kAudioUnitType_Output, kAudioUnitSubType_RemoteIO); rendered = 0; set(output, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, AURenderCallbackStruct(inputProc: steady, inputProcRefCon: .init(bitPattern: 8)))
    same(AudioOutputUnitStart(output), kAudioUnitErr_Uninitialized, "not initialized"); AudioUnitInitialize(output); same(AudioOutputUnitStart(output), 0, "started"); usleep(300_000); same(AudioOutputUnitStop(output), 0, "stopped"); check(rendered > 6000 && rendered < 20000, "asked for \(rendered) frames in 0.3 seconds"); usleep(30000); let then = rendered; usleep(50000); same(rendered, then, "silent after stopping"); AudioComponentInstanceDispose(output)
    var any = AudioComponentDescription(); any.componentType = kAudioUnitType_Effect; check(AudioComponentCount(&any) > 5, "effects")
  }
  /// A tone of 0.5. The number in its context counts the frames.
  nonisolated(unsafe) static let whistle: AURenderCallback = { user, _, _, _, frames, list in
    let state = user.assumingMemoryBound(to: Double.self); for one in UnsafeMutableAudioBufferListPointer(list!) { for i in 0..<Int(frames) { let t = state[1] + Double(i); one.mData!.assumingMemoryBound(to: Float.self)[i] = t < state[2] ? Float(0.5 * sin(2 * .pi * state[0] * t / 44100)) : 0 } }; state[1] += Double(frames); return noErr
  }
  static func through(_ kind: OSType, type: OSType = kAudioUnitType_Effect, _ hertz: Double, seconds: Double = 0.5, lasting: Double = 9, _ parameters: [UInt32: Float]) -> [Float] {
    let state = UnsafeMutablePointer<Double>.allocate(capacity: 3); state[0] = hertz; state[1] = 0; state[2] = lasting * 44100; defer { state.deallocate() }
    let one = unit(type, kind); defer { AudioComponentInstanceDispose(one) }; set(one, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, AURenderCallbackStruct(inputProc: whistle, inputProcRefCon: state)); AudioUnitInitialize(one)
    for (id, value) in parameters { same(AudioUnitSetParameter(one, id, kAudioUnitScope_Global, 0, value, 0), 0, "set") }
    var heard: [Float] = []; while heard.count < Int(seconds * 44100) { let next = render(one, 512); heard += next[..<512] }; return heard
  }
  static func loud(_ sound: [Float], _ hertz: Double, from: Double = 0.2, to: Double = 0.5) -> Double {
    let part = sound[Int(from * 44100)..<min(Int(to * 44100), sound.count)]; var a = 0.0, b = 0.0; for (i, x) in part.enumerated() { let w = 2 * .pi * hertz * Double(i) / 44100; a += Double(x) * cos(w); b += Double(x) * sin(w) }; return 2 * (a * a + b * b).squareRoot() / Double(part.count)
  }
  static func near(_ a: Double, _ b: Double, _ by: Double, _ what: String, line: Int = #line) { check(abs(a - b) <= by, "\(what): \(a), not \(b)", line: line) }
  static func effects() {
    // Equalizers
    near(loud(through(kAudioUnitSubType_LowPassFilter, 1000, [0: 1000]), 1000), 0.3536, 0.005, "3 dB down where it starts"); near(loud(through(kAudioUnitSubType_LowPassFilter, 1000, [0: 1000, 1: 6]), 1000), 0.7055, 0.01, "6 dB of resonance"); check(loud(through(kAudioUnitSubType_LowPassFilter, 8000, [0: 1000]), 8000) < 0.02, "high tones go")
    near(loud(through(kAudioUnitSubType_HighPassFilter, 8000, [0: 1000]), 8000), 0.5, 0.005, "high tones stay"); near(loud(through(kAudioUnitSubType_BandPassFilter, 5000, [:]), 5000), 0.5, 0.005, "the middle of the band"); check(loud(through(kAudioUnitSubType_BandPassFilter, 500, [:]), 500) < 0.05, "outside of it")
    near(loud(through(kAudioUnitSubType_ParametricEQ, 2000, [2: 6]), 2000), 0.5 * 1.995, 0.01, "6 dB up"); near(loud(through(kAudioUnitSubType_LowShelfFilter, 30, [0: 200, 1: -12]), 30, to: 0.4), 0.5 * 0.2512, 0.02, "12 dB down below"); near(loud(through(kAudioUnitSubType_HighShelfFilter, 18000, [1: -6]), 18000), 0.5 * 0.501, 0.03, "6 dB down above")
    near(loud(through(kAudioUnitSubType_NBandEQ, 1000, [4000: 12]), 1000), 0.5, 0.001, "bands are off at first"); near(loud(through(kAudioUnitSubType_NBandEQ, 3000, [1001: 0, 3001: 3000, 4001: -12]), 3000), 0.5 * 0.2512, 0.01, "the second band")
    // Loudness
    let limited = through(kAudioUnitSubType_PeakLimiter, 1000, [2: 20]); check(limited.allSatisfy { abs($0) <= 1 } && loud(limited, 1000) > 0.9, "loud, but not over 1")
    near(loud(through(kAudioUnitSubType_PeakLimiter, 1000, [:]), 1000), 0.5, 0.01, "as it was"); near(loud(through(kAudioUnitSubType_DynamicsProcessor, 1000, [0: -30, 1: 5]), 1000), 0.056, 0.01, "compressed"); near(loud(through(kAudioUnitSubType_DynamicsProcessor, 1000, [0: 20]), 1000), 0.5, 0.01, "under the threshold")
    // Echoes
    let echo = through(kAudioUnitSubType_Delay, 1000, seconds: 0.6, lasting: 0.1, [0: 50, 1: 0.2, 3: 22050]); near(loud(echo, 1000, from: 0.02, to: 0.1), 0.25, 0.01, "half is dry"); near(loud(echo, 1000, from: 0.12, to: 0.19), 0, 0.005, "a gap"); near(loud(echo, 1000, from: 0.22, to: 0.3), 0.25, 0.03, "echo"); near(loud(echo, 1000, from: 0.42, to: 0.5), 0.125, 0.03, "and again")
    let room = through(kAudioUnitSubType_Reverb2, 1000, seconds: 1.5, lasting: 0.1, [4: 1]); func size(_ a: Double, _ b: Double) -> Float { room[Int(a * 44100)..<Int(b * 44100)].map(abs).max()! }
    check(size(0.15, 0.3) > 0.01, "goes on"); check(size(1.2, 1.4) < size(0.15, 0.3) / 50 && size(1.2, 1.4) > 0, "a thousandth after a second: \(size(0.15, 0.3)), \(size(1.2, 1.4))")
    // Overtones, two tones that multiply, speed
    check(loud(through(kAudioUnitSubType_Distortion, 1000, [2: 0, 5: 0, 8: 10, 9: 100, 14: 0, 15: 100]), 3000) > 0.05, "a cubic curve has the third overtone"); let ring = through(kAudioUnitSubType_Distortion, 1000, [2: 0, 5: 0, 9: 0, 10: 200, 12: 0, 13: 100, 14: -20, 15: 100]); check(loud(ring, 1200) > 0.01 && loud(ring, 1000) < 0.002, "sums and differences")
    let up = through(kAudioUnitSubType_NewTimePitch, type: kAudioUnitType_FormatConverter, 500, [1: 1200]); near(loud(up, 1000), 0.5, 0.05, "an octave up"); near(loud(through(kAudioUnitSubType_Varispeed, type: kAudioUnitType_FormatConverter, 500, [0: 1.5]), 750), 0.5, 0.01, "faster and higher"); near(loud(through(kAudioUnitSubType_NewTimePitch, type: kAudioUnitType_FormatConverter, 500, [0: 2]), 500), 0.5, 0.05, "faster only")

    // What a unit says about its parameters
    let limiter = unit(kAudioUnitType_Effect, kAudioUnitSubType_PeakLimiter); var size: UInt32 = 0, value: Float = 0; same(AudioUnitGetPropertyInfo(limiter, kAudioUnitProperty_ParameterList, 0, 0, &size, nil), 0, "list"); same(size, 12, "three"); var ids = [UInt32](repeating: 9, count: 3); same(AudioUnitGetProperty(limiter, kAudioUnitProperty_ParameterList, 0, 0, &ids, &size), 0, "list"); same(ids, [0, 1, 2], "their numbers")
    var info = AudioUnitParameterInfo(); size = UInt32(MemoryLayout<AudioUnitParameterInfo>.size); same(AudioUnitGetProperty(limiter, kAudioUnitProperty_ParameterInfo, 0, 2, &info, &size), 0, "info"); same(info.minValue, -40, "least"); same(info.maxValue, 40, "most"); same(info.unit, .decibels, "unit"); same(info.cfNameString!.takeRetainedValue() as String, "pre-gain", "name")
    same(AudioUnitGetParameter(limiter, kLimiterParam_AttackTime, 0, 0, &value), 0, "get"); same(value, 0.012, "at first"); var off = UInt32(1); same(AudioUnitSetProperty(limiter, kAudioUnitProperty_BypassEffect, 0, 0, &off, 4), 0, "bypass"); AudioComponentInstanceDispose(limiter)

    // A matrix: silent until its volumes are set
    let matrix = unit(kAudioUnitType_Mixer, kAudioUnitSubType_MatrixMixer); set(matrix, kAudioUnitProperty_ElementCount, kAudioUnitScope_Input, 0, UInt32(2)); for i in 0..<2 { set(matrix, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, UInt32(i), AURenderCallbackStruct(inputProc: steady, inputProcRefCon: .init(bitPattern: 4 + 4 * i))) }; AudioUnitInitialize(matrix); same(render(matrix, 1), [0, 0], "silent")
    AudioUnitSetParameter(matrix, kMatrixMixerParam_Volume, kAudioUnitScope_Global, .max, 1, 0); for i in 0..<4 as Range<UInt32> { AudioUnitSetParameter(matrix, kMatrixMixerParam_Volume, kAudioUnitScope_Input, i, 1, 0) }; for i in 0..<2 as Range<UInt32> { AudioUnitSetParameter(matrix, kMatrixMixerParam_Volume, kAudioUnitScope_Output, i, 1, 0) }
    AudioUnitSetParameter(matrix, kMatrixMixerParam_Volume, kAudioUnitScope_Global, 0 << 16 | 1, 1, 0); AudioUnitSetParameter(matrix, kMatrixMixerParam_Volume, kAudioUnitScope_Global, 3 << 16 | 0, 0.5, 0); same(render(matrix, 1), [0.25, 0.25], "crossed"); AudioUnitSetParameter(matrix, kMatrixMixerParam_Volume, kAudioUnitScope_Global, 3 << 16 | 0, 1, 0); same(render(matrix, 1), [0.5, 0.25], "louder")
    var levels = [Float](repeating: 9, count: 15); size = 60; same(AudioUnitGetProperty(matrix, kAudioUnitProperty_MatrixLevels, 0, 0, &levels, &size), 0, "levels"); same(levels, [0, 1, 1, 0, 0, 1, 0, 0, 1, 1, 0, 1, 1, 1, 1], "all levels"); AudioComponentInstanceDispose(matrix)
  }
  static func graph() {
    var graph: AUGraph?, output = AudioComponentDescription(componentType: kAudioUnitType_Output, componentSubType: kAudioUnitSubType_GenericOutput, componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0), mixer = output, end: AUNode = 0, middle: AUNode = 0, unit: AudioUnit?
    mixer.componentType = kAudioUnitType_Mixer; mixer.componentSubType = kAudioUnitSubType_MultiChannelMixer
    same(NewAUGraph(&graph), 0, "graph"); same(AUGraphAddNode(graph!, &output, &end), 0, "output node"); same(AUGraphAddNode(graph!, &mixer, &middle), 0, "mixer node"); same(AUGraphAddNode(graph!, &output, &end), kAUGraphErr_OutputNodeErr, "one output only")
    same(AUGraphConnectNodeInput(graph!, middle, 0, end, 0), 0, "connected"); same(AUGraphOpen(graph!), 0, "open"); var call = AURenderCallbackStruct(inputProc: steady, inputProcRefCon: .init(bitPattern: 12)); same(AUGraphSetNodeInputCallback(graph!, middle, 0, &call), 0, "callback"); same(AUGraphInitialize(graph!), 0, "ready")
    same(AUGraphNodeInfo(graph!, end, nil, &unit), 0, "node"); same(render(unit!, 2), [0.75, 0.75, 0.75, 0.75], "through the graph"); same(DisposeAUGraph(graph!), 0, "gone")
  }
}
