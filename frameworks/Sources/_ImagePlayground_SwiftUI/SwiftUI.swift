@_exported import ImagePlayground
@_exported import SwiftUI

// There is no model that makes images here, so the sheet closes at once and the app hears that the person cancelled.

private struct OptionsKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue = ImagePlaygroundOptions() }
private struct StyleKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue: (ImagePlaygroundStyle, [ImagePlaygroundStyle]) = (.animation, ImagePlaygroundStyle.all) }
extension EnvironmentValues {
  public internal(set) var imagePlaygroundOptions: ImagePlaygroundOptions { get { self[OptionsKey.self] } set { self[OptionsKey.self] = newValue } }
  fileprivate var styles: (ImagePlaygroundStyle, [ImagePlaygroundStyle]) { get { self[StyleKey.self] } set { self[StyleKey.self] = newValue } }
  public var imagePlaygroundSelectedGenerationStyle: ImagePlaygroundStyle { styles.0 }
  public var imagePlaygroundAllowedGenerationStyles: [ImagePlaygroundStyle] { styles.1 }
}
extension View {
  nonisolated public func imagePlaygroundOptions(_ options: ImagePlaygroundOptions = ImagePlaygroundOptions()) -> some View { environment(\.imagePlaygroundOptions, options) }
  nonisolated public func imagePlaygroundGenerationStyle(_ style: ImagePlaygroundStyle, in allowedStyles: [ImagePlaygroundStyle] = ImagePlaygroundStyle.all) -> some View { environment(\.styles, (style, allowedStyles)) }

  private func closes(_ isPresented: Binding<Bool>, _ onCancellation: (() -> Void)?) -> some View { _closesAtOnce(isPresented, "images from Image Playground") { onCancellation?() } }
  public func imagePlaygroundSheet(isPresented: Binding<Bool>, concept: String, sourceImage: Image? = nil, onCompletion: @escaping (URL) -> Void, onCancellation: (() -> Void)? = nil) -> some View { closes(isPresented, onCancellation) }
  public func imagePlaygroundSheet(isPresented: Binding<Bool>, concept: String, sourceImageURL: URL, onCompletion: @escaping (URL) -> Void, onCancellation: (() -> Void)? = nil) -> some View { closes(isPresented, onCancellation) }
  public func imagePlaygroundSheet(isPresented: Binding<Bool>, concepts: [ImagePlaygroundConcept] = [], sourceImage: Image? = nil, onCompletion: @escaping (URL) -> Void, onCancellation: (() -> Void)? = nil) -> some View { closes(isPresented, onCancellation) }
  public func imagePlaygroundSheet(isPresented: Binding<Bool>, concepts: [ImagePlaygroundConcept] = [], sourceImageURL: URL, onCompletion: @escaping (URL) -> Void, onCancellation: (() -> Void)? = nil) -> some View { closes(isPresented, onCancellation) }
  public func imagePlaygroundSheet(isPresented: Binding<Bool>, concept: String, sourceImage: Image? = nil, onCompletion: @escaping (URL) -> Void, onAdaptiveImageGlyphCreation: @escaping (NSAdaptiveImageGlyph) -> Void, onCancellation: (() -> Void)? = nil) -> some View { closes(isPresented, onCancellation) }
  public func imagePlaygroundSheet(isPresented: Binding<Bool>, concept: String, sourceImageURL: URL, onCompletion: @escaping (URL) -> Void, onAdaptiveImageGlyphCreation: @escaping (NSAdaptiveImageGlyph) -> Void, onCancellation: (() -> Void)? = nil) -> some View { closes(isPresented, onCancellation) }
  public func imagePlaygroundSheet(isPresented: Binding<Bool>, concepts: [ImagePlaygroundConcept] = [], sourceImage: Image? = nil, onCompletion: @escaping (URL) -> Void, onAdaptiveImageGlyphCreation: @escaping (NSAdaptiveImageGlyph) -> Void, onCancellation: (() -> Void)? = nil) -> some View { closes(isPresented, onCancellation) }
  public func imagePlaygroundSheet(isPresented: Binding<Bool>, concepts: [ImagePlaygroundConcept] = [], sourceImageURL: URL, onCompletion: @escaping (URL) -> Void, onAdaptiveImageGlyphCreation: @escaping (NSAdaptiveImageGlyph) -> Void, onCancellation: (() -> Void)? = nil) -> some View { closes(isPresented, onCancellation) }
}
