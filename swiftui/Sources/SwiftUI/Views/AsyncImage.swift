import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
#if canImport(ImageIO)
import ImageIO
#endif
#if canImport(CoreTransferable)
import CoreTransferable
import UniformTypeIdentifiers
#endif

public enum AsyncImagePhase: Sendable {
    case empty, success(Image), failure(any Error)
    public var image: Image? { if case .success(let image) = self { image } else { nil } }
    public var error: (any Error)? { if case .failure(let error) = self { error } else { nil } }
}
extension PixelImage {
    /// Decodes PNG, JPEG and the other formats of ImageIO.
    static func decode(_ data: Data) throws -> PixelImage {
        #if canImport(ImageIO)
        if let source = CGImageSourceCreateWithData(data as CFData, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil), let pixels = PixelImage(image) { return pixels }
        #endif
        throw CocoaError(.fileReadCorruptFile)
    }
}
#if canImport(CoreTransferable) && canImport(ImageIO)
extension Image: Transferable {
    /// Reads pictures of any format. An image that is only known by its name cannot be written.
    public static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(contentType: .png) { (image: Image) in
            guard case .pixels(let pixels?, _, _) = image.source, let provider = CGDataProvider(data: pixels.rgba as CFData),
                  let picture = CGImage(width: pixels.width, height: pixels.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: pixels.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                        bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { throw CocoaError(.fileWriteUnknown) }
            let data = NSMutableData()
            guard let target = CGImageDestinationCreateWithData(data as CFMutableData, "public.png" as CFString, 1, nil) else { throw CocoaError(.fileWriteUnknown) }
            CGImageDestinationAddImage(target, picture, nil)
            guard CGImageDestinationFinalize(target) else { throw CocoaError(.fileWriteUnknown) }
            return data as Data
        } importing: { Image(pixels: try PixelImage.decode($0), scale: 1, label: nil) }
        DataRepresentation(importedContentType: .image) { Image(pixels: try PixelImage.decode($0), scale: 1, label: nil) }
    }
}
#endif
private struct AsyncImageSessionKey: EnvironmentKey { static var defaultValue: URLSession { .shared } }
extension EnvironmentValues { fileprivate var asyncImageSession: URLSession { get { self[AsyncImageSessionKey.self] } set { self[AsyncImageSessionKey.self] = newValue } } }
extension View {
    /// What loads the pictures of the `AsyncImage`s inside.
    nonisolated public func asyncImageURLSession(_ urlSession: URLSession) -> some View { environment(\.asyncImageSession, urlSession) }
}
/// Loads an image from the web and shows it when it is there.
public struct AsyncImage<Content: View>: View {
    let url: URL?, scale: CGFloat, transaction: Transaction, content: (AsyncImagePhase) -> Content
    @State private var phase = AsyncImagePhase.empty
    @State private var loaded: URL?
    @Environment(\.asyncImageSession) private var session
    public init(url: URL?, scale: CGFloat = 1, transaction: Transaction = Transaction(), @ViewBuilder content: @escaping (AsyncImagePhase) -> Content) {
        (self.url, self.scale, self.transaction, self.content) = (url, scale, transaction, content)
    }
    public init<I: View, P: View>(url: URL?, scale: CGFloat = 1, @ViewBuilder content: @escaping (Image) -> I, @ViewBuilder placeholder: @escaping () -> P) where Content == _ConditionalContent<I, P> {
        self.init(url: url, scale: scale) { phase in if let image = phase.image { content(image) } else { placeholder() } }
    }
    public init(url: URL?, scale: CGFloat = 1) where Content == _ConditionalContent<Image, Color> {
        self.init(url: url, scale: scale) { phase in if let image = phase.image { image } else { Color.gray.opacity(0.3) } }
    }
    @concurrent private static func load(_ url: URL, _ session: URLSession) async throws -> PixelImage {
        if url.isFileURL { return try PixelImage.decode(Data(contentsOf: url)) }
        let (data, response) = try await session.data(from: url)
        if let status = (response as? HTTPURLResponse)?.statusCode, status >= 400 { throw URLError(.badServerResponse) }
        return try PixelImage.decode(data)
    }
    public var body: some View {
        content(phase).task(id: url) { @MainActor in
            // Back on its tab or screen, it still has its picture.
            if phase.image != nil, loaded == url { return }
            if phase.image != nil || phase.error != nil { phase = .empty }
            loaded = url
            guard let url else { return }
            do {
                let image = Image(pixels: try await Self.load(url, session), scale: scale, label: nil)
                withTransaction(transaction) { phase = .success(image) }
            } catch { if !Task.isCancelled { withTransaction(transaction) { phase = .failure(error) } } }
        }
    }
}
