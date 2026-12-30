import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
#if canImport(ImageIO)
import ImageIO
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
/// Loads an image from the web and shows it when it is there.
public struct AsyncImage<Content: View>: View {
    let url: URL?, scale: CGFloat, transaction: Transaction, content: (AsyncImagePhase) -> Content
    @State private var phase = AsyncImagePhase.empty
    public init(url: URL?, scale: CGFloat = 1, transaction: Transaction = Transaction(), @ViewBuilder content: @escaping (AsyncImagePhase) -> Content) {
        (self.url, self.scale, self.transaction, self.content) = (url, scale, transaction, content)
    }
    public init<I: View, P: View>(url: URL?, scale: CGFloat = 1, @ViewBuilder content: @escaping (Image) -> I, @ViewBuilder placeholder: @escaping () -> P) where Content == _ConditionalContent<I, P> {
        self.init(url: url, scale: scale) { phase in if let image = phase.image { content(image) } else { placeholder() } }
    }
    public init(url: URL?, scale: CGFloat = 1) where Content == _ConditionalContent<Image, Color> {
        self.init(url: url, scale: scale) { phase in if let image = phase.image { image } else { Color.gray.opacity(0.3) } }
    }
    @concurrent private static func load(_ url: URL) async throws -> PixelImage {
        if url.isFileURL { return try PixelImage.decode(Data(contentsOf: url)) }
        let (data, response) = try await URLSession.shared.data(from: url)
        if let status = (response as? HTTPURLResponse)?.statusCode, status >= 400 { throw URLError(.badServerResponse) }
        return try PixelImage.decode(data)
    }
    public var body: some View {
        content(phase).task(id: url) { @MainActor in
            if phase.image != nil || phase.error != nil { phase = .empty }
            guard let url else { return }
            do {
                let image = Image(pixels: try await Self.load(url), scale: scale, label: nil)
                withTransaction(transaction) { phase = .success(image) }
            } catch { if !Task.isCancelled { withTransaction(transaction) { phase = .failure(error) } } }
        }
    }
}
