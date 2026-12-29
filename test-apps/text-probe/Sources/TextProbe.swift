// Shows text in many scripts and writes down how UIKit lays it out, so that our renderer can be compared with it.
// Launch arguments:
//   -page rtl|cjk|emoji|scripts|paragraphs   -part 1|2|... (what does not fit on one screen continues on the next part)
// With any page it also writes Documents/text-probe.json: sizes and line breaks of whole strings and lines. It never
// measures single letters of a system font. Only public API. One file, iOS 18 or later, meant for 393 x 852 points.
import UIKit

struct Sample { var name: String, text: String, size: CGFloat = 17, weight: UIFont.Weight = .regular, width: CGFloat = 353, lines = 0
    var align: NSTextAlignment = .natural, style: ((NSMutableParagraphStyle) -> Void)? = nil }

let arabic = "مرحبا بالعالم! هذا نص تجريبي يلتف على أكثر من سطر واحد ليظهر كيف تنكسر الأسطر."
let hebrew = "שלום עולם! זהו טקסט לדוגמה שנשבר ליותר משורה אחת כדי לראות איך השורות נשברות."
let japanese = "吾輩は猫である。名前はまだ無い。どこで生れたかとんと見当がつかぬ。「何でも薄暗いじめじめした所」で、ニャーニャー泣いていた事だけは記憶している。"
let chinese = "天地玄黄，宇宙洪荒。日月盈昃，辰宿列张。“寒来暑往”，秋收冬藏；闰余成岁，律吕调阳。"
let traditional = "天地玄黃，宇宙洪荒。日月盈昃，辰宿列張。「寒來暑往」，秋收冬藏；閏餘成歲，律呂調陽。"
let korean = "모든 인간은 태어날 때부터 자유로우며 그 존엄과 권리에 있어 동등하다. 인간은 천부적으로 이성과 양심을 부여받았다."
let english = "The quick brown fox jumps over the lazy dog, then rests in the warm afternoon sun until evening comes."

let pages: [(String, [Sample])] = [
    ("rtl", [
        Sample(name: "arabic", text: arabic), Sample(name: "hebrew", text: hebrew),
        Sample(name: "arabic bold", text: "مرحبا بالعالم", size: 28, weight: .bold), Sample(name: "hebrew bold", text: "שלום עולם", size: 28, weight: .bold),
        Sample(name: "arabic digits", text: "السعر 123.45 دولار (خصم 20%) و ١٢٣"),
        Sample(name: "arabic in english", text: "The word مرحبا بالعالم means hello world, and 42 is a number."),
        Sample(name: "english in hebrew", text: "אני משתמש ב-iPhone 16 Pro כל יום, וגם ב-Swift 6."),
        Sample(name: "arabic cut", text: arabic, width: 220, lines: 1), Sample(name: "hebrew cut", text: hebrew, width: 220, lines: 2),
        Sample(name: "arabic left", text: arabic, align: .left), Sample(name: "hebrew center", text: hebrew, align: .center),
        Sample(name: "english forced rtl", text: "Hello, world! (1)", style: { $0.baseWritingDirection = .rightToLeft }),
        Sample(name: "arabic justified", text: arabic, align: .justified),
        Sample(name: "harakat", text: "بِسْمِ ٱللَّٰهِ ٱلرَّحْمَٰنِ", size: 22), Sample(name: "persian urdu", text: "سلام دنیا، چطوری؟ پاکستان زندہ باد"),
    ]),
    ("cjk", [
        Sample(name: "japanese", text: japanese), Sample(name: "chinese", text: chinese), Sample(name: "traditional", text: traditional), Sample(name: "korean", text: korean),
        Sample(name: "japanese bold", text: "日本語の見出し", size: 28, weight: .bold), Sample(name: "chinese bold", text: "中文标题", size: 28, weight: .bold), Sample(name: "korean bold", text: "한국어 제목", size: 28, weight: .bold),
        Sample(name: "shared characters", text: "直骨角今令海画誤刃", size: 28),
        Sample(name: "mixed", text: "iPhone 16を購入する。价格¥5,999（含税）2026年12月29日"),
        Sample(name: "japanese cut", text: japanese, width: 220, lines: 1), Sample(name: "chinese cut", text: chinese, width: 220, lines: 2),
        Sample(name: "punctuation", text: "「（、。」）！？ー…——〜・：；", size: 20), Sample(name: "half width", text: "ﾊﾝｶｸ ＡＢＣ１２３", size: 20),
        Sample(name: "weights light", text: "日本語中文한국어", weight: .light), Sample(name: "weights medium", text: "日本語中文한국어", weight: .medium), Sample(name: "weights heavy", text: "日本語中文한국어", weight: .heavy),
    ]),
    ("emoji", [
        Sample(name: "faces", text: "😀😂🥰😎🤔😴🎉🔥👍❤️", size: 28), Sample(name: "joined", text: "👨‍👩‍👧‍👦👩🏽‍💻🧑‍🚀🏳️‍🌈❤️‍🔥", size: 28), Sample(name: "skin tones", text: "👋👋🏻👋🏼👋🏽👋🏾👋🏿", size: 28),
        Sample(name: "flags", text: "🇺🇸🇯🇵🇩🇪🇧🇷🇮🇳🇿🇦", size: 28), Sample(name: "keycaps", text: "1️⃣2️⃣#️⃣*️⃣", size: 28),
        Sample(name: "text style", text: "☺︎ ☺️ ❤︎ ❤️ ✈︎ ✈️ ☎︎ ☎️ ✓ ✔ ★ ☆ → ⌘ © ™", size: 22),
        Sample(name: "small", text: "Party 🎉 tonight", size: 13), Sample(name: "body", text: "Party 🎉 tonight"), Sample(name: "large", text: "Party 🎉 tonight", size: 34),
        Sample(name: "two lines", text: "First line of plain text here\nSecond 🎉 line 👨‍👩‍👧 with emoji\nThird line of plain text"),
        Sample(name: "wrapped", text: "🍎🍊🍋🍌🍉🍇🍓🍒🍑🥝🍍🥥🥭🍅🥑🍆🥔🥕🌽🌶", size: 28), Sample(name: "cut", text: "Family 👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦", width: 180, lines: 1),
    ]),
    ("scripts", [
        Sample(name: "hindi", text: "सभी मनुष्यों को गौरव और अधिकारों के मामले में जन्मजात स्वतन्त्रता और समानता प्राप्त है।"),
        Sample(name: "thai", text: "มนุษย์ทั้งหลายเกิดมามีอิสระและเสมอภาคกันในเกียรติศักดิ์และสิทธิ ต่างมีเหตุผลและมโนธรรม"),
        Sample(name: "russian", text: "Все люди рождаются свободными и равными в своём достоинстве и правах."), Sample(name: "greek", text: "Όλοι οι άνθρωποι γεννιούνται ελεύθεροι και ίσοι στην αξιοπρέπεια."),
        Sample(name: "vietnamese", text: "Tất cả mọi người sinh ra đều được tự do và bình đẳng về nhân phẩm."), Sample(name: "polish", text: "Zażółć gęślą jaźń; Příliš žluťoučký kůň"),
        Sample(name: "bengali", text: "সমস্ত মানুষ স্বাধীনভাবে সমান মর্যাদা নিয়ে জন্মগ্রহণ করে।"), Sample(name: "tamil", text: "மனிதப் பிறிவியினர் சகலரும் சுதந்திரமாகவே பிறக்கின்றனர்"),
        Sample(name: "georgian armenian", text: "ყველა ადამიანი Բոլոր մարդիկ"), Sample(name: "combining", text: "e\u{301} n\u{303} a\u{308} o\u{302}\u{301}", size: 22),
        Sample(name: "math", text: "∑ ∫ √2 ≈ 1.41 ≤ π × ½ ÷ ∞ ± x² H₂O"), Sample(name: "currency", text: "$ € £ ¥ ₹ ₩ ₽ ₪ ฿ ₿"), Sample(name: "arrows", text: "← ↑ → ↓ ↔ ⇒ ▲ ▼ ◀ ▶ ● ○ ■ □ ◆"),
    ]),
    ("paragraphs", [
        Sample(name: "first line indent", text: english, style: { $0.firstLineHeadIndent = 30 }), Sample(name: "hanging indent", text: english, style: { $0.headIndent = 30 }),
        Sample(name: "tail inset", text: english, style: { $0.tailIndent = -60 }), Sample(name: "tail from start", text: english, style: { $0.tailIndent = 250 }),
        Sample(name: "line spacing", text: english, style: { $0.lineSpacing = 8 }), Sample(name: "line height multiple", text: english, style: { $0.lineHeightMultiple = 1.5 }),
        Sample(name: "fixed line height", text: english, style: { $0.minimumLineHeight = 28; $0.maximumLineHeight = 28 }), Sample(name: "small line height", text: english, style: { $0.maximumLineHeight = 16 }),
        Sample(name: "paragraph spacing", text: "One\nTwo\nThree", style: { $0.paragraphSpacing = 10; $0.paragraphSpacingBefore = 4 }),
        Sample(name: "tabs", text: "Name\tPrice\tQty\nMug\t18.50\t2\nLamp\t164.00\t10", style: { $0.tabStops = [NSTextTab(textAlignment: .left, location: 100), NSTextTab(textAlignment: .right, location: 240)] }),
        Sample(name: "default tabs", text: "A\tB\tC"), Sample(name: "justified", text: english, align: .justified),
        Sample(name: "by character", text: english, width: 200, style: { $0.lineBreakMode = .byCharWrapping }), Sample(name: "long word", text: "Donaudampfschifffahrtsgesellschaftskapitän", width: 150),
        Sample(name: "hyphenated", text: "Extraordinarily complicated internationalization", width: 150, style: { $0.hyphenationFactor = 1 }),
    ]),
]

extension Sample {
    var attributed: NSAttributedString {
        let p = NSMutableParagraphStyle()
        p.alignment = align
        style?(p)
        return NSAttributedString(string: text, attributes: [.font: UIFont.systemFont(ofSize: size, weight: weight), .paragraphStyle: p, .foregroundColor: UIColor.black])
    }
    func label() -> UILabel {
        let l = UILabel()
        l.numberOfLines = lines
        l.attributedText = attributed
        if lines > 0 { l.lineBreakMode = .byTruncatingTail }
        l.backgroundColor = UIColor(white: 0.94, alpha: 1)
        return l
    }
}
func rounded(_ v: CGFloat) -> Double { (Double(v) * 1000).rounded() / 1000 }

func measure(_ s: Sample) -> [String: Any] {
    let label = s.label(), fit = label.sizeThatFits(CGSize(width: s.width, height: .greatestFiniteMagnitude))
    // TextKit's lines: where they break, how wide each is and where its baseline sits.
    let storage = NSTextStorage(attributedString: s.attributed), manager = NSLayoutManager(), box = NSTextContainer(size: CGSize(width: s.width, height: 100_000))
    box.lineFragmentPadding = 0
    box.maximumNumberOfLines = s.lines
    if s.lines > 0 { box.lineBreakMode = .byTruncatingTail }
    manager.usesFontLeading = false
    manager.addTextContainer(box); storage.addLayoutManager(manager)
    manager.ensureLayout(for: box)
    var lines: [[String: Any]] = []
    manager.enumerateLineFragments(forGlyphRange: manager.glyphRange(for: box)) { rect, used, _, range, _ in
        let c = manager.characterRange(forGlyphRange: range, actualGlyphRange: nil)
        lines.append(["start": c.location, "length": c.length, "x": rounded(used.minX), "y": rounded(rect.minY), "width": rounded(used.width), "height": rounded(rect.height),
                      "baseline": rounded(rect.minY + manager.location(forGlyphAt: range.location).y)])
    }
    var out: [String: Any] = ["name": s.name, "text": s.text, "size": Double(s.size), "weight": Double(s.weight.rawValue), "available": Double(s.width), "maxLines": s.lines,
                              "label": [rounded(fit.width), rounded(fit.height)], "lines": lines]
    // One line of the whole string, in points before rounding, at a few sizes.
    if !s.text.contains("\n"), s.style == nil {
        out["natural"] = [13, 17, 22, 34].map { size -> [Double] in
            let b = (s.text as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: size, weight: s.weight)])
            return [Double(size), rounded(b.width), rounded(b.height)]
        }
    }
    return out
}

final class ProbeController: UIViewController {
    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        let name = UserDefaults.standard.string(forKey: "page") ?? "rtl"
        let wanted = max(1, UserDefaults.standard.integer(forKey: "part"))
        var y: CGFloat = 60, part = 1, frames: [String: Any] = [:]
        for s in pages.first(where: { $0.0 == name })?.1 ?? [] {
            let l = s.label(), h = l.sizeThatFits(CGSize(width: s.width, height: .greatestFiniteMagnitude)).height
            if y + ceil(h) > 820 { y = 60; part += 1 }
            // The label is as wide as its space, so that alignment shows.
            l.frame = CGRect(x: 20, y: y, width: s.width, height: ceil(h))
            if part == wanted { view.addSubview(l) }
            frames[s.name] = [Double(part), 20, Double(y), Double(s.width), Double(ceil(h))]
            y += ceil(h) + 6
        }
        let all: [String: Any] = ["system": UIDevice.current.systemVersion, "languages": Locale.preferredLanguages, "pages": pages.map { ["page": $0.0, "samples": $0.1.map(measure)] as [String: Any] }]
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? JSONSerialization.data(withJSONObject: all, options: [.prettyPrinted, .sortedKeys]).write(to: dir.appendingPathComponent("text-probe.json"))
        try? JSONSerialization.data(withJSONObject: ["parts": part, "frames": frames], options: [.prettyPrinted, .sortedKeys]).write(to: dir.appendingPathComponent("page-\(name).json"))
    }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = ProbeController()
        window?.makeKeyAndVisible()
        return true
    }
}
