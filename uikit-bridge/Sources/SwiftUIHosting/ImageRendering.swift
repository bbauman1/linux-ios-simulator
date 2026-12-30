import SwiftUI
import UIKit

extension ImageRenderer {
    public var uiImage: UIImage? { cgImage.map { UIImage(cgImage: $0, scale: scale, orientation: .up) } }
}
