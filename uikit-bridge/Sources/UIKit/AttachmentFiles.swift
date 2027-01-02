import Foundation
import FoundationAdditions

private nonisolated(unsafe) var wrapperKey: UInt8 = 0
extension NSTextAttachment {
    /// The attached file with its name. One is made from `contents` if the app set only those.
    public var fileWrapper: FileWrapper? {
        get { (objc_getAssociatedObject(self, &wrapperKey) as? FileWrapper) ?? contents.map { FileWrapper(regularFileWithContents: $0) } }
        set {
            objc_setAssociatedObject(self, &wrapperKey, newValue, .OBJC_ASSOCIATION_RETAIN)
            contents = newValue.flatMap { $0.isRegularFile ? $0.regularFileContents : nil }
        }
    }
    public convenience init(fileWrapper: FileWrapper?) { self.init(data: nil, ofType: nil); self.fileWrapper = fileWrapper }
}
