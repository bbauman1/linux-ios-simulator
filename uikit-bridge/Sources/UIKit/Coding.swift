// Fonts and colors in archives, where apps keep what the user chose. The keys are our own: Apple's archives can't be read.

func _encode(_ font: UIFont, _ coder: NSCoder) {
    let d = font.fontDescriptor, traits = d.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any]
    coder.encode(font.fontName as NSString, forKey: "name")
    coder.encode(font.familyName as NSString, forKey: "family")
    coder.encode(Double(font.pointSize), forKey: "size")
    coder.encode(Int(d.symbolicTraits.rawValue), forKey: "traits")
    if let weight = (traits?[.weight] as? NSNumber)?.doubleValue { coder.encode(weight, forKey: "weight") }
}
func _decodeFont(_ coder: NSCoder) -> (UIFontDescriptor, CGFloat)? {
    guard let name = coder.decodeObject(of: NSString.self, forKey: "name") as String?, let family = coder.decodeObject(of: NSString.self, forKey: "family") as String? else { return nil }
    let size = CGFloat(coder.decodeDouble(forKey: "size"))
    var d = UIFontDescriptor(name: name, size: size)
    // System fonts have names that apps can't ask for
    if family.hasPrefix(".") {
        d = UIFont.systemFont(ofSize: size, weight: UIFont.Weight(rawValue: coder.containsValue(forKey: "weight") ? coder.decodeDouble(forKey: "weight") : 0)).fontDescriptor
        d = d.withSymbolicTraits(UIFontDescriptor.SymbolicTraits(rawValue: UInt32(coder.decodeInteger(forKey: "traits")))) ?? d
    }
    return (d, size)
}

func _encode(_ color: UIColor, _ coder: NSCoder) {
    for (key, style) in [("light", UIUserInterfaceStyle.light), ("dark", .dark)] {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).getRed(&r, green: &g, blue: &b, alpha: &a)
        for (part, value) in zip("rgba", [r, g, b, a]) { coder.encode(Double(value), forKey: "\(key).\(part)") }
    }
}
/// Red, green, blue and alpha in light and in dark mode
func _decodeColor(_ coder: NSCoder) -> (light: [CGFloat], dark: [CGFloat])? {
    guard coder.containsValue(forKey: "light.r") else { return nil }
    func parts(_ key: String) -> [CGFloat] { "rgba".map { CGFloat(coder.decodeDouble(forKey: "\(key).\($0)")) } }
    return (parts("light"), parts("dark"))
}
func _dynamic(_ light: [CGFloat], _ dark: [CGFloat]) -> (UITraitCollection) -> UIColor {
    { let v = $0.userInterfaceStyle == .dark ? dark : light; return UIColor(red: v[0], green: v[1], blue: v[2], alpha: v[3]) }
}

func _encode(_ a: NSTextAttachment, _ coder: NSCoder) {
    if let d = a.contents { coder.encode(d as NSData, forKey: "contents") }
    if let t = a.fileType { coder.encode(t as NSString, forKey: "type") }
    // With contents the image is made from them again
    if a.contents == nil, let i = a.image, let d = i.pngData() { coder.encode(d as NSData, forKey: "image"); coder.encode(Double(i.scale), forKey: "scale") }
    for (key, value) in zip(["x", "y", "width", "height"], [a.bounds.origin.x, a.bounds.origin.y, a.bounds.width, a.bounds.height]) { coder.encode(Double(value), forKey: key) }
}
func _decode(_ a: NSTextAttachment, _ coder: NSCoder) {
    // On Linux, asking for a key that isn't there fails the whole archive
    func value<T: NSObject & NSCoding>(_ type: T.Type, _ key: String) -> T? { coder.containsValue(forKey: key) ? coder.decodeObject(of: type, forKey: key) : nil }
    a.contents = value(NSData.self, "contents") as Data?
    a.image = a.contents.flatMap { UIImage(data: $0) }
    a.fileType = value(NSString.self, "type") as String?
    if let d = value(NSData.self, "image") { a.image = UIImage(data: d as Data, scale: CGFloat(coder.decodeDouble(forKey: "scale"))) }
    a.bounds = CGRect(x: coder.decodeDouble(forKey: "x"), y: coder.decodeDouble(forKey: "y"), width: coder.decodeDouble(forKey: "width"), height: coder.decodeDouble(forKey: "height"))
}
