import AVFoundation
import UIKit

/// Moves the simulator's clock, which draws the frames.
let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)
@MainActor func turn(_ s: Double = 0.05) { for _ in 0..<Int(s * 60 + 0.5) { RunLoop.main.run(until: Date().addingTimeInterval(1 / 60)); clock(1 / 60) } }
func frame(_ gray: UInt8, at t: CMTime, now: Bool = false) -> CMSampleBuffer {
  var b: CVPixelBuffer?; CVPixelBufferCreate(nil, 4, 2, kCVPixelFormatType_32BGRA, nil, &b)
  CVPixelBufferLockBaseAddress(b!, []); memset(CVPixelBufferGetBaseAddress(b!)!, Int32(gray), CVPixelBufferGetDataSize(b!)); CVPixelBufferUnlockBaseAddress(b!, [])
  var f: CMVideoFormatDescription?; _ = CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil, imageBuffer: b!, formatDescriptionOut: &f)
  let s = try! CMSampleBuffer(imageBuffer: b!, formatDescription: f!, sampleTiming: CMSampleTimingInfo(duration: .invalid, presentationTimeStamp: t, decodeTimeStamp: .invalid))
  if now, let a = CMSampleBufferGetSampleAttachmentsArray(s, createIfNecessary: true) {
    // As apps do it
    let d = unsafeBitCast(CFArrayGetValueAtIndex(a, 0), to: CFMutableDictionary.self)
    CFDictionarySetValue(d, Unmanaged.passUnretained(kCMSampleAttachmentKey_DisplayImmediately).toOpaque(), Unmanaged.passUnretained(kCFBooleanTrue).toOpaque())
  }
  return s
}

@main struct SampleBufferDisplayTests {
  @MainActor static func main() {
    let host = CMClock.hostTimeClock, base = try! CMTimebase(sourceClock: host)
    same(base.time.seconds, 0, "a timebase starts at zero"); same(base.rate, 0, "and stands still")
    let s = host.time
    try! base.setRate(2, anchorTime: CMTime(seconds: 10, preferredTimescale: 600), immediateSourceTime: CMTimeSubtract(s, CMTime(seconds: 3, preferredTimescale: 600)))
    check(abs(base.time.seconds - 16) < 0.1, "twice as fast: \(base.time.seconds)")
    try! base.setRate(0); let still = base.time; turn(0.02); check(CMTimeCompare(still, base.time) == 0, "stops")
    try! base.setRate(1); check(abs(base.convertTime(CMTimeAdd(base.time, CMTime(value: 1, timescale: 1)), to: host).seconds - host.time.seconds - 1) < 0.05, "converts")
    check(CMSyncGetTime(host).isNumeric, "clocks as plain objects")

    let layer = AVSampleBufferDisplayLayer(), time = try! CMTimebase(sourceClock: host)
    layer.controlTimebase = time
    func gray() -> UInt8? { layer.contents.map { let d = ($0 as! CGImage).dataProvider!.data! as NSData; return d.bytes.load(as: UInt8.self) } }
    layer.enqueue(frame(20, at: CMTime(value: 2, timescale: 1))); layer.enqueue(frame(10, at: CMTime(value: 1, timescale: 1))); turn()
    check(gray() == nil && layer.status == .rendering && !layer.isReadyForDisplay, "waits for its time")
    try! time.setTime(CMTime(value: 1, timescale: 1)); turn(); same(gray(), 10, "the first by time, not by order"); check(layer.isReadyForDisplay, "ready")
    try! time.setTime(CMTime(value: 5, timescale: 1)); turn(); same(gray(), 20, "the last one that is due")
    layer.enqueue(frame(30, at: CMTime(value: 100, timescale: 1), now: true)); turn(); same(gray(), 30, "at once")
    layer.flush(); check(gray() == 30, "flushing keeps the picture"); layer.flushAndRemoveImage(); turn(); check(gray() == nil, "or not")

    nonisolated(unsafe) var n = 0
    let render = layer.sampleBufferRenderer, done = DispatchSemaphore(value: 0)
    render.requestMediaDataWhenReady(on: DispatchQueue(label: "frames")) {
      while render.isReadyForMoreMediaData, n < 50 { n += 1; render.enqueue(frame(UInt8(n), at: CMTime(value: CMTimeValue(n), timescale: 10))) }
      if n == 50 { render.stopRequestingMediaData(); done.signal() }
    }
    turn(); check(done.wait(timeout: .now()) == .success, "asks again when there is room"); turn(); same(gray(), 50, "all frames came")
    // Without a timebase, the machine's clock counts.
    let plain = AVSampleBufferDisplayLayer(); plain.enqueue(frame(1, at: CMTimeAdd(host.time, CMTime(seconds: 0.2, preferredTimescale: 600)))); turn(); check(plain.contents == nil, "too early")
    turn(0.3); check(plain.contents != nil, "on time")
    finish("Showing sample buffers")
  }
}
