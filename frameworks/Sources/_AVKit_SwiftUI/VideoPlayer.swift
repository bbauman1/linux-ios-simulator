@_exported import AVKit
@_exported import SwiftUI
import _SwiftUI_UIKit

private struct Page: UIViewControllerRepresentable {
  let player: AVPlayer?
  func makeUIViewController(context: Context) -> AVPlayerViewController { let c = AVPlayerViewController(); c.player = player; return c }
  func updateUIViewController(_ c: AVPlayerViewController, context: Context) { if c.player !== player { c.player = player } }
  static func dismantleUIViewController(_ c: AVPlayerViewController, coordinator: ()) { c.player = nil }
}
/// A video with controls. The overlay sits above the picture.
@preconcurrency @MainActor public struct VideoPlayer<VideoOverlay: View>: View {
  private let player: AVPlayer?, overlay: VideoOverlay
  public init(player: AVPlayer?, @ViewBuilder videoOverlay: () -> VideoOverlay) { self.player = player; overlay = videoOverlay() }
  public var body: some View { Page(player: player).overlay { overlay } }
}
extension VideoPlayer where VideoOverlay == EmptyView { public init(player: AVPlayer?) { self.init(player: player) { EmptyView() } } }

// iPhone buttons that take a photo. There are none here, so nothing calls the actions.
extension View {
  nonisolated public func onCameraCaptureEvent(isEnabled: Bool = true, action: @escaping (AVCaptureEvent) -> Void) -> some View { self }
  nonisolated public func onCameraCaptureEvent(isEnabled: Bool = true, primaryAction: @escaping (AVCaptureEvent) -> Void, secondaryAction: @escaping (AVCaptureEvent) -> Void) -> some View { self }
  nonisolated public func onCameraCaptureEvent(isEnabled: Bool = true, defaultSoundDisabled: Bool, action: @escaping (AVCaptureEvent) -> Void) -> some View { self }
  nonisolated public func onCameraCaptureEvent(isEnabled: Bool = true, defaultSoundDisabled: Bool, primaryAction: @escaping (AVCaptureEvent) -> Void, secondaryAction: @escaping (AVCaptureEvent) -> Void) -> some View { self }
}
