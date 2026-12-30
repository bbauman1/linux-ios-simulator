// Apple's headers mark these as safe to share between threads.
extension UIImage: @retroactive @unchecked Sendable {}
extension UIImage.Configuration: @retroactive @unchecked Sendable {}
extension UIImageAsset: @retroactive @unchecked Sendable {}
extension UIColor: @retroactive @unchecked Sendable {}
extension UIFont: @retroactive @unchecked Sendable {}
extension UIFontDescriptor: @retroactive @unchecked Sendable {}
extension UIFontMetrics: @retroactive @unchecked Sendable {}
extension UITraitCollection: @retroactive @unchecked Sendable {}
extension NSParagraphStyle: @retroactive @unchecked Sendable {}
