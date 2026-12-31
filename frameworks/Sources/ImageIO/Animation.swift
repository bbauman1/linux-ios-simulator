import CoreFoundation
import Foundation

/// Gets each picture of an animated image in turn. Setting the last argument to true ends the animation.
public typealias CGImageSourceAnimationBlock = (_ index: Int, _ image: CGImage, _ stop: UnsafeMutablePointer<Bool>) -> Void

@discardableResult public func CGAnimateImageDataWithBlock(_ data: CFData, _ options: CFDictionary?, _ block: @escaping CGImageSourceAnimationBlock) -> OSStatus {
  animate(CGImageSourceCreateWithData(data, nil), options, block)
}
@discardableResult public func CGAnimateImageAtURLWithBlock(_ url: CFURL, _ options: CFDictionary?, _ block: @escaping CGImageSourceAnimationBlock) -> OSStatus {
  animate(CGImageSourceCreateWithURL(url, nil), options, block)
}

private func animate(_ source: CGImageSource?, _ options: CFDictionary?, _ block: @escaping CGImageSourceAnimationBlock) -> OSStatus {
  guard let source, CGImageSourceGetCount(source) > 0 else { return CGImageAnimationStatus.corruptInputImage.rawValue }
  let options = options.map { $0 as NSDictionary }
  func number(_ name: CFString) -> Double? { let key = name as String; return (options?[key] as? NSNumber)?.doubleValue ?? options?[key] as? Double }
  let count = CGImageSourceGetCount(source), wait = number(kCGImageAnimationDelayTime)
  // The dictionary of the format, such as {GIF}, holds both numbers.
  @Sendable func ofFormat(_ properties: CFDictionary?, _ key: String) -> Double? {
    for case let format as NSDictionary in (properties.map { $0 as NSDictionary })?.allValues ?? [] {
      if let found = (format[key] as? NSNumber)?.doubleValue ?? format[key] as? Double { return found }
    }
    return nil
  }
  let loops = Int(number(kCGImageAnimationLoopCount) ?? ofFormat(CGImageSourceCopyProperties(source, nil), "LoopCount") ?? 1)  // 0 is for ever
  let start = Int(number(kCGImageAnimationStartIndex) ?? 0)
  guard (0..<count).contains(start) else { return CGImageAnimationStatus.parameterError.rawValue }
  nonisolated(unsafe) let show = block, pictures = source
  @Sendable func next(_ index: Int, _ round: Int) {
    var stop = false
    if let image = CGImageSourceCreateImageAtIndex(pictures, index, nil) { show(index, image, &stop) }
    let last = index + 1 == count
    guard !stop, count > 1, !last || loops == 0 || round + 1 < loops else { return }
    let delay = wait ?? ofFormat(CGImageSourceCopyPropertiesAtIndex(pictures, index, nil), "DelayTime") ?? 0.1
    DispatchQueue.main.asyncAfter(deadline: .now() + max(delay, 0.01)) { next(last ? 0 : index + 1, last ? round + 1 : round) }
  }
  DispatchQueue.main.async { next(start, 0) }
  return 0
}
