import CoreGraphics
import CoreImage
import CoreMedia
import CoreVideo
import Dispatch
import Foundation
import FoundationAdditions
import Glibc
import ImageIO
internal import SimSound

// The stand-in camera. SIM_CAMERA names a picture or a video, which goes round and round; the back and the front camera both see it.
// The film stands for what is in front of a phone that is held upright. As on a phone, the sensor lies on its side: what an app gets
// is turned by its connection's videoRotationAngle, and 90 is upright.

struct Film: Sendable {
  let url: URL, size: CGSize, duration: Double, isStill: Bool, colors: VideoColors

  static let shared: Film? = {
    guard let name = ProcessInfo.processInfo.environment["SIM_CAMERA"], !name.isEmpty, name != "allow", name != "deny" else {
      simulatorHint("SIM_CAMERA", "There is no camera, as in Apple's simulator. Start the app with SIM_CAMERA=<picture or video> to give it one."); return nil
    }
    let url = URL(fileURLWithPath: name)
    guard let video = Media.probe(url)?.tracks.first(where: { $0.kind == .video }), video.size.width > 0, video.size.height > 0 else {
      FileHandle.standardError.write(Data("tapsim: SIM_CAMERA names \(name), which can't be read as a picture or a video. So there is no camera.\n".utf8)); return nil
    }
    let still = ["png", "mjpeg", "webp", "bmp", "tiff", "jpegls", "jpeg2000"].contains(video.codec) && video.duration < 0.1
    return Film(url: url, size: video.turned % 180 == 0 ? video.size : CGSize(width: video.size.height, height: video.size.width), duration: video.duration, isStill: still, colors: video.colors)
  }()
  /// The film started when the app first looked.
  private static let began = seconds
  static var seconds: Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e9 }
  static func place(_ t: Double) -> Double { guard let d = shared?.duration, d > 0 else { return 0 }; return max(0, t - began).truncatingRemainder(dividingBy: d) }

  struct View: Equatable, Sendable {
    /// The sensor's size, which is wider than high
    var width: Int, height: Int
    var angle = 90, mirrored = false, zoom = 1.0
    /// The angle that is upright, as the phone is held now
    var upright = 90
    var size: (Int, Int) { angle % 180 == 0 ? (width, height) : (height, width) }
    /// What ffmpeg does to the film. It fills the picture if that hides no more than a third of it. Else all of it is seen, on gray.
    var filter: String {
      let (w, h) = upright % 180 == 0 ? (width, height) : (height, width), film = Film.shared!.size, a = film.width / film.height, b = Double(w) / Double(h), colors = Film.shared!.colors.scale(to: .hd)
      let W = Int(Double(w) * zoom / 2) * 2, H = Int(Double(h) * zoom / 2) * 2
      var steps = max(a / b, b / a) <= 1.5
        ? ["scale=\(W):\(H):force_original_aspect_ratio=increase" + colors, "crop=\(w):\(h)"]
        : ["scale=\(W):\(H):force_original_aspect_ratio=decrease" + colors, "crop=min(iw\\,\(w)):min(ih\\,\(h))", "pad=\(w):\(h):(ow-iw)/2:(oh-ih)/2:color=0x808080"]
      switch (angle - upright + 360) % 360 { case 270: steps.append("transpose=cclock"); case 90: steps.append("transpose=clock"); case 180: steps += ["hflip", "vflip"]; default: break }
      if mirrored { steps.append("hflip") }
      return steps.joined(separator: ",")
    }
  }
  /// ffmpeg's arguments for the film from some time on
  func arguments(_ v: View, at t: Double) -> [String] {
    ["-v", "error", "-nostdin"] + (isStill ? [] : ["-stream_loop", "-1", "-ss", String(Film.place(t))]) + Media.source(url) + ["-an", "-vf", (isStill ? "" : "fps=30,") + v.filter]
  }
  func picture(_ v: View, at t: Double) -> CGImage? {
    let (w, h) = v.size
    guard let (p, out) = Media.start("ffmpeg", arguments(v, at: t) + ["-frames:v", "1", "-pix_fmt", "rgba", "-f", "rawvideo", "pipe:1"]) else { return nil }
    let data = out.readDataToEndOfFile(); p.finish()
    return Media.image(data, w, h)
  }
}

/// What one output sees, frame by frame
private final class Reel: @unchecked Sendable {
  let view: Film.View, kind: PixelKind
  private let frames: Frames<Data>, still: Bool, size: (Int, Int)
  private var last: Data?
  init(_ view: Film.View, _ kind: PixelKind, at t: Double) {
    let film = Film.shared!, bytes = kind.bytes(view.size.0, view.size.1)
    self.view = view; self.kind = kind; still = film.isStill; size = view.size
    // `scale` alone would lose the range of the colors.
    let a = film.arguments(view, at: t)
    let last = a.last! + ",scale=out_range=" + (kind.full ? "full" : "limited") + VideoColors.hd.scale()
    frames = Frames(Array(a[..<(a.count - 1)]) + [last, "-pix_fmt", kind.name] + (film.isStill ? ["-frames:v", "1"] : []) + ["-f", "rawvideo", "pipe:1"], bytes: bytes, from: t, rate: 30) { data, _ in data }
  }
  /// The bytes for now, and whether they are others than the last ones
  func look(_ t: Double) -> (data: Data, isNew: Bool)? {
    let new = frames.take(t)
    if let new { last = new }
    return last.flatMap { new != nil || still ? ($0, new != nil) : nil }
  }
  func buffer(_ t: Double) -> CVPixelBuffer? { look(t).flatMap { kind.buffer($0.data, size.0, size.1, .hd) } }
  func stop() { frames.stop() }
}

/// Something that a running session feeds: called about 30 times a second, on the session's own queue
protocol CameraSink: AnyObject { func tick(_ t: Double, _ session: AVCaptureSession); func rest() }

/// Keeps the reel that fits what is asked for.
final class ReelHolder: @unchecked Sendable {
  private var reel: Reel?, wish: Film.View?
  fileprivate func at(_ t: Double, _ view: Film.View, _ kind: PixelKind) -> Reel {
    if let reel, reel.kind.type == kind.type, reel.view == view || wish != view {
      if reel.view != view { wish = view }  // a pinch changes the zoom all the time: wait until it holds still for a moment
      return reel
    }
    reel?.stop(); let new = Reel(view, kind, at: t); reel = new; wish = view
    return new
  }
  func buffer(_ t: Double, _ view: Film.View, _ type: OSType) -> CVPixelBuffer? { PixelKind.of(type).flatMap { at(t, view, $0).buffer(t) } }
  func data(_ t: Double, _ view: Film.View, _ type: OSType) -> (data: Data, isNew: Bool)? { PixelKind.of(type).flatMap { at(t, view, $0).look(t) } }
  func stop() { reel?.stop(); reel = nil }
}

final class CameraClock: @unchecked Sendable {
  private let queue = DispatchQueue(label: "simulator.camera"), timer: any DispatchSourceTimer
  private weak var session: AVCaptureSession?
  init(_ session: AVCaptureSession) {
    self.session = session
    timer = DispatchSource.makeTimerSource(queue: queue)
    timer.schedule(deadline: .now(), repeating: 1.0 / 30, leeway: .milliseconds(1))
    timer.setEventHandler { [weak self] in
      guard let session = self?.session else { return }
      let t = Film.seconds
      for sink in session.sinks { sink.tick(t, session) }
    }
    timer.resume()
  }
  func stop() { timer.cancel() }
  func rest(_ sinks: [any CameraSink]) { if !sinks.isEmpty { let all = _Sent(sinks); queue.async { all.value.forEach { $0.rest() } } } }
  deinit { timer.cancel() }
}

extension AVCaptureSession {
  /// The camera that this session looks through
  var camera: AVCaptureDevice? { inputs.lazy.compactMap { ($0 as? AVCaptureDeviceInput)?.device }.first { $0.hasMediaType(.video) } }
  var listens: Bool { inputs.contains { ($0 as? AVCaptureDeviceInput)?.device.hasMediaType(.audio) == true } }
  var sensor: (Int, Int) {
    switch sessionPreset {
    case .photo: (1920, 1440)
    case .hd1280x720: (1280, 720)
    case .vga640x480: (640, 480)
    case .medium: (480, 360)
    case .low: (192, 144)
    case .hd4K3840x2160: (3840, 2160)
    case .inputPriority: camera.map { let d = $0.activeFormat.formatDescription.dimensions; return (Int(d.width), Int(d.height)) } ?? (1920, 1080)
    default: (1920, 1080)
    }
  }
  func view(_ c: AVCaptureConnection, zoomed: Bool = true) -> Film.View {
    let (w, h) = sensor
    return Film.View(width: w, height: h, angle: c.angle, mirrored: c.isVideoMirrored, zoom: zoomed ? max(1, camera?.videoZoomFactor ?? 1) : 1, upright: Held.upright(camera))
  }
}

/// Hands things to an app one after the other, and says whether it keeps up.
final class Handing: @unchecked Sendable {
  private let lock = NSLock()
  private var open = 0
  func give(_ queue: DispatchQueue?, atMost: Int, _ body: @escaping () -> Void) -> Bool {
    guard lock.withLock({ if open >= atMost { return false }; open += 1; return true }) else { return false }
    let body = _Sent(body)
    (queue ?? .main).async { body.value(); self.lock.withLock { self.open -= 1 } }
    return true
  }
}

extension AVCaptureVideoDataOutput: CameraSink {
  func tick(_ t: Double, _ session: AVCaptureSession) {
    guard let c = made, c.isEnabled, sampleBufferDelegate != nil else { return reels.stop() }
    let type = number(videoSettings?[kCVPixelBufferPixelFormatTypeKey as String]).map { OSType($0) } ?? kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
    guard let buffer = reels.buffer(t, session.view(c), type), let format = try? CMFormatDescription(imageBuffer: buffer),
          let sample = try? CMSampleBuffer(imageBuffer: buffer, formatDescription: format, sampleTiming: CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 30), presentationTimeStamp: CMTime(seconds: t, preferredTimescale: 1_000_000_000), decodeTimeStamp: .invalid)) else { return }
    let sent = _Sent(sample)
    _ = handing.give(sampleBufferCallbackQueue, atMost: alwaysDiscardsLateVideoFrames ? 1 : 8) { [weak self] in
      guard let self else { return }
      sampleBufferDelegate?.captureOutput(self, didOutput: sent.value, from: c)
    }
  }
  func rest() { reels.stop() }
}

extension AVCaptureAudioDataOutput: CameraSink {
  func tick(_ t: Double, _ session: AVCaptureSession) {
    guard let c = made, c.isEnabled, sampleBufferDelegate != nil else { heard = nil; return }
    let rate = 44100.0
    if heard == nil { heard = (t, 0) }
    while let (start, frame) = heard, start + Double(frame + 1024) / rate <= t {
      heard = (start, frame + 1024)
      var samples = [Float](repeating: 0, count: 1024)
      simsound_microphone_read(&samples, 1024, Int64(frame), rate)
      let packed = samples.map { Int16(max(-1, min(1, $0)) * 32767) }, size = 2048
      let sound = AudioStreamBasicDescription(mSampleRate: rate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked, mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2, mChannelsPerFrame: 1, mBitsPerChannel: 16, mReserved: 0)
      var block: CMBlockBuffer?
      guard let format = try? CMFormatDescription(audioStreamBasicDescription: sound),
            CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: size, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: size, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block) == noErr, let block else { return }
      packed.withUnsafeBytes { _ = CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block, offsetIntoDestination: 0, dataLength: size) }
      let at = CMTime(seconds: start + Double(frame) / rate, preferredTimescale: 1_000_000_000)
      guard let sample = try? CMSampleBuffer(dataBuffer: block, formatDescription: format, numSamples: 1024, sampleTimings: [CMSampleTimingInfo(duration: CMTime(value: 1, timescale: Int32(rate)), presentationTimeStamp: at, decodeTimeStamp: .invalid)], sampleSizes: [2]) else { return }
      let sent = _Sent(sample)
      _ = handing.give(sampleBufferCallbackQueue, atMost: 200) { [weak self] in
        guard let self else { return }
        sampleBufferDelegate?.captureOutput(self, didOutput: sent.value, from: c)
      }
    }
  }
  func rest() { heard = nil }
}

extension AVCaptureMetadataOutput: CameraSink {
  /// Looks for codes up to eight times a second, beside the session's own queue, so that the preview stays smooth. A still picture needs only one look.
  func tick(_ t: Double, _ session: AVCaptureSession) {
    count += 1
    guard count % 4 == 1, let c = made, c.isEnabled, metadataObjectsDelegate != nil else { return }
    let kinds = Set((metadataObjectTypes ?? []).compactMap { Self.kinds[$0] })
    guard !kinds.isEmpty, !looks.withLock({ isLooking }) else { return }
    var view = session.view(c); view.angle = 90; view.mirrored = false
    let k = 960 / Double(max(view.width, 1)); view.width = 960; view.height = Int(Double(view.height) * k / 2) * 2
    let (w, h) = view.size
    guard let (data, isNew) = reels.data(t, view, kCVPixelFormatType_32BGRA) else { return }
    if isNew || kinds != asked {
      looks.withLock { asked = kinds }
      guard let kind = PixelKind.of(kCVPixelFormatType_32BGRA), let buffer = kind.buffer(data, w, h, .hd) else { return }
      let sent = _Sent(buffer)
      looks.withLock { isLooking = true }
      DispatchQueue.global(qos: .userInitiated).async { [weak self] in
        let new = _barcodes(in: CIImage(cvPixelBuffer: sent.value), kinds).map { code in
          // From an upright picture, y growing upwards, to the sensor that lies on its side
          func place(_ p: CGPoint) -> CGPoint { CGPoint(x: 1 - p.y / CGFloat(h), y: 1 - p.x / CGFloat(w)) }
          return AVMetadataMachineReadableCodeObject(Self.kinds.first { $0.value == code.kind }?.key ?? .qr, code.text, [code.topLeft, code.bottomLeft, code.bottomRight, code.topRight].map(place))
        }
        guard let self else { return }
        looks.withLock { if !self.asked.isEmpty { self.seen = new }; self.isLooking = false }
      }
    }
    let area = rectOfInterest, found = looks.withLock({ seen }).filter { $0.bounds.intersects(area) }
    guard !found.isEmpty || told else { return }  // once more when the last one is gone
    told = !found.isEmpty
    for o in found { o.at = CMTime(seconds: t, preferredTimescale: 1_000_000_000) }
    let objects = _Sent(found)
    _ = handing.give(metadataObjectsCallbackQueue, atMost: 1) { [weak self] in
      guard let self else { return }
      metadataObjectsDelegate?.metadataOutput(self, didOutput: objects.value, from: c)
    }
  }
  func rest() { reels.stop(); looks.withLock { seen = []; asked = [] }; told = false }
}

/// What a preview layer shows. The zoom is a part of the picture, so that a pinch is smooth.
final class CameraPreview: CameraSink, @unchecked Sendable {
  weak var layer: AVCaptureVideoPreviewLayer?
  let connection: AVCaptureConnection
  private let reels = ReelHolder(), handing = Handing()
  init(_ layer: AVCaptureVideoPreviewLayer) { self.layer = layer; connection = AVCaptureConnection(nil, layer, 90) }
  func tick(_ t: Double, _ session: AVCaptureSession) {
    guard layer != nil, connection.isEnabled else { return reels.stop() }
    var view = session.view(connection, zoomed: false)
    if connection.automaticallyAdjustsVideoMirroring { view.mirrored = session.camera?.position == .front }
    if view.width > 1920 { view.height = view.height * 1920 / view.width / 2 * 2; view.width = 1920 }
    let (w, h) = view.size, zoom = max(1, session.camera?.videoZoomFactor ?? 1)
    guard let (data, isNew) = reels.data(t, view, kCVPixelFormatType_32RGBA) else { return }
    let image = isNew ? Media.image(data, w, h) : nil
    let given = handing.give(.main, atMost: image == nil ? 1 : 2) { [weak self] in
      guard let layer = self?.layer else { return }
      layer.see(image, CGRect(x: 0.5 - 0.5 / zoom, y: 0.5 - 0.5 / zoom, width: 1 / zoom, height: 1 / zoom))
    }
    if !given, isNew { missed = image } else if isNew { missed = nil } else if let late = missed { missed = nil; _ = handing.give(.main, atMost: 3) { [weak self] in self?.layer?.see(late, nil) } }
  }
  /// A picture that the main thread had no time for: a still one must not get lost.
  private var missed: CGImage?
  func rest() { reels.stop() }
}

extension AVCapturePhoto {
  /// Takes a picture as the sensor sees it: it lies on its side, and the orientation says so.
  static func take(_ session: AVCaptureSession, _ c: AVCaptureConnection, _ settings: AVCaptureResolvedPhotoSettings, _ type: OSType?, at t: Double) -> AVCapturePhoto? {
    var view = session.view(c); view.angle = 0; view.mirrored = false
    let d = settings.photoDimensions; view.width = Int(d.width); view.height = Int(d.height)
    guard let image = Film.shared?.picture(view, at: t) else { return nil }
    let turned: UInt32 = switch (c.angle, c.isVideoMirrored) {
      case (0, false): 1; case (0, true): 2; case (180, false): 3; case (180, true): 4; case (90, true): 5; case (90, false): 6; case (270, true): 7; default: 8 }
    let photo = AVCapturePhoto(image, turned, settings, CMTime(seconds: t, preferredTimescale: 1_000_000_000))
    if let type { photo.pixelBuffer = photo.pixels(type) }
    return photo
  }
  private func pixels(_ type: OSType) -> CVPixelBuffer? {
    var made: CVPixelBuffer?
    let more = [kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](), kCVPixelBufferMetalCompatibilityKey as String: true] as [String: Any]
    guard let image = cgImageRepresentation(), CVPixelBufferCreate(nil, image.width, image.height, type, more as CFDictionary, &made) == kCVReturnSuccess, let made else { return nil }
    CIContext().render(CIImage(cgImage: image), to: made)
    return made
  }
  /// The file for a photo that came through the older delegate method
  static func file(of sample: CMSampleBuffer) -> Data? {
    guard let buffer = CMSampleBufferGetImageBuffer(sample) else { return nil }
    let picture = CIImage(cvPixelBuffer: buffer)
    guard let image = CIContext().createCGImage(picture, from: picture.extent) else { return nil }
    let turned = (CMGetAttachment(sample, key: "Orientation" as CFString, attachmentModeOut: nil) as? NSNumber)?.uint32Value ?? 1
    return AVCapturePhoto(image, turned, AVCaptureResolvedPhotoSettings(uniqueID: 0), .invalid).fileDataRepresentation()
  }
  /// For the older delegate method
  var sample: CMSampleBuffer? {
    guard let buffer = pixelBuffer ?? pixels(kCVPixelFormatType_32BGRA), let format = try? CMFormatDescription(imageBuffer: buffer) else { return nil }
    let sample = try? CMSampleBuffer(imageBuffer: buffer, formatDescription: format, sampleTiming: CMSampleTimingInfo(duration: .invalid, presentationTimeStamp: timestamp, decodeTimeStamp: .invalid))
    if let sample, let turned = metadata["Orientation"] as? Int { CMSetAttachment(sample, key: "Orientation" as CFString, value: NSNumber(value: turned), attachmentMode: 1) }
    return sample
  }
}
