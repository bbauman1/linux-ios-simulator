import AVFoundation
import SwiftUI

// Videos that Metal draws or changes. The app makes its own video first, so it needs no file.
// Launch with -page waves or -page window. With -still YES the video rests at one second, for pictures to compare.
@main struct MetalVideoApp: App {
  var body: some Scene { WindowGroup { Pages() } }
}

struct Pages: View {
  @State private var page = UserDefaults.standard.string(forKey: "page") ?? "waves"
  @State private var video: URL?
  var body: some View {
    VStack(spacing: 20) {
      Picker("Page", selection: $page) { Text("Waves").tag("waves"); Text("Window").tag("window") }.pickerStyle(.segmented)
      if let video { VideoPage(video: video, page: page).id(page) } else { ProgressView("Making a video").frame(maxHeight: .infinity) }
    }
    .padding()
    .task { video = try? await Film.make() }
  }
}

struct VideoPage: View {
  let page: String
  @State private var player: AVPlayer
  @State private var strength: Float = 0.03
  @State private var time = 0.0
  @State private var plays: Bool
  private let still = UserDefaults.standard.bool(forKey: "still")

  init(video: URL, page: String) {
    self.page = page
    let asset = AVURLAsset(url: video), item = AVPlayerItem(asset: asset)
    if page == "window" {
      let c = AVMutableVideoComposition(propertiesOf: asset)
      c.customVideoCompositorClass = RoundWindow.self
      item.videoComposition = c
    }
    _player = State(initialValue: AVPlayer(playerItem: item))
    _plays = State(initialValue: !UserDefaults.standard.bool(forKey: "still"))
  }
  var body: some View {
    VStack(spacing: 20) {
      Group { if page == "waves" { WavingVideo(player: player, strength: strength) } else { PlainVideo(player: player) } }
        .aspectRatio(4 / 3, contentMode: .fit).clipShape(.rect(cornerRadius: 24)).shadow(radius: 12)
      if page == "waves" { Slider(value: $strength, in: 0...0.08) { Text("Waves") } }
      Text(time, format: .number.precision(.fractionLength(1))).font(.title.monospacedDigit())
      Button(plays ? "Pause" : "Play") { plays.toggle(); plays ? player.play() : player.pause() }.buttonStyle(.borderedProminent)
      Spacer()
    }
    .task {
      _ = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 10), queue: .main) { t in time = t.seconds }
      _ = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: player.currentItem, queue: .main) { _ in player.seek(to: .zero); player.play() }
      if still { await player.seek(to: CMTime(value: 1, timescale: 1), toleranceBefore: .zero, toleranceAfter: .zero) } else { player.play() }
    }
    .onDisappear { player.pause() }
  }
}

/// Four seconds of colored bars with a ball that rolls from left to right and back
enum Film {
  static func make() async throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("film-\(UUID().uuidString).mov")
    let size = CGSize(width: 640, height: 480), writer = try AVAssetWriter(outputURL: url, fileType: .mov)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: size.width, AVVideoHeightKey: size.height])
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: size.width, kCVPixelBufferHeightKey as String: size.height
    ])
    writer.add(input); writer.startWriting(); writer.startSession(atSourceTime: .zero)
    let colors: [UIColor] = [.systemRed, .systemOrange, .systemYellow, .systemGreen, .systemTeal, .systemBlue, .systemPurple]
    for n in 0..<120 {
      while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(2)) }
      var made: CVPixelBuffer?
      CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &made)
      guard let b = made else { continue }
      CVPixelBufferLockBaseAddress(b, [])
      let c = CGContext(data: CVPixelBufferGetBaseAddress(b), width: 640, height: 480, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(b), space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
      for (i, color) in colors.enumerated() { c.setFillColor(color.cgColor); c.fill(CGRect(x: Double(i) * 640 / 7, y: 0, width: 640 / 7 + 1, height: 480)) }
      let x = 320 - 220 * cos(Double(n) / 60 * .pi)
      c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: x - 60, y: 180, width: 120, height: 120))
      CVPixelBufferUnlockBaseAddress(b, [])
      adaptor.append(b, withPresentationTime: CMTime(value: Int64(n), timescale: 30))
    }
    input.markAsFinished(); await writer.finishWriting()
    if let e = writer.error { throw e }
    return url
  }
}
