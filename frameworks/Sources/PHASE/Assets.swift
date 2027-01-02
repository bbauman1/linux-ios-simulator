import AVFoundation
import Foundation

// Sounds and trees of nodes that an app registers by name.

open class PHASEAsset: NSObject, @unchecked Sendable {
  public let identifier: String
  fileprivate init(_ identifier: String?) { self.identifier = identifier ?? UUID().uuidString }
}
open class PHASEGlobalMetaParameterAsset: PHASEAsset, @unchecked Sendable {}
open class PHASESoundEventNodeAsset: PHASEAsset, @unchecked Sendable {
  let root: PHASESoundEventNodeDefinition
  fileprivate init(_ root: PHASESoundEventNodeDefinition, _ identifier: String?) { self.root = root; super.init(identifier) }
}
open class PHASESoundAsset: PHASEAsset, @unchecked Sendable {
  public let url: URL?, data: Data?, type: PHASEAsset.AssetType
  let layout: AVAudioChannelLayout?, rate: Double, channels: Int, frames: Int
  private(set) var gain: Float = 1
  /// The samples of a sound that is kept in memory
  private var kept: AVAudioPCMBuffer?

  fileprivate init(_ url: URL, _ identifier: String?, _ type: PHASEAsset.AssetType, _ layout: AVAudioChannelLayout?, _ normalizes: Bool) throws {
    guard let file = try? AVAudioFile(forReading: url), file.length > 0 else { throw PHASEAssetError(.failedToLoad, userInfo: [NSLocalizedDescriptionKey: "The sound \(url.lastPathComponent) can't be read"]) }
    let format = file.processingFormat; self.url = url; data = nil; self.type = type
    guard layout == nil || layout!.channelCount == format.channelCount else { throw PHASEAssetError(.badParameters, userInfo: [NSLocalizedDescriptionKey: "The channel layout has \(layout!.channelCount) channels, and the sound \(url.lastPathComponent) has \(format.channelCount)"]) }
    self.layout = layout ?? format.channelLayout; rate = format.sampleRate; channels = Int(format.channelCount); frames = Int(file.length); super.init(identifier)
    if type == .resident {
      guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: UInt32(frames)) else { throw PHASEAssetError(.memoryAllocation) }
      do { try file.read(into: buffer) } catch { throw PHASEAssetError(.failedToLoad) }; kept = buffer
    }
    if normalizes { measure() }
  }
  /// Uncompressed samples. Channels are one after the other if they aren't interleaved.
  fileprivate init(_ data: Data, _ identifier: String?, _ format: AVAudioFormat, _ normalizes: Bool) throws {
    let many = Int(format.channelCount), bytes = switch format.commonFormat { case .pcmFormatFloat32, .pcmFormatInt32: 4; case .pcmFormatInt16: 2; case .pcmFormatFloat64: 8; default: 0 }
    guard bytes > 0, many > 0, data.count >= bytes * many, !format.isInterleaved || many == 1, format.commonFormat != .pcmFormatFloat64 else {
      throw PHASEAssetError(.badParameters, userInfo: [NSLocalizedDescriptionKey: "Sound in memory has to be uncompressed, with one channel after the other"])
    }
    url = nil; self.data = data; type = .resident; layout = format.channelLayout; rate = format.sampleRate; channels = many; frames = data.count / (bytes * many); super.init(identifier)
    let plain = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: rate, channels: UInt32(many), interleaved: false) ?? format
    guard let buffer = AVAudioPCMBuffer(pcmFormat: plain, frameCapacity: UInt32(frames)), let to = buffer.floatChannelData else { throw PHASEAssetError(.memoryAllocation) }
    buffer.frameLength = UInt32(frames); kept = buffer
    data.withUnsafeBytes { from in
      for c in 0..<many { for i in 0..<frames {
        let at = (c * frames + i) * bytes
        to[c][i] = switch format.commonFormat {
        case .pcmFormatInt16: Float(from.loadUnaligned(fromByteOffset: at, as: Int16.self)) / 32768
        case .pcmFormatInt32: Float(Double(from.loadUnaligned(fromByteOffset: at, as: Int32.self)) / 2_147_483_648)
        default: from.loadUnaligned(fromByteOffset: at, as: Float.self)
        }
      } }
    }
    if normalizes { measure() }
  }
  /// Makes every sound about as loud: -20 dB on average where it isn't silent, as far as its loudest sample allows.
  private func measure() {
    let window = Window(self), step = max(1, Int(rate * 0.4)); var parts: [Double] = [], peak: Float = 0, at = 0
    while at < frames {
      let end = min(frames, at + step); var sum = 0.0
      for c in 0..<channels { for i in at..<end { let v = window.sample(c, i); peak = max(peak, abs(v)); sum += Double(v * v) } }
      parts.append(sum / Double((end - at) * channels)); at = end
    }
    let heard = parts.filter { $0 > 1e-7 }; guard !heard.isEmpty, peak > 0 else { return }
    let usual = heard.reduce(0, +) / Double(heard.count), loud = heard.filter { $0 > usual / 10 }, power = loud.reduce(0, +) / Double(loud.count)
    gain = min(Float(0.1 / power.squareRoot()), 1 / peak)
  }

  /// Reads a sound from any place on. One that isn't in memory comes from its file in pieces.
  final class Window {
    private let asset: PHASESoundAsset, file: AVAudioFile?
    private var buffer: AVAudioPCMBuffer?, first = 0, count = 0
    init(_ asset: PHASESoundAsset) {
      self.asset = asset; file = asset.kept == nil ? asset.url.flatMap { try? AVAudioFile(forReading: $0) } : nil
      if let kept = asset.kept { buffer = kept; count = asset.frames } else if let file { buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 16384) }
    }
    @inline(__always) func sample(_ channel: Int, _ frame: Int) -> Float {
      if frame < first || frame >= first + count { guard load(frame) else { return 0 } }
      return buffer!.floatChannelData![channel][frame - first]
    }
    private func load(_ frame: Int) -> Bool {
      guard let file, let buffer, frame >= 0, frame < asset.frames else { return false }
      first = max(0, frame - 8); file.framePosition = Int64(first); count = 0
      guard (try? file.read(into: buffer)) != nil else { return false }; count = Int(buffer.frameLength); return frame < first + count
    }
  }
}

open class PHASEAssetRegistry: NSObject, @unchecked Sendable {
  private weak var engine: PHASEEngine?
  private var assets: [String: PHASEAsset] = [:], parameters: [String: PHASEMetaParameter] = [:]
  init(_ engine: PHASEEngine) { self.engine = engine }
  open var globalMetaParameters: [String: PHASEMetaParameter] { guarded.withLock { parameters } }
  private func add<T: PHASEAsset>(_ asset: T) throws -> T {
    try guarded.withLock { if assets[asset.identifier] != nil { throw taken(asset.identifier) }; assets[asset.identifier] = asset; return asset }
  }
  private func taken(_ name: String) -> PHASEAssetError { PHASEAssetError(.alreadyExists, userInfo: [NSLocalizedDescriptionKey: "There is already an asset with the identifier \(name)"]) }
  private func check(_ identifier: String?) throws { if let identifier, asset(forIdentifier: identifier) != nil { throw taken(identifier) } }
  @discardableResult open func registerSoundAsset(url: URL, identifier: String?, assetType: PHASEAsset.AssetType, channelLayout: AVAudioChannelLayout?, normalizationMode: PHASENormalizationMode) throws -> PHASESoundAsset {
    try check(identifier); return try add(PHASESoundAsset(url, identifier, assetType, channelLayout, normalizationMode == .dynamic))
  }
  @discardableResult open func registerSoundAsset(data: Data, identifier: String?, format: AVAudioFormat, normalizationMode: PHASENormalizationMode) throws -> PHASESoundAsset {
    try check(identifier); return try add(PHASESoundAsset(data, identifier, format, normalizationMode == .dynamic))
  }
  @discardableResult open func registerSoundEventAsset(rootNode: PHASESoundEventNodeDefinition, identifier: String?) throws -> PHASESoundEventNodeAsset {
    try check(identifier)
    func look(_ node: PHASESoundEventNodeDefinition) throws {
      if let sampler = node as? PHASESamplerNodeDefinition, !(asset(forIdentifier: sampler.assetIdentifier) is PHASESoundAsset) { throw PHASEAssetError(.badParameters, userInfo: [NSLocalizedDescriptionKey: "There is no sound asset with the identifier \(sampler.assetIdentifier)"]) }
      try node.children.forEach(look)
    }
    try look(rootNode); return try add(PHASESoundEventNodeAsset(rootNode, identifier))
  }
  @discardableResult open func registerGlobalMetaParameter(metaParameterDefinition: PHASEMetaParameterDefinition) throws -> PHASEGlobalMetaParameterAsset {
    let asset = try add(PHASEGlobalMetaParameterAsset(metaParameterDefinition.identifier))
    guarded.withLock { _ = parameter(metaParameterDefinition, keep: true) { _ in nil } }; return asset
  }
  /// The parameter of a definition: the one for everything, if the app registered it, or else one that `own` keeps.
  func parameter(_ definition: PHASEMetaParameterDefinition, keep: Bool = false, _ own: (String) -> PHASEMetaParameter?) -> PHASEMetaParameter {
    if let known = parameters[definition.identifier] ?? own(definition.identifier) { return known }
    let new: PHASEMetaParameter = if let mapped = definition as? PHASEMappedMetaParameterDefinition { PHASENumberMetaParameter(mapped, engine, parameter(mapped.inputMetaParameterDefinition, keep: keep, own) as? PHASENumberMetaParameter) }
    else if let number = definition as? PHASENumberMetaParameterDefinition { PHASENumberMetaParameter(number, engine) } else { PHASEStringMetaParameter(definition, engine) }
    if keep { parameters[definition.identifier] = new }; return new
  }
  open func asset(forIdentifier identifier: String) -> PHASEAsset? { guarded.withLock { assets[identifier] } }
  @preconcurrency open func unregisterAsset(identifier: String, completion handler: (@Sendable (Bool) -> Void)? = nil) {
    let gone = guarded.withLock { () -> Bool in parameters[identifier] = nil; return assets.removeValue(forKey: identifier) != nil }
    if let handler { if let engine { engine.tell { handler(gone) } } else { handler(gone) } }
  }
  @discardableResult open func unregisterAsset(identifier: String) async -> Bool { await withCheckedContinuation { done in unregisterAsset(identifier: identifier) { done.resume(returning: $0) } } }
}
