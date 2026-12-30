import Foundation

public struct CGDataConsumerCallbacks: @unchecked Sendable {
    public var putBytes: (@convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer, Int) -> Int)?
    public var releaseConsumer: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?
    public init() {}
    public init(putBytes: (@convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer, Int) -> Int)?, releaseConsumer: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?) { self.putBytes = putBytes; self.releaseConsumer = releaseConsumer }
}
/// Where a PDF or a picture is written to.
public final class CGDataConsumer {
    private let put: (Data) -> Bool, done: () -> Void
    public init?(data: CFMutableData) { put = { data.append($0); return true }; done = {} }
    public init?(url: CFURL) {
        let url = url as URL
        guard url.isFileURL, FileManager.default.createFile(atPath: url.path, contents: nil), let file = try? FileHandle(forWritingTo: url) else { return nil }
        put = { (try? file.write(contentsOf: $0)) != nil }; done = { try? file.close() }
    }
    public init?(info: UnsafeMutableRawPointer?, cbks: UnsafePointer<CGDataConsumerCallbacks>) {
        let calls = cbks.pointee
        guard let write = calls.putBytes else { return nil }
        put = { data in data.isEmpty || data.withUnsafeBytes { write(info, $0.baseAddress!, $0.count) == $0.count } }; done = { calls.releaseConsumer?(info) }
    }
    deinit { done() }
    /// For ImageIO
    public func _put(_ data: Data) -> Bool { put(data) }
}
