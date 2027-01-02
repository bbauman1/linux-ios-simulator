// These never change once made, so apps may hand them from task to task, as on iOS.
import CoreGraphics

extension CGImage: @unchecked Sendable {}
extension CGColor: @unchecked Sendable {}
extension CGPath: @unchecked Sendable {}
extension CGColorSpace: @unchecked Sendable {}
extension CGGradient: @unchecked Sendable {}
extension CGColorSpace: @unchecked Sendable {}
