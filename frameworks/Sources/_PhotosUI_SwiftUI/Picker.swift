@_exported import _PhotosCore
@_exported import PhotosUI  // An overlay takes the place of the module, so it has to bring it along
import FoundationAdditions
@_exported import SwiftUI

public struct PhotosPickerItem: Equatable, Hashable, Sendable {
  public struct EncodingDisambiguationPolicy: Equatable, Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), current = Self(name: "current"), compatible = Self(name: "compatible")
  }
  let id: String, knowsLibrary: Bool
  /// Only a picker that was given a photo library tells.
  public var itemIdentifier: String? { knowsLibrary ? id : nil }
  public init(itemIdentifier: String) { (id, knowsLibrary) = (itemIdentifier, true) }
  init(_ asset: _PhotoAsset, knowsLibrary: Bool) { (id, self.knowsLibrary) = (asset.id, knowsLibrary) }
  var asset: _PhotoAsset? { _PhotoLibrary.shared.asset(id: id) }
  public var supportedContentTypes: [UTType] { asset.map { [$0.type] } ?? [] }
  /// Nil when the type cannot be made from a picture or film of this kind.
  public func loadTransferable<T: Transferable>(type: T.Type) async throws -> T? {
    guard let provider = asset?.itemProvider() else { throw CocoaError(.fileNoSuchFile) }
    guard provider.hasItem(for: type) else { return nil }
    return try await withCheckedThrowingContinuation { next in
      provider.loadTransferable(type: type) { result in nonisolated(unsafe) let result = result; next.resume(with: result) }
    }
  }
  @discardableResult
  public func loadTransferable<T: Transferable>(type: T.Type, completionHandler: @escaping @Sendable (Result<T?, any Error>) -> Void) -> Progress {
    let progress = Progress(totalUnitCount: 1)
    Task {
      do { let value = try await loadTransferable(type: type); completionHandler(.success(value)) } catch { completionHandler(.failure(error)) }
      progress.completedUnitCount = 1
    }
    return progress
  }
  public static func == (a: Self, b: Self) -> Bool { a.id == b.id }
  public func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
public struct PhotosPickerSelectionBehavior: Equatable, Hashable, Sendable {
  let isOrdered: Bool, isContinuous: Bool
  public static let `default` = Self(isOrdered: false, isContinuous: false), ordered = Self(isOrdered: true, isContinuous: false)
  /// The app sees each tap while the picker is open.
  public static let continuous = Self(isOrdered: false, isContinuous: true), continuousAndOrdered = Self(isOrdered: true, isContinuous: true)
}
public struct PhotosPickerStyle: Equatable, Hashable, Sendable {
  let name: String
  public static let presentation = Self(name: "presentation"), inline = Self(name: "inline"), compact = Self(name: "compact")
}
private struct StyleKey: EnvironmentKey { static let defaultValue = PhotosPickerStyle.presentation }
extension EnvironmentValues { var photosPickerStyle: PhotosPickerStyle { get { self[StyleKey.self] } set { self[StyleKey.self] = newValue } } }

/// What the modifiers around a picker change about it.
struct PhotosPickerWords { var hiddenEdges: Edge.Set = [], title: String?, prompt: String?, staysOpen = false, container: String?, primary = PHPickerPrimaryButtonType.automatic, secondary = PHPickerSecondaryButtonType.automatic, onPrimary: (@MainActor () -> Void)?, onSecondary: (@MainActor () -> Void)? }
private struct WordsKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue = PhotosPickerWords() }
extension EnvironmentValues { var photosPickerWords: PhotosPickerWords { get { self[WordsKey.self] } set { self[WordsKey.self] = newValue } } }

/// What a picker was asked for.
struct PhotosRequest {
  let selection: Binding<[PhotosPickerItem]>, isMultiple: Bool, most: Int?, behavior: PhotosPickerSelectionBehavior, filter: PHPickerFilter?, knowsLibrary: Bool
  /// Fewer pictures than this can't be added.
  var least = 0
  init(_ selection: Binding<PhotosPickerItem?>, _ filter: PHPickerFilter?, _ knowsLibrary: Bool) {
    self.selection = Binding(get: { selection.wrappedValue.map { [$0] } ?? [] }, set: { selection.wrappedValue = $0.first })
    (isMultiple, most, behavior, self.filter, self.knowsLibrary) = (false, 1, .default, filter, knowsLibrary)
  }
  init(_ selection: Binding<[PhotosPickerItem]>, _ most: Int?, _ behavior: PhotosPickerSelectionBehavior, _ filter: PHPickerFilter?, _ knowsLibrary: Bool) {
    (self.selection, isMultiple, self.most, self.behavior, self.filter, self.knowsLibrary) = (selection, true, most.flatMap { $0 > 0 ? $0 : nil }, behavior, filter, knowsLibrary)
  }
  init<R: RangeExpression>(_ selection: Binding<[PhotosPickerItem]>, _ range: R, _ behavior: PhotosPickerSelectionBehavior, _ filter: PHPickerFilter?, _ knowsLibrary: Bool) where R.Bound == Int {
    // As in `prefix`, a range without an end goes on to the largest number there is.
    let all = range.relative(to: 0..<Int.max)
    self.init(selection, all.upperBound == .max ? nil : max(all.upperBound - 1, 1), behavior, filter, knowsLibrary)
    least = all.lowerBound
  }
}

public struct PhotosPicker<Label: View>: View {
  let request: PhotosRequest, label: Label
  @State private var isPresented = false
  @Environment(\.photosPickerStyle) private var style
  init(_ request: PhotosRequest, _ label: Label) { (self.request, self.label) = (request, label) }
  public var body: some View {
    if style == .presentation {
      Button { isPresented = true } label: { label }.photosSheet($isPresented, request)
    } else {
      PhotosGrid(request: request, isInline: true, isCompact: style == .compact, close: {})
    }
  }
}
extension PhotosPicker {
  public init(selection: Binding<PhotosPickerItem?>, matching filter: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, @ViewBuilder label: () -> Label) {
    self.init(PhotosRequest(selection, filter, false), label())
  }
  public init(selection: Binding<PhotosPickerItem?>, matching filter: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary, @ViewBuilder label: () -> Label) {
    self.init(PhotosRequest(selection, filter, true), label())
  }
  public init(selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching filter: PHPickerFilter? = nil,
              preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, @ViewBuilder label: () -> Label) {
    self.init(PhotosRequest(selection, maxSelectionCount, selectionBehavior, filter, false), label())
  }
  public init(selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching filter: PHPickerFilter? = nil,
              preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary, @ViewBuilder label: () -> Label) {
    self.init(PhotosRequest(selection, maxSelectionCount, selectionBehavior, filter, true), label())
  }
}
extension PhotosPicker where Label == Text {
  public init(_ title: LocalizedStringKey, selection: Binding<PhotosPickerItem?>, matching filter: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic) {
    self.init(PhotosRequest(selection, filter, false), Text(title))
  }
  @_disfavoredOverload
  public init<S: StringProtocol>(_ title: S, selection: Binding<PhotosPickerItem?>, matching filter: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic) {
    self.init(PhotosRequest(selection, filter, false), Text(title))
  }
  public init(_ title: LocalizedStringKey, selection: Binding<PhotosPickerItem?>, matching filter: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary) {
    self.init(PhotosRequest(selection, filter, true), Text(title))
  }
  @_disfavoredOverload
  public init<S: StringProtocol>(_ title: S, selection: Binding<PhotosPickerItem?>, matching filter: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary) {
    self.init(PhotosRequest(selection, filter, true), Text(title))
  }
  public init(_ title: LocalizedStringKey, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching filter: PHPickerFilter? = nil,
              preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic) {
    self.init(PhotosRequest(selection, maxSelectionCount, selectionBehavior, filter, false), Text(title))
  }
  @_disfavoredOverload
  public init<S: StringProtocol>(_ title: S, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching filter: PHPickerFilter? = nil,
                                 preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic) {
    self.init(PhotosRequest(selection, maxSelectionCount, selectionBehavior, filter, false), Text(title))
  }
  public init(_ title: LocalizedStringKey, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching filter: PHPickerFilter? = nil,
              preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary) {
    self.init(PhotosRequest(selection, maxSelectionCount, selectionBehavior, filter, true), Text(title))
  }
}
extension View {
  fileprivate func photosSheet(_ isPresented: Binding<Bool>, _ request: PhotosRequest) -> some View {
    sheet(isPresented: isPresented) { NavigationStack { PhotosGrid(request: request, isInline: false, isCompact: false) { isPresented.wrappedValue = false } } }
  }
  public func photosPicker(isPresented: Binding<Bool>, selection: Binding<PhotosPickerItem?>, matching filter: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic) -> some View {
    photosSheet(isPresented, PhotosRequest(selection, filter, false))
  }
  public func photosPicker(isPresented: Binding<Bool>, selection: Binding<PhotosPickerItem?>, matching filter: PHPickerFilter? = nil, preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic,
                           photoLibrary: PHPhotoLibrary) -> some View { photosSheet(isPresented, PhotosRequest(selection, filter, true)) }
  public func photosPicker(isPresented: Binding<Bool>, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching filter: PHPickerFilter? = nil,
                           preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic) -> some View {
    photosSheet(isPresented, PhotosRequest(selection, maxSelectionCount, selectionBehavior, filter, false))
  }
  public func photosPicker(isPresented: Binding<Bool>, selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching filter: PHPickerFilter? = nil,
                           preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary) -> some View {
    photosSheet(isPresented, PhotosRequest(selection, maxSelectionCount, selectionBehavior, filter, true))
  }
  public func photosPicker<R: RangeExpression>(isPresented: Binding<Bool>, selection: Binding<[PhotosPickerItem]>, selectionRange: R, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching filter: PHPickerFilter? = nil,
                                               preferredItemEncoding: PhotosPickerItem.EncodingDisambiguationPolicy = .automatic, photoLibrary: PHPhotoLibrary? = nil) -> some View where R.Bound == Int {
    photosSheet(isPresented, PhotosRequest(selection, selectionRange, selectionBehavior, filter, photoLibrary != nil))
  }
  public func photosPickerTitle(_ title: String?) -> some View { transformEnvironment(\.photosPickerWords) { $0.title = title } }
  /// A line above the pictures.
  public func photosPickerPrompt(_ prompt: String?) -> some View { transformEnvironment(\.photosPickerWords) { $0.prompt = prompt } }
  public func photosPickerAutomaticDismissDisabled(_ isDisabled: Bool = true) -> some View { transformEnvironment(\.photosPickerWords) { $0.staysOpen = isDisabled } }
  public func photosPickerButtonType(primary: PHPickerPrimaryButtonType, secondary: PHPickerSecondaryButtonType) -> some View { transformEnvironment(\.photosPickerWords) { ($0.primary, $0.secondary) = (primary, secondary) } }
  public func photosPickerOnPrimaryAction(_ action: @escaping @MainActor () -> Void) -> some View { transformEnvironment(\.photosPickerWords) { $0.onPrimary = action } }
  public func photosPickerOnSecondaryAction(_ action: @escaping @MainActor () -> Void) -> some View { transformEnvironment(\.photosPickerWords) { $0.onSecondary = action } }
  /// Shows only what is in this album.
  public func photosPickerContainerIdentifier(_ containerIdentifier: String?) -> some View { transformEnvironment(\.photosPickerWords) { $0.container = containerIdentifier } }
  /// The pictures are handed over as they are, with all they say about themselves.
  public func photosPickerMetadataOptions(_ metadataOptions: PHPickerMetadataOptions) -> some View { self }
  public func photosPickerStyle(_ style: PhotosPickerStyle) -> some View { environment(\.photosPickerStyle, style) }
  /// The picker has no search, staging area or other extras to turn off.
  public func photosPickerDisabledCapabilities(_ capabilities: PHPickerCapabilities) -> some View { self }
  public func photosPickerAccessoryVisibility(_ visibility: Visibility, edges: Edge.Set = .all) -> some View { transformEnvironment(\.photosPickerWords) { if visibility == .hidden { $0.hiddenEdges.formUnion(edges) } else { $0.hiddenEdges.subtract(edges) } } }
}

@MainActor private final class Thumbnails {
  static let shared = Thumbnails()
  private var known: [_PhotoAsset: Image] = [:]
  func image(_ asset: _PhotoAsset) -> Image? {
    if let image = known[asset] { return image }
    guard let picture = asset.image(maxPixelSize: 400) else { return nil }
    let image = Image(decorative: picture, scale: 1)
    known[asset] = image
    return image
  }
}
private struct PhotosGrid: View {
  let request: PhotosRequest, isInline: Bool, isCompact: Bool, close: () -> Void
  @State private var chosen: [PhotosPickerItem]?
  @Environment(\.photosPickerWords) private var words
  private func finish() { if !words.staysOpen { close() } }
  private var picked: [PhotosPickerItem] { chosen ?? (request.knowsLibrary || request.behavior.isContinuous || isInline ? request.selection.wrappedValue : []) }
  private var isImmediate: Bool { isInline || request.behavior.isContinuous }

  private func tap(_ asset: _PhotoAsset) {
    let item = PhotosPickerItem(asset, knowsLibrary: request.knowsLibrary)
    guard request.isMultiple else { request.selection.wrappedValue = [item]; finish(); return }
    var next = picked
    if let index = next.firstIndex(of: item) { next.remove(at: index) } else if next.count < request.most ?? .max { next.append(item) } else { return }
    chosen = next
    if isImmediate { request.selection.wrappedValue = next }
  }
  @ViewBuilder private func badge(_ index: Int?) -> some View {
    if let index {
      ZStack {
        Circle().fill(.blue)
        if request.behavior.isOrdered { Text(verbatim: "\(index + 1)").font(.footnote.bold()).foregroundStyle(.white) } else { Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(.white) }
        Circle().strokeBorder(.white, lineWidth: 1.5)
      }.frame(width: 24, height: 24).padding(5)
    }
  }
  private func cell(_ asset: _PhotoAsset, side: CGFloat?) -> some View {
    let index = picked.firstIndex(of: PhotosPickerItem(asset, knowsLibrary: false))
    return Button { tap(asset) } label: {
      Color(white: 0.5, opacity: 0.2).aspectRatio(1, contentMode: .fit)
        .overlay { if let image = Thumbnails.shared.image(asset) { image.resizable().aspectRatio(contentMode: .fill) } else { Image(systemName: "video.fill").foregroundStyle(.secondary) } }
        .clipped()
        .overlay { if index != nil { Color.white.opacity(0.25) } }
        .overlay(alignment: .bottomTrailing) { badge(index) }
        .overlay(alignment: .bottomLeading) { if asset.isVideo { Image(systemName: "video.fill").font(.caption).foregroundStyle(.white).padding(6) } }
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain).frame(width: side)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel((asset.isVideo ? "Video, " : "Photo, ") + asset.id)
    .accessibilityAddTraits(index == nil ? .isButton : [.isButton, .isSelected])
  }
  var body: some View {
    let album = words.container.flatMap { _PhotoLibrary.shared.test(album: $0) }
    let assets = _PhotoLibrary.shared.assets().filter { (request.filter?._accepts($0) ?? true) && (album?($0) ?? true) }
    Group {
      if assets.isEmpty { ContentUnavailableView("No Photos", systemImage: "photo.on.rectangle") } else if isCompact {
        ScrollView(.horizontal) { HStack(spacing: 2) { ForEach(assets) { cell($0, side: 100) } } }.frame(height: 100)
      } else {
        ScrollView { LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 3), spacing: 2) { ForEach(assets) { cell($0, side: nil) } } }
      }
    }
    .safeAreaInset(edge: .top, spacing: 0) { if let prompt = words.prompt { Text(verbatim: prompt).font(.footnote).foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(8).background(.bar) } }
    .navigationTitle(words.title ?? "Photos").navigationBarTitleDisplayMode(.inline).toolbar(words.hiddenEdges.contains(.top) && !isInline ? .hidden : .automatic, for: .navigationBar)
    .toolbar {
      if !isInline {
        ToolbarItem(placement: .cancellationAction) {
          if words.secondary != .hidden {
            Button(words.secondary._title ?? "Cancel") {
              words.onSecondary?()
              if words.secondary == .clear { chosen = []; if isImmediate { request.selection.wrappedValue = [] } } else if words.secondary != .back { close() }
            }
          }
        }
        ToolbarItem(placement: .confirmationAction) {
          if request.isMultiple, words.primary != .hidden {
            Button(words.primary._title ?? (isImmediate ? "Done" : "Add")) { if !isImmediate { request.selection.wrappedValue = picked }; words.onPrimary?(); finish() }
              .disabled(!isImmediate && picked.isEmpty && request.selection.wrappedValue.isEmpty || picked.count < request.least)
          }
        }
      }
    }
  }
}
/// Sheets for shared albums and for Apple Reference Images. There are none of either here.
extension View {
  public func photosSharedAlbumCustomizationSheet(isPresented: Binding<Bool>, albumIdentifier: String?, photoLibrary: PHPhotoLibrary, onCompletion: (((any Error)?) -> Void)? = nil) -> some View {
    _closesAtOnce(isPresented, "photosSharedAlbumCustomizationSheet: there are no shared albums") { onCompletion?(CocoaError(.featureUnsupported)) }
  }
  public func photosReferenceImageViewer(asset: Binding<PHAsset?>, adjustedImage: CGImage? = nil, onProcessingCompletion: ((Result<PHAsset, any Error>) -> Void)?) -> some View {
    _closesAtOnce(Binding { asset.wrappedValue != nil } set: { if !$0 { asset.wrappedValue = nil } }, "photosReferenceImageViewer") { onProcessingCompletion?(.failure(CocoaError(.featureUnsupported))) }
  }
  public func photosReferenceImageViewer(pickerItem: Binding<PhotosPickerItem?>, adjustedImage: CGImage? = nil, onProcessingCompletion: ((Result<PHAsset, any Error>) -> Void)?) -> some View {
    _closesAtOnce(Binding { pickerItem.wrappedValue != nil } set: { if !$0 { pickerItem.wrappedValue = nil } }, "photosReferenceImageViewer") { onProcessingCompletion?(.failure(CocoaError(.featureUnsupported))) }
  }
  public func photosReferenceImageViewer(fileURL: Binding<URL?>, adjustedImage: CGImage? = nil, onProcessingCompletion: ((Result<URL, any Error>) -> Void)?) -> some View {
    _closesAtOnce(Binding { fileURL.wrappedValue != nil } set: { if !$0 { fileURL.wrappedValue = nil } }, "photosReferenceImageViewer") { onProcessingCompletion?(.failure(CocoaError(.featureUnsupported))) }
  }
}
