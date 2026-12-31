import Foundation
import SceneKit
import UIKit
import simd

/// Lights entities with a picture of what is around them. Apple lights only the entities that have a receiver for it. Here one such
/// light, the first that is on and has a receiver, lights the whole scene in place of the view's own surroundings.
public struct ImageBasedLightComponent: Component, @unchecked Sendable {
  public enum Source: Sendable {
    case none
    case single(EnvironmentResource)
    case blend(EnvironmentResource, EnvironmentResource, Float)
    /// Of two pictures the one with the larger part
    var resource: EnvironmentResource? {
      switch self {
      case .none: nil
      case .single(let one): one
      case .blend(let from, let to, let part): part < 0.5 ? from : to
      }
    }
  }
  public var source: Source
  public var intensityExponent: Float
  /// Kept, but the picture doesn't turn with the entity yet
  public var inheritsRotation = false
  public init(source: Source, intensityExponent: Float = 0) { self.source = source; self.intensityExponent = intensityExponent }
}
public struct ImageBasedLightReceiverComponent: Component, @unchecked Sendable {
  public var imageBasedLight: Entity
  public init(imageBasedLight: Entity) { self.imageBasedLight = imageBasedLight }
}
extension Scene {
  var imageBasedLight: ImageBasedLightComponent? {
    var found: ImageBasedLightComponent?
    for one in anchors {
      one.walk { entity in
        guard found == nil, entity.isEnabledInHierarchy, let light = entity.components[ImageBasedLightReceiverComponent.self]?.imageBasedLight,
              light.isEnabledInHierarchy, light.scene === self else { return }
        found = light.components[ImageBasedLightComponent.self]
      }
    }
    return found
  }
}
