// Also part of the UIKit for our own compiler, see compiler/overlay/build-uikit.sh.
// What drag and drop says with NSItemProvider, which is a Swift class here, so the Objective-C side only carries it.
import Foundation
#if canImport(FoundationAdditions)
import FoundationAdditions
#endif

extension UIDragItem {
    public convenience init(itemProvider: NSItemProvider) {
        self.init(simProvider: itemProvider)
        // Text views, which are written in Objective-C, ask for the text only when it is dropped on them.
        guard itemProvider.canLoadObject(ofClass: String.self) else { return }
        simTextAsker = { item in
            nonisolated(unsafe) let item = item
            _ = itemProvider.loadObject(ofClass: String.self) { text, _ in DispatchQueue.main.async { item.simText = text; item.simTextArrived() } }
        }
    }
    /// Text that comes from a text view gets its provider here.
    public var itemProvider: NSItemProvider {
        if let known = simProvider as? NSItemProvider { return known }
        return simText.map { NSItemProvider(object: $0) } ?? NSItemProvider()
    }
}
extension UIDragDropSession {
    public func hasItemsConforming(toTypeIdentifiers types: [String]) -> Bool { items.contains { item in types.contains { item.itemProvider.hasItemConformingToTypeIdentifier($0) } } }
    public func canLoadObjects(ofClass type: any NSItemProviderReading.Type) -> Bool { items.contains { $0.itemProvider.canLoadObject(ofClass: type) } }
}
/// Gathers what the providers give, in the order of the items.
private final class Loaded<T>: @unchecked Sendable {
    private let lock = NSLock()
    private var found: [Int: T] = [:], left: Int
    init(_ count: Int) { left = count }
    /// True when it was the last one.
    func add(_ value: T?, at index: Int) -> Bool { lock.withLock { found[index] = value; left -= 1; return left == 0 } }
    var all: [T] { lock.withLock { found.sorted { $0.key < $1.key }.map(\.value) } }
}
extension UIDropSession {
    /// The completion runs on the main queue, with what could be loaded.
    @discardableResult public func loadObjects<T: NSItemProviderReading>(ofClass type: T.Type, completion: @escaping ([T]) -> Void) -> Progress {
        let providers = items.map(\.itemProvider).filter { $0.canLoadObject(ofClass: type) }, all = Loaded<T>(providers.count), progress = Progress(totalUnitCount: Int64(providers.count))
        nonisolated(unsafe) let completion = completion
        if providers.isEmpty { DispatchQueue.main.async { completion([]) } }
        for (index, provider) in providers.enumerated() {
            _ = provider.loadObject(ofClass: type) { value, _ in
                let last = all.add(value, at: index)
                progress.completedUnitCount += 1
                if last { DispatchQueue.main.async { completion(all.all) } }
            }
        }
        return progress
    }
    public var progress: Progress { Progress(totalUnitCount: 1) }
}
extension UIImage: NSItemProviderReading, NSItemProviderWriting {
    public static var readableTypeIdentifiersForItemProvider: [String] { ["public.png", "public.jpeg", "public.image"] }
    public static var writableTypeIdentifiersForItemProvider: [String] { ["public.png", "public.jpeg"] }
    public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> Self {
        guard let image = UIImage(data: data) as? Self else { throw NSError(domain: NSItemProvider.errorDomain, code: NSItemProvider.ErrorCode.unexpectedValueClassError.rawValue) }
        return image
    }
    public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler handler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress? {
        handler(type == "public.jpeg" ? jpegData(compressionQuality: 0.9) : pngData(), nil)
        return nil
    }
}
extension NSString: NSItemProviderReading, NSItemProviderWriting {
    public static var readableTypeIdentifiersForItemProvider: [String] { String.readableTypeIdentifiersForItemProvider }
    public static var writableTypeIdentifiersForItemProvider: [String] { String.writableTypeIdentifiersForItemProvider }
    public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> Self {
        let text = NSString(string: try String.object(withItemProviderData: data, typeIdentifier: typeIdentifier))
        return unsafeDowncast(text, to: Self.self)
    }
    public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler handler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress? {
        String(describing: self).loadData(withTypeIdentifier: type, forItemProviderCompletionHandler: handler)
    }
}

extension UIActivityItemsConfiguration {
    public convenience init(itemProviders: [NSItemProvider]) { self.init(simItems: itemProviders) }
    public convenience init(objects: [any NSItemProviderWriting]) { self.init(simItems: objects) }
}
extension UIEventAttribution {
    public convenience init(sourceIdentifier: UInt8, destinationURL: URL, sourceDescription: String, purchaser: String) {
        self.init(simSource: Int(sourceIdentifier), destinationURL: destinationURL, sourceDescription: sourceDescription, purchaser: purchaser)
    }
    public var sourceIdentifier: UInt8 { UInt8(truncatingIfNeeded: simSource) }
}
