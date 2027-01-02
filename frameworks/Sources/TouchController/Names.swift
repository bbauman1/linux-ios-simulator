// The options of TouchController.
import Foundation

public enum TCControlLayoutAnchor: Int, Sendable {
  case bottomCenter = 7
  case bottomLeft = 6
  case bottomRight = 8
  case center = 4
  case centerLeft = 3
  case centerRight = 5
  case topCenter = 1
  case topLeft = 0
  case topRight = 2
}
public enum TCControlLayoutAnchorCoordinateSystem: Int, Sendable {
  case absolute = 1
  case relative = 0
}
public enum TCColliderShape: Int, Sendable {
  case circle = 0
  case leftSide = 2
  case rect = 1
  case rightSide = 3
}
extension TCControlLabel { public enum Role: Int, Sendable {
  case button
  case directionPad
} }
extension TCThrottle { public enum Orientation: Int, Sendable {
  case horizontal
  case vertical
} }
extension TCControlContents { public enum ButtonShape: Int, Sendable {
  case circle
  case rect
} }
extension TCControlContents { public enum DpadDirection: Int, Sendable {
  case down
  case left
  case right
  case up
} }
extension TCControlContents { public enum DpadElementStyle: Int, Sendable {
  case circle
  case pentagon
} }
