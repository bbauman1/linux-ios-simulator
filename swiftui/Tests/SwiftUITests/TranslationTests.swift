@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

@MainActor @Suite struct TranslationTests {
    /// A bundle with an English and a French table.
    private static let bundle: Bundle = {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("Translations-\(UUID().uuidString).bundle")
        let tables = ["en": """
        "menu.easy" = "Easy";
        "%@ likes %@" = "%2$@ is liked by %1$@";
        "%lld%% of %lf" = "%lld%% from %.1lf";
        "bold.key" = "Hello **%@**!";
        """, "fr": "\"menu.easy\" = \"Facile\";"]
        for (language, text) in tables {
            let place = folder.appendingPathComponent(language + ".lproj")
            try! FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
            try! text.write(to: place.appendingPathComponent("Localizable.strings"), atomically: true, encoding: .utf8)
        }
        let plural: [String: Any] = ["%lld posts": ["NSStringLocalizedFormatKey": "%#@posts@ today", "posts": ["NSStringFormatSpecTypeKey": "NSStringPluralRuleType", "NSStringFormatValueTypeKey": "lld", "one": "%lld post", "other": "%lld posts"]]]
        try! PropertyListSerialization.data(fromPropertyList: plural, format: .xml, options: 0).write(to: folder.appendingPathComponent("en.lproj/Localizable.plurals"))
        return Bundle(path: folder.path)!
    }()
    private func text(_ key: LocalizedStringKey, _ change: (inout EnvironmentValues) -> Void = { _ in }) -> ResolvedText {
        var env = EnvironmentValues()
        change(&env)
        return Text(key, bundle: Self.bundle).resolve(in: env)
    }
    @Test func keysAreLookedUp() {
        #expect(text("menu.easy").string == "Easy")
        #expect(text("menu.hard").string == "menu.hard")
        #expect(text("menu.easy") { $0.locale = Locale(identifier: "fr_FR") }.string == "Facile")
        #expect(text("menu.easy") { $0.locale = Locale(identifier: "FR") }.string == "Facile")
        #expect(Text(verbatim: "menu.easy").resolve(in: EnvironmentValues()).string == "menu.easy")
        let name = "menu.easy"
        #expect(Text(name).resolve(in: EnvironmentValues()).string == "menu.easy")
    }
    @Test func argumentsGoWhereTheTranslationPutsThem() {
        #expect(text("\("Ann") likes \("Bob")").string == "Bob is liked by Ann")
        #expect(text("\(50)% of \(2.0)").string == "50% from 2.0")
        #expect(text("\(1234) things at 100%").string == "1,234 things at 100%")
        #expect(text("\(1.5, specifier: "%.2f") kg").string == "1.50 kg")
        let styled = text("\(Text("Ann").bold()) likes \("Bob")")
        #expect(styled.string == "Bob is liked by Ann" && styled.runs.last!.font.weight > styled.runs.first!.font.weight)
    }
    #if canImport(FoundationAdditions)
    @Test func pluralsFollowTheNumber() {
        #expect(text("\(1) posts").string == "1 post today")
        #expect(text("\(2000) posts").string == "2,000 posts today")
    }
    @Test func marksStyleTheText() {
        let hello = text("bold.key"), name = text("Hi *\("Ann_b")*, `x` and ~~y~~")
        #expect(hello.string == "Hello %@!")
        #expect(name.string == "Hi Ann_b, x and y" && name.runs.contains { $0.string == "Ann_b" && $0.font.isItalic } && name.runs.contains { $0.string == "y" && $0.strikethrough != nil })
        #expect(text("some_raw_key * 3").string == "some_raw_key * 3")
        #expect(text("See [the site](https://example.com).").runs.count == 3)
    }
    #endif
    @Test func attributedStringsKeepTheirLook() {
        var string = AttributedString("red and big")
        string[string.range(of: "red")!].foregroundColor = .red
        string[string.range(of: "big")!].font = .largeTitle
        let runs = Text(string).resolve(in: EnvironmentValues()).runs
        #expect(runs.map(\.string) == ["red", " and ", "big"] && runs[0].paint != runs[1].paint && runs[2].font.size == 34)
    }
}
