@_spi(Host) import SwiftUI
import UIKit

extension ImageRenderer {
    public var uiImage: UIImage? {
        _ = OffscreenHost.view
        return cgImage.map { UIImage(cgImage: $0, scale: scale, orientation: .up) }
    }
}
/// A drawing needs the fonts and pictures of a host. In a unit test, or before the first screen, there may be none yet.
@MainActor private enum OffscreenHost {
    static let view: HostView = {
        let view = HostView(root: AnyView(EmptyView()))
        _ = view.host
        return view
    }()
}
