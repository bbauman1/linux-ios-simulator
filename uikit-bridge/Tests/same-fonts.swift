import CoreText
import UIKit

// UIFont and CTFont are one class at Apple, so Swift takes one for the other without a cast.
extension CTFont { func grown() -> CTFont { CTFontCreateCopyWithAttributes(self, CTFontGetSize(self) * 2, nil, nil) } }
@main struct Test {
    @MainActor static func main() {
        var failures = 0
        func check(_ name: String, _ ok: Bool, _ detail: Any = "") { if !ok { failures += 1; print("FAILED \(name) \(detail)") } }
        let font = UIFont.systemFont(ofSize: 10), text: CTFont = font, back: UIFont = text
        check("a CTFont from a UIFont", CTFontGetSize(text) == 10 && back.pointSize == 10)
        let label = UILabel(); label.font = text.grown(); check("assigned", label.font.pointSize == 20, label.font as Any)
        label.font = .systemFont(ofSize: 7); check("a font that needs its type", label.font.pointSize == 7)
        label.font = font; check("its own kind", label.font === font || label.font == font)
        var words = AttributedString("a"); words.uiKit.font = text.grown(); check("in a text", words.uiKit.font?.pointSize == 20)
        print(failures == 0 ? "same fonts: passed" : "same fonts: \(failures) failed"); exit(failures == 0 ? 0 : 1)
    }
}
