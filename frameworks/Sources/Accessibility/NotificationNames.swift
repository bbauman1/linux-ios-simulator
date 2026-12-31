import Foundation

// The names under which the notifications had their place in NSNotification.Name.
extension NSNotification.Name {
  public static let AXAnimatedImagesEnabledDidChange = Self("com.apple.accessibility.reduce.motion.autoplay.animated.images.status")
  public static let AXPrefersHeadAnchorAlternativeDidChange = Self("AXPrefersHeadAnchorAlternativeDidChangeNotification")
  public static let AXPrefersHorizontalTextLayoutDidChange = Self("com.apple.accessibility.prefers.horizontal.text")
}
