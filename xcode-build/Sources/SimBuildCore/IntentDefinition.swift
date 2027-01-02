import Foundation

/// An `.intentdefinition` file: the intents that an app adds to Siri, Shortcuts and older widgets. Xcode writes Swift classes for
/// them, which the app's own code uses, so they are written here too. The file is a property list.
struct IntentDefinition {
    /// A parameter of an intent, a value of its response or a property of a type
    struct Value {
        var name: String, type: String, object: String?, enumeration: String?, isList: Bool
        var fallback: Any?, resolves = false, offers = false, searches = false, reasons: [String] = []
    }
    struct Intent { var name: String, parameters: [Value], codes: [(name: String, values: [Value])], answers: [Value] }
    var intents: [Intent] = [], types: [(name: String, properties: [Value])] = [], enumerations: [(name: String, values: [(name: String, number: Int)])] = []

    init(_ path: String) throws { try self.init(data: Data(contentsOf: URL(fileURLWithPath: path)), name: path.lastPathComponent) }
    init(data: Data, name: String) throws {
        guard let root = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { throw SimBuildError("\(name) is not a property list") }
        func rows(_ table: [String: Any]?, _ key: String) -> [[String: Any]] { table?[key] as? [[String: Any]] ?? [] }
        func text(_ table: [String: Any], _ key: String) -> String? { (table[key] as? String).flatMap { $0.isEmpty ? nil : $0 } }
        func flag(_ table: [String: Any], _ key: String) -> Bool { (table[key] as? NSNumber)?.boolValue ?? (table[key] as? Bool) ?? false }
        /// The same keys with another beginning stand for all three kinds of value.
        func value(_ table: [String: Any], _ start: String) -> Value? {
            guard let name = text(table, start + "Name") else { return nil }
            var v = Value(name: name, type: text(table, start + "Type") ?? "String", object: text(table, start + "ObjectType"), enumeration: text(table, start + "EnumType"), isList: flag(table, start + "SupportsMultipleValues"))
            v.fallback = (table[start + "Metadata"] as? [String: Any])?[start + "MetadataDefaultValue"]
            (v.resolves, v.offers, v.searches) = (flag(table, start + "SupportsResolution"), flag(table, start + "SupportsDynamicEnumeration"), flag(table, start + "SupportsSearch"))
            v.reasons = rows(table, start + "UnsupportedReasons").compactMap { text($0, start + "UnsupportedReasonCode") }
            return v
        }
        for one in rows(root, "INIntents") {
            // Apple's own intents can be in the file too, with settings only.
            guard let name = text(one, "INIntentName"), text(one, "INIntentType") != "System" else { continue }
            let response = one["INIntentResponse"] as? [String: Any], answers = rows(response, "INIntentResponseParameters").compactMap { value($0, "INIntentResponseParameter") }
            let codes = rows(response, "INIntentResponseCodes").compactMap { code -> (name: String, values: [Value])? in
                guard let name = text(code, "INIntentResponseCodeName") else { return nil }
                // The values that the spoken answer names
                let words = [text(code, "INIntentResponseCodeFormatString"), text(code, "INIntentResponseCodeConciseFormatString")].compactMap { $0 }.joined(separator: " ")
                return (name, answers.filter { words.contains("${\($0.name)}") || words.contains("${\($0.name).") })
            }
            intents.append(Intent(name: name, parameters: rows(one, "INIntentParameters").compactMap { value($0, "INIntentParameter") }, codes: codes, answers: answers))
        }
        for one in rows(root, "INTypes") {
            guard let name = text(one, "INTypeName") else { continue }
            types.append((name, rows(one, "INTypeProperties").filter { !flag($0, "INTypePropertyDefault") }.compactMap { value($0, "INTypeProperty") }))
        }
        for one in rows(root, "INEnums") {
            guard let name = text(one, "INEnumName") else { continue }
            enumerations.append((name, rows(one, "INEnumValues").compactMap { v in text(v, "INEnumValueName").map { (Self.choice($0), (v["INEnumValueIndex"] as? NSNumber)?.intValue ?? v["INEnumValueIndex"] as? Int ?? 0) } }))
        }
    }

    /// Swift's name of a choice: Xcode makes the first letter small, `CET4` becomes `cET4`.
    private static func choice(_ name: String) -> String { name.prefix(1).lowercased() + name.dropFirst() }

    // MARK: Swift

    /// The Swift type, its class where only objects fit, and the class of Siri's answer about it
    private static let kinds: [String: (type: String, object: String, result: String)] = {
        var all: [String: (String, String, String)] = [
            "String": ("String", "NSString", "INStringResolutionResult"), "URL": ("URL", "NSURL", "INURLResolutionResult"), "SpeakableString": ("INSpeakableString", "INSpeakableString", "INSpeakableStringResolutionResult"),
            "Integer": ("NSNumber", "NSNumber", "INIntegerResolutionResult"), "Long": ("NSNumber", "NSNumber", "INIntegerResolutionResult"), "Boolean": ("NSNumber", "NSNumber", "INBooleanResolutionResult"),
            "Decimal": ("NSNumber", "NSNumber", "INDoubleResolutionResult"), "Double": ("NSNumber", "NSNumber", "INDoubleResolutionResult"), "TimeInterval": ("NSNumber", "NSNumber", "INTimeIntervalResolutionResult"),
            "DateComponents": ("DateComponents", "NSDateComponents", "INDateComponentsResolutionResult"), "Placemark": ("CLPlacemark", "CLPlacemark", "INPlacemarkResolutionResult"),
        ]
        for name in ["Date", "Time"] { all[name] = all["DateComponents"] }
        all["Location"] = all["Placemark"]
        for name in ["DateComponentsRange", "Person", "CurrencyAmount", "PaymentMethod", "File", "MediaItem"] { all[name] = ("IN" + name, "IN" + name, "IN\(name)ResolutionResult") }
        for name in ["Temperature", "Length", "Mass", "Speed", "Volume", "Energy"] { all[name] = ("Measurement<Unit\(name)>", "NSMeasurement", "IN\(name)ResolutionResult") }
        all["Distance"] = all["Length"]; all["Weight"] = all["Mass"]
        return all
    }()
    private func kind(_ v: Value) -> (type: String, object: String, result: String) {
        if let e = v.enumeration { return (v.isList ? "NSNumber" : e, "NSNumber", e + "ResolutionResult") }
        if let o = v.object, types.contains(where: { $0.name == o }) || Self.kinds[o] == nil { return (o, o, o + "ResolutionResult") }
        return Self.kinds[v.object ?? v.type] ?? ("NSObject", "NSObject", "INIntentResolutionResult")
    }
    private func plain(_ v: Value) -> String { v.isList ? "[\(kind(v).type)]" : kind(v).type }
    private func isChoice(_ v: Value) -> Bool { v.enumeration != nil && !v.isList }
    private func upper(_ name: String) -> String { name.prefix(1).uppercased() + name.dropFirst() }

    private func property(_ v: Value) -> String {
        let key = swiftLiteral(v.name)
        return isChoice(v)
            ? "    public var `\(v.name)`: \(plain(v)) { get { _kept(\(key)) ?? \(plain(v))(rawValue: 0)! } set { _keep(newValue, \(key)) } }\n"
            : "    public var `\(v.name)`: \(plain(v))? { get { _kept(\(key)) } set { _keep(newValue, \(key)) } }\n"
    }
    /// What the file says a parameter starts with
    private func start(_ v: Value) -> String? {
        guard !v.isList, let given = v.fallback else { return nil }
        if let e = v.enumeration { return (given as? String).flatMap { given in let name = Self.choice(given); return enumerations.first { $0.name == e }?.values.contains { $0.name == name } == true ? ".`\(name)`" : nil } }
        switch (v.type, given) {
        case ("String", let text as String): return swiftLiteral(text).replacingOccurrences(of: "\n", with: "\\n")
        case ("Boolean", let on as NSNumber): return "NSNumber(value: \(on.boolValue))"
        case ("Integer", let n as NSNumber): return "NSNumber(value: \(n.intValue))"
        case ("Decimal", let n as NSNumber): return "NSNumber(value: \(n.doubleValue))"
        default: return nil
        }
    }
    /// One method in both of its forms, and what an app that leaves it out, or writes only one form, gets instead. Without `rest`, the forms stand in for each other.
    private func method(_ name: String, _ intent: String, extra: String = "", label: String, returns: String, throwing: Bool = false, isOptional: Bool = false, rest: String?) -> (needed: String, given: String) {
        let first = label == "with" ? "for" : "intent", more = extra.isEmpty ? "" : ", \(extra): String?", pass = extra.isEmpty ? "" : ", \(extra): \(extra)"
        let callback = throwing ? "(\(returns)?, (any Error)?) -> Void" : "(\(returns)) -> Void"
        let old = "func \(name)(\(first == "for" ? "for intent" : "intent"): \(intent)\(more), \(label == "with" ? "with " : "")completion: @escaping \(callback))"
        let new = "func \(name)(\(first == "for" ? "for intent" : "intent"): \(intent)\(more)) async \(throwing ? "throws " : "")-> \(returns)"
        let ask = "all.value.0.\(name)(\(first): all.value.1\(pass))"
        let run = throwing ? "do { let answer = try await \(ask); done.value(answer, nil) } catch { done.value(nil, error) }" : "let answer: \(returns) = await \(ask); done.value(answer)"
        let turn = throwing
            ? "try await withCheckedThrowingContinuation { (done: CheckedContinuation<_INBox<\(returns)>, any Error>) in \(name)(\(first): intent\(pass), \(label): { answer, error in if let answer { done.resume(returning: _INBox(answer)) } else { done.resume(throwing: error ?? CancellationError()) } }) }.value"
            : "await withCheckedContinuation { (done: CheckedContinuation<_INBox<\(returns)>, Never>) in \(name)(\(first): intent\(pass), \(label): { done.resume(returning: _INBox($0)) }) }.value"
        return ("    \(old)\n    \(new)\n", """
                public \(old) {
                    let done = _INBox(completion), all = _INBox((self, intent)); Task { \(run) }
                }
                public \(new) { \(rest ?? turn) }

            """)
    }

    private func source(_ i: Intent) -> String {
        let intent = i.name + "Intent", response = intent + "Response", code = response + "Code"
        var needed = "", given = "", results = ""
        func add(_ one: (needed: String, given: String)) { needed += one.needed; given += one.given }
        for p in i.parameters {
            let big = upper(p.name)
            if p.resolves {
                var result = kind(p).result
                if !p.reasons.isEmpty {
                    let own = i.name + big, reasons = own + "UnsupportedReason"
                    results += """
                        public enum \(reasons): Int, Sendable {
                        \(p.reasons.enumerated().map { "    case `\($1)` = \($0 + 1)\n" }.joined())}
                        public class \(own)ResolutionResult: \(result), @unchecked Sendable {
                            public class func unsupported(forReason reason: \(reasons)) -> Self { _unsupported(reason) }
                        }

                        """
                    result = own + "ResolutionResult"
                }
                add(method("resolve" + big, intent, label: "with", returns: p.isList ? "[\(result)]" : result, rest: nil))
            }
            if p.offers {
                add(method("provide\(big)OptionsCollection", intent, extra: p.searches ? "searchTerm" : "", label: "with", returns: "INObjectCollection<\(kind(p).object)>", throwing: true, rest: "INObjectCollection(items: [])"))
                add(method("provide\(big)Options", intent, label: "with", returns: "[\(kind(p).type)]", throwing: true, rest: "[]"))
                let type = plain(p) + (isChoice(p) ? "" : "?")
                needed += "    func default\(big)(for intent: \(intent)) -> \(type)\n"
                given += "    public func default\(big)(for intent: \(intent)) -> \(type) { \(isChoice(p) ? "\(type)(rawValue: 0)!" : "nil") }\n"
            }
        }
        add(method("confirm", intent, label: "completion", returns: response, rest: "\(response)(code: .ready, userActivity: nil)"))
        add(method("handle", intent, label: "completion", returns: response, rest: nil))

        let standard = ["unspecified", "ready", "continueInApp", "inProgress", "success", "failure", "failureRequiringAppLaunch"], own = i.codes.filter { !standard.contains($0.name) }
        let starts = i.parameters.compactMap { p in start(p).map { "        new.`\(p.name)` = \($0)\n" } }.joined()
        let makers = i.codes.filter { !$0.values.isEmpty }.map { c in
            """
                public static func `\(c.name)`(\(c.values.map { "`\($0.name)`: \(plain($0))" }.joined(separator: ", "))) -> \(response) {
                    let new = \(response)(code: .`\(c.name)`, userActivity: nil)
            \(c.values.map { "        new.`\($0.name)` = `\($0.name)`\n" }.joined())        return new
                }

            """
        }.joined()
        return """
        public class \(intent): INIntent, @unchecked Sendable {
        \(i.parameters.map(property).joined())\(starts.isEmpty ? "" : "    public override class func _simDefaults() -> Self {\n        let new = self.init()\n\(starts)        return new\n    }\n")}
        public protocol \(intent)Handling: NSObjectProtocol {
        \(needed)}
        extension \(intent)Handling {
        \(given)}
        public enum \(code): Int, Sendable {
            case \(standard.map { "`\($0)`" }.joined(separator: ", "))
        \(own.enumerated().map { "    case `\($1.name)` = \($0 + 100)\n" }.joined())}
        public class \(response): INIntentResponse, @unchecked Sendable {
        \(i.answers.filter { $0.name != "code" }.map(property).joined())    public fileprivate(set) var code: \(code) { get { _kept("code") ?? .unspecified } set { _keep(newValue, "code") } }
            public convenience init(code: \(code), userActivity: NSUserActivity?) { self.init(); self.code = code; self.userActivity = userActivity }
        \(makers)}
        \(results)

        """
    }

    func swiftSource(name: String) -> String {
        var out = "// Generated by simbuild from \(name), as Xcode does.\nimport Foundation\n#if canImport(FoundationAdditions)\nimport FoundationAdditions\n#endif\nimport CoreLocation\nimport Intents\n\n"
        for e in enumerations {
            // Two names for one number don't compile.
            var seen: Set<Int> = []
            out += """
            public enum \(e.name): Int, Sendable {
            \(e.values.filter { seen.insert($0.number).inserted }.map { "    case `\($0.name)` = \($0.number)\n" }.joined())\(seen.contains(0) ? "" : "    case `unknown` = 0\n")}
            public class \(e.name)ResolutionResult: INEnumResolutionResult, @unchecked Sendable {
                public class func success(with resolvedValue: \(e.name)) -> Self { _success(resolvedValue) }
                public class func confirmationRequired(with valueToConfirm: \(e.name)) -> Self { _confirm(valueToConfirm) }
            }

            """
        }
        for t in types {
            out += """
            public class \(t.name): INObject, @unchecked Sendable {
            \(t.properties.map(property).joined())}
            public class \(t.name)ResolutionResult: INObjectResolutionResult, @unchecked Sendable {
                public class func success(with resolvedObject: \(t.name)) -> Self { _success(resolvedObject) }
                public class func disambiguation(with objectsToDisambiguate: [\(t.name)]) -> Self { _choose(objectsToDisambiguate) }
                public class func confirmationRequired(with objectToConfirm: \(t.name)?) -> Self { _confirm(objectToConfirm) }
            }

            """
        }
        return out + intents.map(source).joined()
    }
}
