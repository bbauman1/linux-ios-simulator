import AVFoundation
import CoreGraphics
import CoreVideo
import QuartzCore
import UIKit

/// A video among the nodes of a scene
@preconcurrency @MainActor open class SKVideoNode: SKSimPictureNode {
  private let player: AVPlayer, output = AVPlayerItemVideoOutput(pixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: NSNumber(value: kCVPixelFormatType_32BGRA)])
  private weak var watched: AVPlayerItem?
  private var image: CGImage?
  /// Nil until the app sets one: then it's the video's own.
  private var own: CGSize?
  open var size: CGSize {
    get { own ?? watchedSize }
    set { own = newValue }
  }
  open var anchorPoint = CGPoint(x: 0.5, y: 0.5)

  public init(avPlayer player: AVPlayer) { self.player = player; super.init() }
  public convenience init(url: URL) { self.init(avPlayer: AVPlayer(url: url)) }
  public convenience init(videoURL url: URL) { self.init(url: url) }
  public convenience init(fileNamed videoFile: String) {
    let parts = videoFile as NSString, file = Bundle.main.url(forResource: parts.deletingPathExtension, withExtension: parts.pathExtension.isEmpty ? "mov" : parts.pathExtension)
    if file == nil { NSLog("%@", "tapsim: SpriteKit: there is no video \(videoFile) in the app.") }
    self.init(avPlayer: file.map { AVPlayer(url: $0) } ?? AVPlayer())
  }
  public convenience init(videoFileNamed videoFile: String) { self.init(fileNamed: videoFile) }
  public required init?(coder: NSCoder) { player = AVPlayer(); super.init(coder: coder) }
  open override func _simBlank() -> SKNode { SKVideoNode(avPlayer: player) }
  open override func copy(with zone: NSZone? = nil) -> Any {
    let copy = super.copy(with: zone); if let copy = copy as? SKVideoNode { (copy.own, copy.anchorPoint) = (own, anchorPoint) }; return copy
  }

  open func play() { player.play() }
  open func pause() { player.pause() }

  private var natural: CGSize?
  private var watchedSize: CGSize {
    if let natural { return natural }
    guard let track = player.currentItem?.asset.tracks(withMediaType: .video).first else { return .zero }
    let box = CGRect(origin: .zero, size: track.naturalSize).applying(track.preferredTransform), size = CGSize(width: abs(box.width), height: abs(box.height))
    if size.width > 0 { natural = size }
    return size
  }
  open override var _area: CGSize { size }
  open override var _anchor: CGPoint { anchorPoint }
  open override func _picture(_ sharpness: CGFloat) -> CGImage? {
    guard let item = player.currentItem else { return image }
    if watched !== item { watched?.remove(output); item.add(output); watched = item; natural = nil }
    let time = item.currentTime()
    guard image == nil || output.hasNewPixelBuffer(forItemTime: time), let buffer = output.copyPixelBuffer(forItemTime: time, itemTimeForDisplay: nil) else { return image }
    CVPixelBufferLockBaseAddress(buffer, .readOnly); defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
    let w = CVPixelBufferGetWidth(buffer), h = CVPixelBufferGetHeight(buffer), row = CVPixelBufferGetBytesPerRow(buffer)
    guard let start = CVPixelBufferGetBaseAddress(buffer), let provider = CGDataProvider(data: Data(bytes: start, count: row * h) as CFData) else { return image }
    image = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: row, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue), provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) ?? image
    return image
  }
}
