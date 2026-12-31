import Foundation
import UIKit

/// What apps watch with observe(_:) or publisher(for:).
open class _AVObject: NSObject, _SIMWatched, @unchecked Sendable {
  public let _watchers = _SIMWatchers()
  /// The object whose watchers may reach into this one, as with \.currentItem?.status
  weak var owner: _AVObject?
  #if SIM_OBJC_RUNTIME
  override open func addObserver(_ observer: NSObject, forKeyPath keyPath: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) { _addWatcher(observer, keyPath, options, context) }
  override open func removeObserver(_ observer: NSObject, forKeyPath keyPath: String, context: UnsafeMutableRawPointer?) { _removeWatcher(observer, keyPath) }
  override open func removeObserver(_ observer: NSObject, forKeyPath keyPath: String) { _removeWatcher(observer, keyPath) }
  #endif
  /// For addObserver(_:forKeyPath:), with a property's name in Swift (`isPlaybackBufferEmpty`) or in Objective-C (`playbackBufferEmpty`).
  open func _watchedValue(_ path: String) -> Any? {
    let (name, rest) = path.firstIndex(of: ".").map { (String(path[..<$0]), String(path[path.index(after: $0)...])) } ?? (path, nil)
    guard let value = named(name, self) ?? named("is" + name.prefix(1).uppercased() + name.dropFirst(), self) else { return nil }
    guard let rest else { return value }
    return (value as? _AVObject)?._watchedValue(rest)
  }
  func changed() { _watchers.tell(); owner?.changed() }
}

/// A property's value as key-value observing gives it: numbers for enums, NSValue for times and sizes.
private func named(_ name: String, _ object: _AVObject) -> Any? {
  let value: Any? = switch object {
  case let o as AVPlayerItem:
    switch name {
    case "status": o.status
    case "error": o.error
    case "duration": o.duration
    case "tracks": o.tracks
    case "isPlaybackLikelyToKeepUp": o.isPlaybackLikelyToKeepUp
    case "isPlaybackBufferEmpty": o.isPlaybackBufferEmpty
    case "isPlaybackBufferFull": o.isPlaybackBufferFull
    case "loadedTimeRanges": o.loadedTimeRanges
    case "seekableTimeRanges": o.seekableTimeRanges
    case "presentationSize": o.presentationSize
    case "timedMetadata": o.timedMetadata
    default: stored(name, o)
    }
  case let o as AVPlayer:
    switch name {
    case "status": o.status
    case "error": o.error
    case "rate": o.rate
    case "timeControlStatus": o.timeControlStatus
    case "reasonForWaitingToPlay": o.reasonForWaitingToPlay
    case "currentItem": o.currentItem
    case "isExternalPlaybackActive": o.isExternalPlaybackActive
    default: stored(name, o)
    }
  case let o as AVAssetReader: name == "status" ? o.status : name == "error" ? o.error : stored(name, o)
  case let o as AVAssetWriter: name == "status" ? o.status : name == "error" ? o.error : stored(name, o)
  case let o as AVAssetWriterInput: name == "isReadyForMoreMediaData" ? o.isReadyForMoreMediaData : stored(name, o)
  default: stored(name, object)
  }
  return switch value {
  case let v as CMTime: NSValue(time: v)
  case let v as CGSize: NSValue(cgSize: v)
  case let v as any RawRepresentable: v.rawValue
  default: value
  }
}
private func stored(_ name: String, _ object: _AVObject) -> Any? {
  var mirror: Mirror? = Mirror(reflecting: object)
  while let m = mirror {
    if let value = m.children.first(where: { $0.label == name })?.value {
      let shown = Mirror(reflecting: value)
      return shown.displayStyle == .optional ? shown.children.first?.value : value
    }
    mirror = m.superclassMirror
  }
  return nil
}
