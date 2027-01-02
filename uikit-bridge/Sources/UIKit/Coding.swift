// Fonts and colors in archives, where apps keep what the user chose. The keys are our own: Apple's archives can't be read.
import SimObjC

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

func _encode(_ image: UIImage, _ coder: NSCoder) {
    if let d = image.pngData() { coder.encode(d as NSData, forKey: "image"); coder.encode(Double(image.scale), forKey: "scale") }
}
func _decodeImage(_ coder: NSCoder) -> (Data, CGFloat)? { value(NSData.self, "image", coder).map { ($0 as Data, CGFloat(coder.decodeDouble(forKey: "scale"))) } }

/// On Linux, asking for a key that isn't there fails the whole archive.
private func value<T: NSObject & NSCoding>(_ type: T.Type, _ key: String, _ coder: NSCoder) -> T? { coder.containsValue(forKey: key) ? coder.decodeObject(of: type, forKey: key) : nil }

func _encode(_ a: NSTextAttachment, _ coder: NSCoder) {
    if let d = a.contents { coder.encode(d as NSData, forKey: "contents") }
    if let t = a.fileType { coder.encode(t as NSString, forKey: "type") }
    // With contents the image is made from them again
    if a.contents == nil, let i = a.image, let d = i.pngData() { coder.encode(d as NSData, forKey: "image"); coder.encode(Double(i.scale), forKey: "scale") }
    for (key, value) in zip(["x", "y", "width", "height"], [a.bounds.origin.x, a.bounds.origin.y, a.bounds.width, a.bounds.height]) { coder.encode(Double(value), forKey: key) }
}
func _decode(_ a: NSTextAttachment, _ coder: NSCoder) {
    a.contents = value(NSData.self, "contents", coder) as Data?
    a.image = a.contents.flatMap { UIImage(data: $0) }
    a.fileType = value(NSString.self, "type", coder) as String?
    if let d = value(NSData.self, "image", coder) { a.image = UIImage(data: d as Data, scale: CGFloat(coder.decodeDouble(forKey: "scale"))) }
    a.bounds = CGRect(x: coder.decodeDouble(forKey: "x"), y: coder.decodeDouble(forKey: "y"), width: coder.decodeDouble(forKey: "width"), height: coder.decodeDouble(forKey: "height"))
}

nonisolated(unsafe) private let lengths: [(String, WritableKeyPath<NSMutableParagraphStyle, CGFloat>, KeyPath<NSParagraphStyle, CGFloat>)] = [
    ("lineSpacing", \.lineSpacing, \.lineSpacing),
    ("paragraphSpacing", \.paragraphSpacing, \.paragraphSpacing),
    ("lineHeightMultiple", \.lineHeightMultiple, \.lineHeightMultiple),
    ("minimumLineHeight", \.minimumLineHeight, \.minimumLineHeight),
    ("maximumLineHeight", \.maximumLineHeight, \.maximumLineHeight),
    ("paragraphSpacingBefore", \.paragraphSpacingBefore, \.paragraphSpacingBefore),
    ("firstLineHeadIndent", \.firstLineHeadIndent, \.firstLineHeadIndent),
    ("headIndent", \.headIndent, \.headIndent),
    ("tailIndent", \.tailIndent, \.tailIndent),
    ("defaultTabInterval", \.defaultTabInterval, \.defaultTabInterval),
]
func _encode(_ p: NSParagraphStyle, _ coder: NSCoder) {
    for (key, _, path) in lengths { coder.encode(Double(p[keyPath: path]), forKey: key) }
    coder.encode(Double(p.hyphenationFactor), forKey: "hyphenationFactor")
    coder.encode(p.alignment.rawValue, forKey: "alignment"); coder.encode(p.lineBreakMode.rawValue, forKey: "lineBreakMode")
    coder.encode(p.baseWritingDirection.rawValue, forKey: "baseWritingDirection"); coder.encode(Int(p.lineBreakStrategy.rawValue), forKey: "lineBreakStrategy")
    coder.encode(p.usesDefaultHyphenation, forKey: "usesDefaultHyphenation"); coder.encode(p.allowsDefaultTighteningForTruncation, forKey: "allowsDefaultTighteningForTruncation")
    if p.tabStops != NSParagraphStyle.default.tabStops { coder.encode(NSArray(array: p.tabStops), forKey: "tabStops") }
    if !p.textLists.isEmpty { coder.encode(NSArray(array: p.textLists), forKey: "textLists") }
}
func _decode(_ p: NSParagraphStyle, _ coder: NSCoder) {
    let m = p as? NSMutableParagraphStyle ?? NSMutableParagraphStyle()
    var made = m
    for (key, path, _) in lengths { made[keyPath: path] = CGFloat(coder.decodeDouble(forKey: key)) }
    m.hyphenationFactor = Float(coder.decodeDouble(forKey: "hyphenationFactor"))
    m.alignment = NSTextAlignment(rawValue: coder.decodeInteger(forKey: "alignment")) ?? .natural
    m.lineBreakMode = NSLineBreakMode(rawValue: coder.decodeInteger(forKey: "lineBreakMode")) ?? .byWordWrapping
    m.baseWritingDirection = NSWritingDirection(rawValue: coder.decodeInteger(forKey: "baseWritingDirection")) ?? .natural
    m.lineBreakStrategy = .init(rawValue: .init(coder.decodeInteger(forKey: "lineBreakStrategy")))
    m.usesDefaultHyphenation = coder.decodeBool(forKey: "usesDefaultHyphenation"); m.allowsDefaultTighteningForTruncation = coder.decodeBool(forKey: "allowsDefaultTighteningForTruncation")
    if coder.containsValue(forKey: "tabStops") { m.tabStops = (coder.decodeObject(of: [NSArray.self, NSTextTab.self], forKey: "tabStops") as? NSArray)?.compactMap { $0 as? NSTextTab } ?? [] }
    if coder.containsValue(forKey: "textLists") { m.textLists = (coder.decodeObject(of: [NSArray.self, NSTextList.self], forKey: "textLists") as? NSArray)?.compactMap { $0 as? NSTextList } ?? [] }
    if m !== p { so_style_take(p._o, m._o) }
}
func _encode(_ t: NSTextTab, _ coder: NSCoder) { coder.encode(t.alignment.rawValue, forKey: "alignment"); coder.encode(Double(t.location), forKey: "location") }
func _encode(_ l: NSTextList, _ coder: NSCoder) {
    coder.encode(l.markerFormat.rawValue as NSString, forKey: "format"); coder.encode(Int(l.listOptions.rawValue), forKey: "options"); coder.encode(l.startingItemNumber, forKey: "start")
}
func _decodeList(_ coder: NSCoder) -> (NSTextList.MarkerFormat, NSTextList.Options, Int)? {
    value(NSString.self, "format", coder).map { (.init(rawValue: $0 as String), .init(rawValue: .init(coder.decodeInteger(forKey: "options"))), coder.decodeInteger(forKey: "start")) }
}
func _encode(_ s: NSShadow, _ coder: NSCoder) {
    coder.encode(Double(s.shadowOffset.width), forKey: "width"); coder.encode(Double(s.shadowOffset.height), forKey: "height"); coder.encode(Double(s.shadowBlurRadius), forKey: "radius")
    if let c = s.shadowColor as? UIColor { coder.encode(c, forKey: "color") }
}
func _decode(_ s: NSShadow, _ coder: NSCoder) {
    s.shadowOffset = CGSize(width: coder.decodeDouble(forKey: "width"), height: coder.decodeDouble(forKey: "height")); s.shadowBlurRadius = CGFloat(coder.decodeDouble(forKey: "radius"))
    s.shadowColor = value(UIColor.self, "color", coder)
}
