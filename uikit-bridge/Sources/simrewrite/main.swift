import Foundation
import SwiftParser
import SwiftSyntax
// Rewrites copies of an app's sources so that stock Swift, which has no Objective-C interop on Linux, can compile them for the
// UIKit in this folder. Lines and columns stay where they are, so compiler messages still point at the right place.
//
// usage: simrewrite --selectors <selectors.json> --output <folder> [--module <name>] [--sources <file with one path per line>]
//                   [--map <file>] [<file.swift>...]     (one module at a time)
// --map gets a JSON object from each changed source to its copy. See "Source rewriter" in xcode-build/README.md.
//
//  - removes @objc, @IBAction, @IBOutlet, dynamic and the like
//  - turns #selector(...) into Selector("...") and #keyPath(...) into a string
//  - adds, after the last line of a file, the table with which UIKit finds each class's methods

struct Function { var name: String; var selector: String; var labels: [String]; var returnsValue: Bool; var isStatic: Bool }
struct TypeInfo { var isClass = false, isGeneric = false; var names: Set<String> = []; var actions: [Function] = []; var outlets: [String] = []; var inherits = false }

let removed: Set<String> = ["objc", "objcMembers", "nonobjc", "IBAction", "IBOutlet", "IBInspectable", "IBDesignable", "IBSegueAction", "GKInspectable"]

let uikitNames: Set<String> = ["NSParagraphStyle", "NSMutableParagraphStyle", "NSTextAttachment", "NSUnderlineStyle", "NSLayoutConstraint", "NSTextAlignment", "NSLineBreakMode", "NSShadow",
  "keyboardType", "textContentType"]  // modifiers with types of UIKit

func capitalized(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }
/// The name that Swift gives a method in Objective-C.
func objcName(_ base: String, _ labels: [String]) -> String {
    guard let first = labels.first else { return base }
    let head: String
    if first == "_" { head = base } else {
        let prepositions = ["above", "after", "along", "alongside", "as", "at", "before", "below", "by", "following", "for", "from", "given", "in", "including", "inside", "into", "matching", "of", "on", "passing", "preceding", "since", "to", "until", "using", "via", "when", "with", "within"]
        let word = first.prefix { $0.isLowercase }
        let hasPreposition = prepositions.contains(String(word)) || prepositions.contains { base.hasSuffix(capitalized($0)) }
        head = base + (hasPreposition ? "" : "With") + capitalized(first)
    }
    return head + ":" + labels.dropFirst().map { ($0 == "_" ? "" : $0) + ":" }.joined()
}
func argument(of list: AttributeListSyntax, _ name: String) -> String? {
    for case .attribute(let a) in list where a.attributeName.trimmedDescription == name { return a.arguments?.trimmedDescription ?? "" }
    return nil
}
func labels(_ p: FunctionParameterClauseSyntax) -> [String] { p.parameters.map { $0.firstName.text } }
func swiftName(_ base: String, _ labels: [String]) -> String { base + "(" + labels.map { $0 + ":" }.joined() + ")" }

/// First pass: what every type in the module declares.
final class Collector: SyntaxVisitor {
    var types: [String: TypeInfo] = [:]
    var declared: Set<String> = []  // without those that are only extended
    var path: [String] = []
    var objcMembers: [Bool] = []
    private func enter(_ name: String, _ attributes: AttributeListSyntax, isClass: Bool = false, isExtension: Bool = false, generic: Bool = false, inherits: Bool = false) -> SyntaxVisitorContinueKind {
        path.append(name)
        objcMembers.append(argument(of: attributes, "objc") != nil && isExtension || argument(of: attributes, "objcMembers") != nil)
        let key = path.joined(separator: ".")
        if !isExtension { declared.insert(key) }
        if isClass { types[key, default: TypeInfo()].isClass = true }
        if generic { types[key, default: TypeInfo()].isGeneric = true }
        if inherits && isClass { types[key, default: TypeInfo()].inherits = true }
        return .visitChildren
    }
    private func leave() { path.removeLast(); objcMembers.removeLast() }
    override func visit(_ n: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        enter(n.name.text, n.attributes, isClass: true, generic: n.genericParameterClause != nil, inherits: n.inheritanceClause != nil)
    }
    override func visitPost(_ n: ClassDeclSyntax) { leave() }
    override func visit(_ n: StructDeclSyntax) -> SyntaxVisitorContinueKind { enter(n.name.text, n.attributes, generic: n.genericParameterClause != nil) }
    override func visitPost(_ n: StructDeclSyntax) { leave() }
    override func visit(_ n: EnumDeclSyntax) -> SyntaxVisitorContinueKind { enter(n.name.text, n.attributes) }
    override func visitPost(_ n: EnumDeclSyntax) { leave() }
    override func visit(_ n: ActorDeclSyntax) -> SyntaxVisitorContinueKind { enter(n.name.text, n.attributes) }
    override func visitPost(_ n: ActorDeclSyntax) { leave() }
    override func visit(_ n: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind { enter(n.extendedType.trimmedDescription, n.attributes, isExtension: true) }
    override func visitPost(_ n: ExtensionDeclSyntax) { leave() }
    override func visit(_ n: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind { declared.insert(n.name.text); return .skipChildren }
    override func visit(_ n: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind { if path.isEmpty { declared.insert(n.name.text) }; return .skipChildren }
    override func visit(_ n: CodeBlockSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
    override func visit(_ n: AccessorBlockSyntax) -> SyntaxVisitorContinueKind { .skipChildren }

    private func isObjC(_ a: AttributeListSyntax) -> Bool { argument(of: a, "objc") != nil || argument(of: a, "IBAction") != nil || argument(of: a, "IBSegueAction") != nil || (objcMembers.last ?? false) }
    override func visit(_ n: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        guard !path.isEmpty else { return .skipChildren }
        let key = path.joined(separator: "."), l = labels(n.signature.parameterClause), base = n.name.text.trimmingCharacters(in: ["`"])
        types[key, default: TypeInfo()].names.insert(swiftName(base, l))
        if isObjC(n.attributes), argument(of: n.attributes, "nonobjc") == nil, argument(of: n.attributes, "NSManaged") == nil, n.signature.effectSpecifiers?.asyncSpecifier == nil, n.genericParameterClause == nil,
           !n.signature.parameterClause.parameters.contains(where: { $0.type.trimmedDescription.hasPrefix("inout") || $0.type.trimmedDescription.contains("->") }) {
            let given = argument(of: n.attributes, "objc") ?? ""
            let r = n.signature.returnClause?.type.trimmedDescription ?? "Void"
            types[key]!.actions.append(Function(name: base, selector: given.isEmpty ? objcName(base, l) : given, labels: l, returnsValue: r != "Void" && r != "()",
                                                isStatic: n.modifiers.contains { ["static", "class"].contains($0.name.text) }))
        }
        return .skipChildren
    }
    override func visit(_ n: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        guard !path.isEmpty else { return .skipChildren }
        let key = path.joined(separator: ".")
        for b in n.bindings {
            guard let id = b.pattern.as(IdentifierPatternSyntax.self)?.identifier.text else { continue }
            types[key, default: TypeInfo()].names.insert(id)
            if argument(of: n.attributes, "IBOutlet") != nil || argument(of: n.attributes, "IBInspectable") != nil { types[key]!.outlets.append(id) }
        }
        return .skipChildren
    }
    override func visit(_ n: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
        if !path.isEmpty { types[path.joined(separator: "."), default: TypeInfo()].names.insert(swiftName("init", labels(n.signature.parameterClause))) }
        return .skipChildren
    }
}

/// Second pass: the edits to one file.
final class Rewriter: SyntaxVisitor {
    var edits: [(Range<Int>, String)] = []
    var path: [String] = []
    let module: [String: TypeInfo], framework: [String: [String: String]]
    var uses = false
    let declared: Set<String>
    init(_ module: [String: TypeInfo], _ declared: Set<String>, _ framework: [String: [String: String]]) { self.module = module; self.declared = declared; self.framework = framework; super.init(viewMode: .sourceAccurate) }

    private func range(_ n: some SyntaxProtocol) -> Range<Int> { n.positionAfterSkippingLeadingTrivia.utf8Offset..<n.endPositionBeforeTrailingTrivia.utf8Offset }
    private func blank(_ n: some SyntaxProtocol) { edits.append((range(n), "")) }

    override func visit(_ n: AttributeSyntax) -> SyntaxVisitorContinueKind {
        let name = n.attributeName.trimmedDescription
        if removed.contains(name) { blank(n); return .skipChildren }
        // Macros of the CoreData module in frameworks/. One macro can't serve both properties and functions.
        if name == "NSManaged" { edits.append((range(n), n.parent?.parent?.is(FunctionDeclSyntax.self) == true ? "@_NSManagedFunction" : "@_NSManaged")) }
        if name == "UIApplicationMain" { edits.append((range(n), "@main")) }
        return .visitChildren
    }
    override func visit(_ n: DeclModifierSyntax) -> SyntaxVisitorContinueKind {
        if n.name.text == "dynamic" { blank(n) }
        // Managed object classes are made by their entity's name, which needs an initializer that every subclass has
        if n.name.text == "override", let i = n.parent?.parent?.as(InitializerDeclSyntax.self), labels(i.signature.parameterClause) == ["entity", "insertInto"] { edits.append((range(n), "required")) }
        // The table at the end of the file has to name the class
        if n.name.text == "private", n.detail == nil, !path.isEmpty, let c = n.parent?.parent?.as(ClassDeclSyntax.self), path.last != c.name.text || path.count > 1 { edits.append((range(n), "fileprivate")) }
        return .visitChildren
    }
    override func visit(_ n: ClassDeclSyntax) -> SyntaxVisitorContinueKind { path.append(n.name.text); return .visitChildren }
    override func visitPost(_ n: ClassDeclSyntax) { path.removeLast() }
    override func visit(_ n: StructDeclSyntax) -> SyntaxVisitorContinueKind { path.append(n.name.text); return .visitChildren }
    override func visitPost(_ n: StructDeclSyntax) { path.removeLast() }
    override func visit(_ n: EnumDeclSyntax) -> SyntaxVisitorContinueKind { path.append(n.name.text); return .visitChildren }
    override func visitPost(_ n: EnumDeclSyntax) { path.removeLast() }
    override func visit(_ n: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind { path.append(n.extendedType.trimmedDescription); return .visitChildren }
    override func visitPost(_ n: ExtensionDeclSyntax) { path.removeLast() }

    // UIKit is one module here, without Apple's parts such as UIKit.UIApplication
    override func visit(_ n: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
        let names = n.path.map(\.name.text)
        imports.insert(names[0])
        if names[0] == "SwiftUI" { access = (n.attributes.map(\.trimmedDescription).filter { $0 == "@_exported" } + n.modifiers.map(\.trimmedDescription)).map { $0 + " " }.joined() }
        if names[0] == "UIKit", names.count > 1, n.importKindSpecifier == nil { edits.append((range(n.path), "UIKit")) }
        return .visitChildren
    }
    override func visit(_ n: MacroExpansionExprSyntax) -> SyntaxVisitorContinueKind {
        if n.macroName.text == "Preview" { blank(n); return .skipChildren }
        return macro(n.macroName.text, n.arguments, n)
    }
    // Linux has no bridging that turns values into NSCopying. See _asNSCopying in the UIKit module.
    override func visit(_ n: SequenceExprSyntax) -> SyntaxVisitorContinueKind {
        let e = Array(n.elements)
        for i in e.indices.dropFirst().dropLast() {
            // UIFont and CTFont are one class at Apple
            if let cast = e[i].as(UnresolvedAsExprSyntax.self), cast.questionOrExclamationMark == nil, e[i + 1].trimmedDescription == "CTFont" {
                edits.append((range(e[i - 1]).upperBound..<range(e[i + 1]).upperBound, "._ctFont")); continue
            }
            guard let cast = e[i].as(UnresolvedAsExprSyntax.self), cast.questionOrExclamationMark == nil, ["NSCopying", "any NSCopying"].contains(e[i + 1].trimmedDescription) else { continue }
            edits.append((range(e[i - 1]).upperBound..<range(e[i + 1]).upperBound, "._asNSCopying"))
        }
        return .visitChildren
    }
    // A stand-in until the app starts a real one, and not valid, which apps ask. Linux's Timer doesn't have this initializer, and it can't be added from outside.
    override func visit(_ n: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        if ["Timer", "Foundation.Timer"].contains(n.calledExpression.trimmedDescription), n.arguments.isEmpty, n.trailingClosure == nil { edits.append((range(n), "{ let t = Foundation.Timer(timeInterval: 0, repeats: false) { _ in }; t.invalidate(); return t }()")) }
        // An error without anything, common in previews and examples. Linux's has no such initializer.
        if n.calledExpression.trimmedDescription == "NSError", n.arguments.isEmpty, n.trailingClosure == nil { edits.append((range(n), "NSError(domain: \"\", code: 0)")) }
        // The methods of URLSession's delegates are optional on Apple's platforms. On Linux they all exist.
        if let c = n.calledExpression.as(OptionalChainingExprSyntax.self), let m = c.expression.as(MemberAccessExprSyntax.self), m.declName.baseName.text == "urlSession", m.base != nil {
            edits.append((range(c.questionMark), ""))
        }
        return .visitChildren
    }
    /// Apple's SwiftUI brings UIKit along, so apps use its names without importing it.
    var imports: Set<String> = [], usesUIKitNames = false, usesSelector = false
    var access = ""  // public, package and so on, of the SwiftUI import
    override func visit(_ t: TokenSyntax) -> SyntaxVisitorContinueKind {
        if case .identifier("Selector") = t.tokenKind, !declared.contains("Selector"), t.parent?.is(IdentifierTypeSyntax.self) == true || t.parent?.is(DeclReferenceExprSyntax.self) == true { usesSelector = true }
        if case .identifier(let s) = t.tokenKind, !usesUIKitNames, !declared.contains(s) {
            usesUIKitNames = uikitNames.contains(s) || ["UI", "CA"].contains(s.prefix(2)) && s.count > 3 && s.dropFirst(2).first!.isUppercase && s.dropFirst(3).first!.isLowercase
        }
        return .visitChildren
    }
    override func visit(_ n: MacroExpansionDeclSyntax) -> SyntaxVisitorContinueKind {
        if n.macroName.text == "Preview" { blank(n); return .skipChildren }
        return macro(n.macroName.text, n.arguments, n)
    }
    private func macro(_ name: String, _ arguments: LabeledExprListSyntax, _ n: some SyntaxProtocol) -> SyntaxVisitorContinueKind {
        guard let first = arguments.first else { return .visitChildren }
        if name == "selector" { edits.append((range(n), "Selector(\"\(selector(first.expression, first.label?.text))\")")); uses = true; return .skipChildren }
        if name == "keyPath" {
            var parts = first.expression.trimmedDescription.split(separator: ".").map(String.init)
            while parts.count > 1, parts[0].first!.isUppercase || parts[0] == "self" { parts.removeFirst() }
            edits.append((range(n), "\"\(parts.joined(separator: "."))\"")); return .skipChildren
        }
        return .visitChildren
    }
    private func selector(_ e: ExprSyntax, _ accessor: String?) -> String {
        var e = e
        while true {
            if let c = e.as(SequenceExprSyntax.self), let f = c.elements.first { e = f } else if let a = e.as(AsExprSyntax.self) { e = a.expression }
            else if let t = e.as(TupleExprSyntax.self), t.elements.count == 1, let f = t.elements.first { e = f.expression } else { break }
        }
        var owner: String?, reference: DeclReferenceExprSyntax?
        if let m = e.as(MemberAccessExprSyntax.self) { reference = m.declName; owner = m.base?.trimmedDescription } else { reference = e.as(DeclReferenceExprSyntax.self) }
        guard let reference else { return e.trimmedDescription }
        let base = reference.baseName.text.trimmingCharacters(in: ["`"]), labels = reference.argumentNames?.arguments.map { $0.name.text }
        if owner == "self" || owner == "Self" || owner == "super" { owner = nil }
        let here = owner ?? path.joined(separator: ".")
        if accessor == "getter" { return base }
        if accessor == "setter" { return "set" + capitalized(base) + ":" }
        func find(_ t: TypeInfo?) -> String? { t?.actions.first { $0.name == base && (labels == nil || $0.labels == labels!) }?.selector }
        if let s = find(module[here]) ?? module.lazy.filter({ $0.key == here || $0.key.hasSuffix("." + here) }).compactMap({ find($0.value) }).first { return s }
        func known(_ t: [String: String]?) -> String? {
            guard let t else { return nil }
            if let labels { return t[swiftName(base, labels)] }
            return t[base + "()"] ?? t.filter { $0.key.hasPrefix(base + "(") }.min { $0.key < $1.key }?.value
        }
        if let owner, let s = known(framework[owner]) { return s }
        if let s = module.sorted(by: { $0.key < $1.key }).lazy.compactMap({ find($0.value) }).first { return s }
        if let s = framework.sorted(by: { $0.key < $1.key }).lazy.compactMap({ known($0.value) }).first { return s }
        return objcName(base, labels ?? [])
    }
}

/// The lines that tell UIKit about the classes and extensions in one file.
func table(_ types: [String: TypeInfo], _ all: [String: TypeInfo], file: String) -> String {
    var out = "", calls: [String] = []
    let id = file.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) && $0.isASCII ? String($0) : "_" }.joined()
    for (name, t) in types.sorted(by: { $0.key < $1.key }) {
        let whole = all[name]
        let isClass = whole?.isClass ?? false
        guard !(whole?.isGeneric ?? false), isClass && (whole!.inherits || !t.actions.isEmpty) || (!isClass && whole?.names == t.names && !t.actions.isEmpty && whole?.isClass != true) else { continue }
        let f = "_simObjC_\(id)_\(calls.count)"
        var actions = t.actions.filter { !$0.isStatic }.map { a -> String in
            let args = a.labels.enumerated().map { ($1 == "_" ? "" : $1 + ": ") + "a(\($0))" }.joined(separator: ", ")
            return "\"\(a.selector)\": { o, a in \(a.returnsValue ? "return " : "")o.`\(a.name)`(\(args))\(a.returnsValue ? "" : "; return nil") }"
        }
        actions += t.outlets.map { "\"set\(capitalized($0)):\": { o, a in o.\($0) = a(0); return nil }" }
        out += "extension \(name) { nonisolated fileprivate static func \(f)() { UIKit._simMembers(\(name).self, [\(t.names.sorted().map { "\"\($0)\"" }.joined(separator: ", "))], [\(actions.isEmpty ? ":" : actions.joined(separator: ", "))]) } }\n"
        calls.append("\(name).\(f)()")
    }
    guard !calls.isEmpty else { return "" }
    return "\nimport UIKit\n" + out + "@used @section(\".init_array\") private let _simLoad_\(id): @convention(c) () -> Void = { UIKit._simRegister { \(calls.joined(separator: "; ")) } }\n"
}

var files: [String] = [], output = ".", map = "", moduleName = "", framework: [String: [String: String]] = [:]
var arguments = CommandLine.arguments.dropFirst().makeIterator()
while let a = arguments.next() {
    switch a {
    case "--output": output = arguments.next()!
    case "--module": moduleName = arguments.next()!
    case "--map": map = arguments.next()!
    case "--sources": files += try String(contentsOfFile: arguments.next()!, encoding: .utf8).split(separator: "\n").map(String.init)
    case "--selectors": framework = try JSONDecoder().decode([String: [String: String]].self, from: Data(contentsOf: URL(fileURLWithPath: arguments.next()!)))
    default: files.append(a)
    }
}
files = files.filter { $0.hasSuffix(".swift") }
var copies: [String: String] = [:]
var all: [String: TypeInfo] = [:]
var declared: Set<String> = []
var parsed: [(String, [UInt8], SourceFileSyntax, [String: TypeInfo])] = []
for f in files {
    let text = try String(contentsOfFile: f, encoding: .utf8), tree = Parser.parse(source: text)
    let c = Collector(viewMode: .sourceAccurate)
    c.walk(tree)
    parsed.append((f, Array(text.utf8), tree, c.types))
    declared.formUnion(c.declared)
    for (name, t) in c.types {
        var m = all[name] ?? TypeInfo()
        m.isClass = m.isClass || t.isClass; m.isGeneric = m.isGeneric || t.isGeneric; m.inherits = m.inherits || t.inherits
        m.names.formUnion(t.names); m.actions += t.actions; m.outlets += t.outlets
        all[name] = m
    }
}
for (f, bytes, tree, types) in parsed {
    let r = Rewriter(all, declared, framework)
    r.walk(tree)
    var out: [UInt8] = [], at = 0
    for (range, text) in r.edits.sorted(by: { $0.0.lowerBound < $1.0.lowerBound }) where range.lowerBound >= at {
        out += bytes[at..<range.lowerBound]
        let old = bytes[range], lines = old.filter { $0 == 10 }.count
        out += Array(text.utf8)
        // Padding keeps the rest of the line in its column
        if lines == 0 { out += [UInt8](repeating: 32, count: max(0, old.count - text.utf8.count)) } else { out += [UInt8](repeating: 10, count: lines) }
        at = range.upperBound
    }
    out += bytes[at...]
    let name = (f.hasPrefix("/") ? String(f.dropFirst()) : f).replacingOccurrences(of: "../", with: "_/")
    let text = String(decoding: out, as: UTF8.self)
    // Selector is in Foundation at Apple
    let wantsUIKit = r.usesUIKitNames && r.imports.contains("SwiftUI") || r.usesSelector && !r.imports.isDisjoint(with: ["Foundation", "ObjectiveC", "SwiftUI"])
    // These bring UIKit with them, so their delegates can be written without importing it
    let bringUIKit: Set = ["AuthenticationServices", "AVFoundation", "AVKit", "MediaPlayer", "MessageUI", "PhotosUI", "QuartzCore", "QuickLook", "SafariServices", "WebKit"]
    let usesUIKit = text.contains("import UIKit") || wantsUIKit || !r.imports.isDisjoint(with: bringUIKit) || types.values.contains { !$0.actions.isEmpty }
    let importsIt = wantsUIKit && !r.imports.contains("UIKit") ? "\n\(r.access)import UIKit\n" : ""
    var more = usesUIKit ? table(types, all, file: name) : ""
    if !more.isEmpty, !importsIt.isEmpty { more = more.replacingOccurrences(of: "\nimport UIKit\n", with: importsIt) }
    let brought = more.isEmpty ? importsIt : ""
    let result = text + more + brought
    if Array(result.utf8) == bytes && !map.isEmpty { continue }
    copies[f] = output + "/" + name
    let path = URL(fileURLWithPath: output).appendingPathComponent(name)
    try FileManager.default.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
    if (try? String(contentsOf: path, encoding: .utf8)) != result { try result.write(to: path, atomically: true, encoding: .utf8) }  // unchanged files keep their date
}
if !map.isEmpty { try JSONEncoder().encode(copies).write(to: URL(fileURLWithPath: map)) }
