import SwiftUI
import UIKit

extension ProjectionTransform {
    /// A layer's transform for a flat view: the third row and column don't matter to it.
    public init(_ m: CATransform3D) { self.init(); (m11, m12, m13, m21, m22, m23, m31, m32, m33) = (m.m11, m.m12, m.m14, m.m21, m.m22, m.m24, m.m41, m.m42, m.m44) }
}
