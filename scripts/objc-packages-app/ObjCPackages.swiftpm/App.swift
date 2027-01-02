import CoreImage
import SDWebImage
import SwiftUI

@main struct ObjCPackagesApp: App {
    var body: some Scene { WindowGroup { ResultsView() } }
}

/// Uses a little of each package. Says "All packages work" once everything gave the right answer.
struct ResultsView: View {
    @State private var results: [String: Bool] = [:]

    var body: some View {
        List {
            Text(results.count == 3 && results.values.allSatisfy { $0 } ? "All packages work" : "Something is missing").font(.headline)
            ForEach(results.sorted { $0.key < $1.key }, id: \.key) { LabeledContent($0.key, value: $0.value ? "works" : "WRONG") }
        }
        .task {
            let square = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).image { context in
                UIColor.blue.setFill(); context.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
            }
            results["Resizing"] = square.sd_resizedImage(with: CGSize(width: 10, height: 10), scaleMode: .fill)?.size == CGSize(width: 10, height: 10)
            SDImageCache.shared.storeImage(toMemory: square, forKey: "square")
            results["Cache"] = SDImageCache.shared.imageFromMemoryCache(forKey: "square")?.size == square.size
            // A picture of Core Image goes through Core Image's filters, with a color made from UIKit's.
            let filtered = UIImage(ciImage: CIImage(color: .blue).cropped(to: CGRect(x: 0, y: 0, width: 20, height: 20)))
            results["Filters"] = filtered.sd_tintedImage(with: .red)?.ciImage != nil
        }
    }
}
