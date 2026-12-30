// The C names of ImageIO's functions. Objective-C code owns what a function with Create or Copy in its name returns.
private func out(_ object: AnyObject?) -> UnsafeMutableRawPointer? { object.map { Unmanaged.passRetained($0).toOpaque() } }
private func from<T: AnyObject>(_ p: UnsafeRawPointer, _ type: T.Type = T.self) -> T { Unmanaged<T>.fromOpaque(p).takeUnretainedValue() }
private func options(_ p: UnsafeRawPointer?) -> CFDictionary? { p.map { from($0, NSDictionary.self) as CFDictionary } }

@_cdecl("CGImageSourceCreateWithData") public func _sourceData(_ d: UnsafeRawPointer, _ o: UnsafeRawPointer?) -> UnsafeMutableRawPointer? { out(CGImageSourceCreateWithData(from(d, NSData.self) as CFData, options(o))) }
@_cdecl("CGImageSourceCreateWithURL") public func _sourceURL(_ u: UnsafeRawPointer, _ o: UnsafeRawPointer?) -> UnsafeMutableRawPointer? { out(CGImageSourceCreateWithURL(from(u, NSURL.self) as CFURL, options(o))) }
@_cdecl("CGImageSourceCreateIncremental") public func _sourceIncremental(_ o: UnsafeRawPointer?) -> UnsafeMutableRawPointer? { out(CGImageSourceCreateIncremental(options(o))) }
@_cdecl("CGImageSourceUpdateData") public func _sourceUpdate(_ s: UnsafeRawPointer, _ d: UnsafeRawPointer, _ final: Bool) { CGImageSourceUpdateData(from(s), from(d, NSData.self) as CFData, final) }
@_cdecl("CGImageSourceGetType") public func _sourceType(_ s: UnsafeRawPointer) -> UnsafeMutableRawPointer? {
  (CGImageSourceGetType(from(s)) as NSString?).map { Unmanaged.passRetained($0).autorelease().toOpaque() }
}
@_cdecl("CGImageSourceGetCount") public func _sourceCount(_ s: UnsafeRawPointer) -> Int { CGImageSourceGetCount(from(s)) }
@_cdecl("CGImageSourceGetStatus") public func _sourceStatus(_ s: UnsafeRawPointer) -> Int32 { CGImageSourceGetStatus(from(s)).rawValue }
@_cdecl("CGImageSourceGetStatusAtIndex") public func _sourceStatusAt(_ s: UnsafeRawPointer, _ i: Int) -> Int32 { CGImageSourceGetStatusAtIndex(from(s), i).rawValue }
@_cdecl("CGImageSourceCopyProperties") public func _sourceProperties(_ s: UnsafeRawPointer, _ o: UnsafeRawPointer?) -> UnsafeMutableRawPointer? { out(CGImageSourceCopyProperties(from(s), options(o)) as NSDictionary?) }
@_cdecl("CGImageSourceCopyPropertiesAtIndex") public func _sourcePropertiesAt(_ s: UnsafeRawPointer, _ i: Int, _ o: UnsafeRawPointer?) -> UnsafeMutableRawPointer? { out(CGImageSourceCopyPropertiesAtIndex(from(s), i, options(o)) as NSDictionary?) }
@_cdecl("CGImageSourceCreateImageAtIndex") public func _sourceImage(_ s: UnsafeRawPointer, _ i: Int, _ o: UnsafeRawPointer?) -> UnsafeMutableRawPointer? { out(CGImageSourceCreateImageAtIndex(from(s), i, options(o))) }
@_cdecl("CGImageSourceCreateThumbnailAtIndex") public func _sourceThumbnail(_ s: UnsafeRawPointer, _ i: Int, _ o: UnsafeRawPointer?) -> UnsafeMutableRawPointer? { out(CGImageSourceCreateThumbnailAtIndex(from(s), i, options(o))) }
@_cdecl("CGImageSourceRemoveCacheAtIndex") public func _sourceForget(_ s: UnsafeRawPointer, _ i: Int) {}
@_cdecl("CGImageDestinationCreateWithData") public func _destinationData(_ d: UnsafeRawPointer, _ t: UnsafeRawPointer, _ n: Int, _ o: UnsafeRawPointer?) -> UnsafeMutableRawPointer? { out(CGImageDestinationCreateWithData(from(d, NSMutableData.self) as CFMutableData, from(t, NSString.self) as CFString, n, options(o))) }
@_cdecl("CGImageDestinationCreateWithURL") public func _destinationURL(_ u: UnsafeRawPointer, _ t: UnsafeRawPointer, _ n: Int, _ o: UnsafeRawPointer?) -> UnsafeMutableRawPointer? { out(CGImageDestinationCreateWithURL(from(u, NSURL.self) as CFURL, from(t, NSString.self) as CFString, n, options(o))) }
@_cdecl("CGImageDestinationSetProperties") public func _destinationSet(_ d: UnsafeRawPointer, _ p: UnsafeRawPointer?) { CGImageDestinationSetProperties(from(d), options(p)) }
@_cdecl("CGImageDestinationAddImage") public func _destinationAdd(_ d: UnsafeRawPointer, _ i: UnsafeRawPointer, _ p: UnsafeRawPointer?) { CGImageDestinationAddImage(from(d), from(i, CGImage.self), options(p)) }
@_cdecl("CGImageDestinationFinalize") public func _destinationFinish(_ d: UnsafeRawPointer) -> Bool { CGImageDestinationFinalize(from(d)) }
