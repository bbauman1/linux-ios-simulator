@_exported import QuickLook
@_exported import SwiftUI
import UIKit
import _SwiftUI_UIKit

private struct Preview: UIViewControllerRepresentable {
  final class Coordinator: QLPreviewControllerDataSource {
    var urls: [URL] = []
    func numberOfPreviewItems(in controller: QLPreviewController) -> Int { urls.count }
    func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> any QLPreviewItem { urls[index] }
  }
  let urls: [URL], index: Int
  func makeCoordinator() -> Coordinator { Coordinator() }
  func makeUIViewController(context: Context) -> QLPreviewController { QLPreviewController() }
  func updateUIViewController(_ c: QLPreviewController, context: Context) {
    guard context.coordinator.urls != urls else { return }
    context.coordinator.urls = urls
    c.dataSource = context.coordinator
    c.currentPreviewItemIndex = index
  }
}
extension View {
  public func quickLookPreview(_ item: Binding<URL?>) -> some View { quickLookPreview(item, in: item.wrappedValue.map { [$0] } ?? []) }
  public func quickLookPreview<Items: RandomAccessCollection>(_ selection: Binding<Items.Element?>, in items: Items) -> some View where Items.Element == URL {
    fullScreenCover(isPresented: Binding { selection.wrappedValue != nil } set: { if !$0 { selection.wrappedValue = nil } }) {
      let urls = Array(items)
      NavigationStack {
        Preview(urls: urls, index: selection.wrappedValue.flatMap(urls.firstIndex(of:)) ?? 0).ignoresSafeArea(edges: .bottom)
          .navigationTitle(selection.wrappedValue?.lastPathComponent ?? "").navigationBarTitleDisplayMode(.inline)
          .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { selection.wrappedValue = nil } } }
      }
    }
  }
}
