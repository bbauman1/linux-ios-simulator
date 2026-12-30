@_exported import SceneKit
@_exported import SwiftUI
import _SwiftUI_UIKit

/// Shows a 3D scene in SwiftUI.
@preconcurrency @MainActor public struct SceneView: View {
  public struct Options: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let allowsCameraControl = Options(rawValue: 1), rendersContinuously = Options(rawValue: 2), autoenablesDefaultLighting = Options(rawValue: 4)
    public static let jitteringEnabled = Options(rawValue: 8), temporalAntialiasingEnabled = Options(rawValue: 16)
  }
  let scene: SCNScene?, eye: SCNNode?, options: Options, frames: Int, smooth: SCNAntialiasingMode, delegate: (any SCNSceneRendererDelegate)?
  public init(scene: SCNScene? = nil, pointOfView: SCNNode? = nil, options: Options = [], preferredFramesPerSecond: Int = 60, antialiasingMode: SCNAntialiasingMode = .multisampling4X, delegate: (any SCNSceneRendererDelegate)? = nil, technique: Any? = nil) {
    (self.scene, eye, self.options, frames, smooth, self.delegate) = (scene, pointOfView, options, preferredFramesPerSecond, antialiasingMode, delegate)
  }
  public var body: some View { Page(settings: self) }
}
private struct Page: UIViewRepresentable {
  let settings: SceneView
  /// The camera of the last update: the view may have made one of its own since.
  final class Memory { weak var eye: SCNNode? }
  func makeCoordinator() -> Memory { Memory() }
  func makeUIView(context: Context) -> SCNView { SCNView() }
  func updateUIView(_ view: SCNView, context: Context) {
    let options = settings.options
    if view.scene !== settings.scene { view.scene = settings.scene }
    if settings.eye !== context.coordinator.eye { view.pointOfView = settings.eye; context.coordinator.eye = settings.eye }
    if view.allowsCameraControl != options.contains(.allowsCameraControl) { view.allowsCameraControl = options.contains(.allowsCameraControl) }
    if view.antialiasingMode != settings.smooth { view.antialiasingMode = settings.smooth }
    view.rendersContinuously = options.contains(.rendersContinuously); view.autoenablesDefaultLighting = options.contains(.autoenablesDefaultLighting)
    view.preferredFramesPerSecond = settings.frames; view.delegate = settings.delegate
  }
}
