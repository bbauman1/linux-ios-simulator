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
// For our own compiler these two lines are in compiler/overlay/Foundation/MoreNames.swift.
#if canImport(FoundationAdditions)
extension NSURL: NSItemProviderReading, NSItemProviderWriting {
    public static var readableTypeIdentifiersForItemProvider: [String] { URL.readableTypeIdentifiersForItemProvider }
    public static var writableTypeIdentifiersForItemProvider: [String] { URL.writableTypeIdentifiersForItemProvider }
    public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> Self {
        let url = try URL.object(withItemProviderData: data, typeIdentifier: typeIdentifier)
        guard let made = NSURL(string: url.absoluteString) else { throw NSError(domain: NSItemProvider.errorDomain, code: NSItemProvider.ErrorCode.unexpectedValueClassError.rawValue) }
        return unsafeDowncast(made, to: Self.self)
    }
    public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler handler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress? {
        handler(Data((absoluteString ?? "").utf8), nil)
        return nil
    }
}
#endif
/// Travels as RTF, which keeps fonts, sizes and colors, and as plain text for everything that reads only that.
extension NSAttributedString: NSItemProviderReading, NSItemProviderWriting {
    public static var readableTypeIdentifiersForItemProvider: [String] { ["public.rtf"] + String.readableTypeIdentifiersForItemProvider }
    public static var writableTypeIdentifiersForItemProvider: [String] { ["public.rtf"] + String.writableTypeIdentifiersForItemProvider }
    public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> Self {
        let text = typeIdentifier == "public.rtf" ? try NSAttributedString(data: data, options: [.documentType: DocumentType.rtf], documentAttributes: nil)
            : NSAttributedString(string: try String.object(withItemProviderData: data, typeIdentifier: typeIdentifier))
        return unsafeDowncast(self == NSMutableAttributedString.self ? NSMutableAttributedString(attributedString: text) : text, to: Self.self)
    }
    public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler handler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress? {
        guard type == "public.rtf" else { handler(Data(string.utf8), nil); return nil }
        do { handler(try self.data(from: NSRange(location: 0, length: length), documentAttributes: [.documentType: DocumentType.rtf]), nil) } catch { handler(nil, error) }
        return nil
    }
}

/// The words alone: other apps, which could show the rest, don't exist here.
extension NSAttributedString: NSItemProviderReading, NSItemProviderWriting {
    public static var readableTypeIdentifiersForItemProvider: [String] { String.readableTypeIdentifiersForItemProvider }
    public static var writableTypeIdentifiersForItemProvider: [String] { String.writableTypeIdentifiersForItemProvider }
    public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> Self {
        let text = NSAttributedString(string: try String.object(withItemProviderData: data, typeIdentifier: typeIdentifier))
        guard let result = (self == NSMutableAttributedString.self ? NSMutableAttributedString(attributedString: text) : text) as? Self else { throw NSError(domain: NSItemProvider.errorDomain, code: NSItemProvider.ErrorCode.unexpectedValueClassError.rawValue) }
        return result
    }
    public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler handler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress? {
        string.loadData(withTypeIdentifier: type, forItemProviderCompletionHandler: handler)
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

extension UIPasteboard {
    /// One for each item. What is set here gets onto the pasteboard once the providers have given it out.
    public var itemProviders: [NSItemProvider] {
        get {
            items.map { item in
                let provider = NSItemProvider()
                for (type, value) in item.sorted(by: { $0.key < $1.key }) {
                    if let image = value as? UIImage { provider.registerObject(image, visibility: .all) }
                    else if let data = value as? Data ?? (value as? String).map({ Data($0.utf8) }) ?? (value as? URL).map({ Data($0.absoluteString.utf8) }) {
                        provider.registerDataRepresentation(forTypeIdentifier: type, visibility: .all) { done in done(data, nil); return nil }
                    }
                }
                return provider
            }
        }
        set { setItemProviders(newValue, localOnly: false, expirationDate: nil) }
    }
    public func setItemProviders(_ itemProviders: [NSItemProvider], localOnly: Bool, expirationDate: Date?) {
        let found = Gathered(itemProviders.count), all = DispatchGroup()
        for (i, provider) in itemProviders.enumerated() {
            for type in provider.registeredTypeIdentifiers {
                all.enter()
                _ = provider.loadDataRepresentation(forTypeIdentifier: type) { data, _ in found.add(data, type, i); all.leave() }
            }
        }
        put(found, once: all)
    }
    /// At once where the objects give their data at once.
    private func put(_ found: Gathered, once all: DispatchGroup) {
        if all.wait(timeout: .now()) == .success { items = found.items; return }
        nonisolated(unsafe) let board = self
        all.notify(queue: .main) { board.items = found.items }
    }
    public func setObjects(_ objects: [any NSItemProviderWriting]) { setObjects(objects, localOnly: false, expirationDate: nil) }
    public func setObjects(_ objects: [any NSItemProviderWriting], localOnly: Bool, expirationDate: Date?) {
        let found = Gathered(objects.count), all = DispatchGroup()
        for (i, object) in objects.enumerated() {
            for type in object.writableTypeIdentifiersForItemProvider ?? Swift.type(of: object).writableTypeIdentifiersForItemProvider {
                all.enter()
                _ = object.loadData(withTypeIdentifier: type) { data, _ in found.add(data, type, i); all.leave() }
            }
        }
        put(found, once: all)
    }
}
private final class Gathered: @unchecked Sendable {
    private let lock = NSLock()
    private(set) var items: [[String: Any]]
    init(_ count: Int) { items = Array(repeating: [:], count: count) }
    func add(_ data: Data?, _ type: String, _ i: Int) { lock.lock(); items[i][type] = data; lock.unlock() }
}
