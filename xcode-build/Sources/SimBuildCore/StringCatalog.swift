import Foundation

/// Turns an `.xcstrings` file into the `.strings` and `.stringsdict` files that Foundation reads.
enum StringCatalog {
    /// Relative path, such as `en.lproj/Localizable.strings`, to contents.
    /// Without plurals, a string that has them gets its "other" form for every number. The rules go into a `.plurals` file, which
    /// has the contents of a `.stringsdict` but is not opened by Foundation.
    static func compile(_ path: String, plurals: Bool = true) throws -> [String: Data] {
        guard let data = FileManager.default.contents(atPath: path),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { throw SimBuildError("cannot read \(path)") }
        let table = path.lastPathComponent.deletingPathExtension
        let source = json["sourceLanguage"] as? String ?? "en"
        var plain: [String: [String: String]] = [:]
        var plural: [String: [String: Any]] = [:]
        for (key, value) in json["strings"] as? [String: [String: Any]] ?? [:] {
            let localizations = value["localizations"] as? [String: [String: Any]] ?? [:]
            // The key is the text in the source language until someone writes something else.
            // Not in InfoPlist, whose keys are names: without a translation the value in Info.plist counts.
            if localizations[source] == nil, table != "InfoPlist" { plain[source, default: [:]][key] = key }
            for (language, entry) in localizations {
                if let dictionary = pluralEntry(key, entry) {
                    plural[language, default: [:]][key] = dictionary
                    if !plurals { plain[language, default: [:]][key] = otherForm(dictionary) }
                }
                // Left empty, the source language's text is the key too.
                else if let text = text(entry) { plain[language, default: [:]][key] = text.isEmpty && language == source ? key : text }
            }
        }
        var result: [String: Data] = [:]
        for (language, strings) in plain {
            result["\(language).lproj/\(table).strings"] = try PropertyListSerialization.data(
                fromPropertyList: strings, format: .xml, options: 0)
        }
        for (language, strings) in plural {
            result["\(language).lproj/\(table).\(plurals ? "stringsdict" : "plurals")"] = try PropertyListSerialization.data(
                fromPropertyList: strings, format: .xml, options: 0)
        }
        return result
    }

    private static func otherForm(_ entry: [String: Any]) -> String {
        var result = entry["NSStringLocalizedFormatKey"] as? String ?? ""
        for (name, value) in entry {
            guard let rule = value as? [String: Any], let other = rule["other"] as? String else { continue }
            result = result.replacingOccurrences(of: "%([0-9]+\\$)?#@\(name)@", with: NSRegularExpression.escapedTemplate(for: other),
                                                 options: .regularExpression)
        }
        return result
    }

    /// The names of values are for the generated Swift code only: "%1$(count)lld" becomes "%1$lld".
    private static func unit(_ entry: [String: Any]) -> String? { written(entry)?.replacing(StringSymbols.placeholder) { $0.2 == nil ? String($0.0) : $0.0.replacingOccurrences(of: "(\($0.2!))", with: "") } }
    private static func written(_ entry: [String: Any]) -> String? { (entry["stringUnit"] as? [String: Any])?["value"] as? String }
    /// The text as it was typed, or one of its forms.
    static func sample(_ entry: [String: Any]) -> String? {
        if let text = written(entry) { return text }
        let variations = entry["variations"] as? [String: [String: [String: Any]]] ?? [:]
        return (variations["plural"]?["other"] ?? variations["device"]?["iphone"] ?? variations["device"]?["other"]).flatMap(sample)
    }

    /// Plain text, taking the iPhone's version of anything that varies by device.
    static func text(_ entry: [String: Any]) -> String? {
        if let text = unit(entry) { return text }
        let devices = (entry["variations"] as? [String: Any])?["device"] as? [String: [String: Any]] ?? [:]
        return (devices["iphone"] ?? devices["other"]).flatMap(text)
    }

    private static func pluralEntry(_ key: String, _ entry: [String: Any]) -> [String: Any]? {
        if let device = (entry["variations"] as? [String: Any])?["device"] as? [String: [String: Any]],
           let phone = device["iphone"] ?? device["other"] { return pluralEntry(key, phone) }
        let substitutions = entry["substitutions"] as? [String: [String: Any]] ?? [:]
        if !substitutions.isEmpty, let format = unit(entry) {
            var result: [String: Any] = ["NSStringLocalizedFormatKey": format]
            for (name, substitution) in substitutions {
                let specifier = substitution["formatSpecifier"] as? String ?? "lld"
                let position = substitution["argNum"] as? Int
                guard let forms = forms(substitution) else { continue }
                let argument = position.map { "%\($0)$\(specifier)" } ?? "%\(specifier)"
                result[name] = rule(forms.mapValues { $0.replacingOccurrences(of: "%arg", with: argument) }, specifier)
                if let position, let current = result["NSStringLocalizedFormatKey"] as? String {
                    result["NSStringLocalizedFormatKey"] = current.replacingOccurrences(of: "%#@\(name)@", with: "%\(position)$#@\(name)@")
                }
            }
            return result
        }
        guard let forms = forms(entry) else { return nil }
        let specifier = firstSpecifier(forms["other"] ?? "") ?? firstSpecifier(key) ?? "lld"
        return ["NSStringLocalizedFormatKey": "%#@value@", "value": rule(forms, specifier)]
    }

    private static func forms(_ entry: [String: Any]) -> [String: String]? {
        guard let plural = (entry["variations"] as? [String: Any])?["plural"] as? [String: [String: Any]] else { return nil }
        return plural.compactMapValues(unit)
    }

    private static func rule(_ forms: [String: String], _ specifier: String) -> [String: Any] {
        var result: [String: Any] = forms
        result["NSStringFormatSpecTypeKey"] = "NSStringPluralRuleType"
        result["NSStringFormatValueTypeKey"] = specifier
        return result
    }

    /// `lld` in `%lld items` or `%1$lld items`.
    static func firstSpecifier(_ text: String) -> String? {
        var characters = Array(text)[...]
        while let percent = characters.firstIndex(of: "%") {
            characters = characters[(percent + 1)...]
            if characters.first == "%" { characters = characters.dropFirst(); continue }
            let digits = characters.prefix { $0.isNumber || $0 == "$" }
            var rest = characters.dropFirst(digits.count)
            var specifier = ""
            while let next = rest.popFirst() {
                specifier.append(next)
                if "diuoxXfFeEgGaAcsp@".contains(next) { return specifier }
                if !"hlqLztj".contains(next) { break }
            }
        }
        return nil
    }
}
