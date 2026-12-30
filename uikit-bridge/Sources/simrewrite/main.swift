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
//  - lets the class call the overrides that its extensions declare, which Swift only allows for Objective-C methods
//  - gives optional members of @objc protocols a default, and calls them without the question mark
//  - adds, after the last line of a file, the table with which UIKit finds each class's methods

struct Function { var name: String; var selector: String; var labels: [String]; var returnsValue: Bool; var isStatic: Bool; var condition = "" }
struct TypeInfo { var isClass = false, isGeneric = false; var names: Set<String> = []; var actions: [Function] = []; var outlets: [String] = []; var inherits = false; var overrides: [String] = []; var condition = "" }
/// Optional members of @objc protocols: whether they return something, by their Swift name. Properties have no parentheses.
var optionals: [String: Bool] = [:]
/// Protocols that have nothing to do with UIKit. A class with only these needs no table.
let valueProtocols: Set = ["Sendable", "Equatable", "Hashable", "Comparable", "Identifiable", "Codable", "Encodable", "Decodable", "Error", "CustomStringConvertible", "CustomDebugStringConvertible", "ObservableObject"]
/// The name of an override that stands in an extension. A subclass can have one of the same name, so the class is part of it.
func overridden(_ path: [String], _ name: String) -> String { "_simOverride_" + path.joined(separator: "_").replacingOccurrences(of: ".", with: "_") + "_" + name }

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
func isOverride(_ m: DeclModifierListSyntax) -> Bool { m.contains { $0.name.text == "override" } }
func isOptional(_ m: DeclModifierListSyntax) -> Bool { m.contains { $0.name.text == "optional" } }
/// The nearest extension around a member, unless a condition leaves either out on iOS.
func extensionAround(_ n: some SyntaxProtocol) -> ExtensionDeclSyntax? {
    var p = n.parent, found: ExtensionDeclSyntax?
    while let q = p {
        if let c = q.as(IfConfigClauseSyntax.self) {
            let text = c.condition?.trimmedDescription ?? "true"
            let parts = text.contains("||") ? [text] : text.components(separatedBy: "&&").map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.contains(where: ["false", "0", "os(macOS)", "os(OSX)", "os(tvOS)", "os(watchOS)", "os(visionOS)", "os(Linux)", "canImport(AppKit)", "canImport(Cocoa)"].contains) { return nil }
        }
        if found == nil {
            found = q.as(ExtensionDeclSyntax.self)
            if q.is(ClassDeclSyntax.self) || q.is(CodeBlockSyntax.self) { return nil }
        }
        p = q.parent
    }
    return found
}
/// What stands before the member of the class that calls an override in an extension.
func lead(_ e: ExtensionDeclSyntax, _ attributes: AttributeListSyntax, _ modifiers: DeclModifierListSyntax) -> String {
    let access: Set = ["public", "open", "package", "internal"]
    let kept = attributes.compactMap { a -> String? in
        guard case .attribute(let a) = a, ["available", "MainActor", "discardableResult", "preconcurrency"].contains(a.attributeName.trimmedDescription) else { return nil }
        return a.trimmedDescription.replacingOccurrences(of: "\n", with: " ")
    }
    var words = modifiers.map(\.trimmedDescription).filter { !["dynamic", "private", "fileprivate"].contains($0) }
    if !words.contains(where: access.contains) { words = e.modifiers.map(\.trimmedDescription).filter(access.contains) + words }
    return (kept + words).joined(separator: " ")
}
/// The #if around a declaration, up to the type or file that it is in.
func condition(_ n: some SyntaxProtocol) -> String {
    var p: Syntax? = Syntax(n), all: [String] = []
    while let q = p {
        if let c = q.as(IfConfigClauseSyntax.self), let list = c.parent?.as(IfConfigClauseListSyntax.self) {
            if let own = c.condition { all.append("(\(own.trimmedDescription))") }
            for before in list { if before.id == c.id { break }; if let other = before.condition { all.append("!(\(other.trimmedDescription))") } }
        }
        p = q.parent
    }
    return all.joined(separator: " && ").replacingOccurrences(of: "\n", with: " ")
}
func swiftName(_ base: String, _ labels: [String]) -> String { base + "(" + labels.map { $0 + ":" }.joined() + ")" }

/// Whether a type is generic, or stands in one that is. A table can't name such a type.
func isInGeneric(_ path: [String], _ types: [String: TypeInfo]) -> Bool {
    path.indices.contains { types[path[...$0].joined(separator: ".")]?.isGeneric ?? false }
}

/// First pass: what every type in the module declares.
final class Collector: SyntaxVisitor {
    var types: [String: TypeInfo] = [:]
    var declared: Set<String> = []  // without those that are only extended
    var path: [String] = []
    var objcMembers: [Bool] = []
    private func enter(_ n: some SyntaxProtocol, _ name: String, _ attributes: AttributeListSyntax, isClass: Bool = false, isExtension: Bool = false, generic: Bool = false, inherits: Bool = false) -> SyntaxVisitorContinueKind {
        path.append(name)
        objcMembers.append(argument(of: attributes, "objc") != nil && isExtension || argument(of: attributes, "objcMembers") != nil)
        let key = path.joined(separator: ".")
        if !isExtension { declared.insert(key) }
        let around = condition(n)
        if !around.isEmpty { types[key, default: TypeInfo()].condition = around }
        if isClass { types[key, default: TypeInfo()].isClass = true }
        if generic { types[key, default: TypeInfo()].isGeneric = true }
        if inherits && isClass { types[key, default: TypeInfo()].inherits = true }
        return .visitChildren
    }
    private func leave() { path.removeLast(); objcMembers.removeLast() }
    override func visit(_ n: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        enter(n, n.name.text, n.attributes, isClass: true, generic: n.genericParameterClause != nil, inherits: n.inheritanceClause?.inheritedTypes.contains { !valueProtocols.contains($0.type.trimmedDescription.replacingOccurrences(of: "@unchecked ", with: "")) } ?? false)
    }
    override func visitPost(_ n: ClassDeclSyntax) { leave() }
    override func visit(_ n: StructDeclSyntax) -> SyntaxVisitorContinueKind { enter(n, n.name.text, n.attributes, generic: n.genericParameterClause != nil) }
    override func visitPost(_ n: StructDeclSyntax) { leave() }
    override func visit(_ n: EnumDeclSyntax) -> SyntaxVisitorContinueKind { enter(n, n.name.text, n.attributes) }
    override func visitPost(_ n: EnumDeclSyntax) { leave() }
    override func visit(_ n: ActorDeclSyntax) -> SyntaxVisitorContinueKind { enter(n, n.name.text, n.attributes) }
    override func visitPost(_ n: ActorDeclSyntax) { leave() }
    override func visit(_ n: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind { enter(n, n.extendedType.trimmedDescription, n.attributes, isExtension: true) }
    override func visitPost(_ n: ExtensionDeclSyntax) { leave() }
    override func visit(_ n: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
        declared.insert(n.name.text)
        for m in n.memberBlock.members {
            if let f = m.decl.as(FunctionDeclSyntax.self), isOptional(f.modifiers) {
                let r = f.signature.returnClause?.type.trimmedDescription ?? "Void"
                optionals[swiftName(f.name.text, labels(f.signature.parameterClause))] = r != "Void" && r != "()"
            } else if let v = m.decl.as(VariableDeclSyntax.self), isOptional(v.modifiers), let id = v.bindings.first?.pattern.trimmedDescription { optionals[id] = true }
        }
        return .skipChildren
    }
    override func visit(_ n: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind { if path.isEmpty { declared.insert(n.name.text) }; return .skipChildren }
    override func visit(_ n: CodeBlockSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
    override func visit(_ n: AccessorBlockSyntax) -> SyntaxVisitorContinueKind { .skipChildren }

    private func isObjC(_ a: AttributeListSyntax) -> Bool { argument(of: a, "objc") != nil || argument(of: a, "IBAction") != nil || argument(of: a, "IBSegueAction") != nil || (objcMembers.last ?? false) }
    override func visit(_ n: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        guard !path.isEmpty else { return .skipChildren }
        let key = path.joined(separator: "."), l = labels(n.signature.parameterClause), base = n.name.text.trimmingCharacters(in: ["`"])
        types[key, default: TypeInfo()].names.insert(swiftName(base, l))
        if isOverride(n.modifiers), let e = extensionAround(n) {
            let arguments = n.signature.parameterClause.parameters.map { p -> String in
                let name = (p.secondName ?? p.firstName).text, type = p.type.trimmedDescription
                return (p.firstName.text == "_" ? "" : p.firstName.text + ": ") + (type.hasPrefix("inout ") ? "&" : "") + name + (type.contains("@autoclosure") ? "()" : "")
            }
            let effects = n.signature.effectSpecifiers, call = (effects?.throwsClause != nil ? "try " : "") + (effects?.asyncSpecifier != nil ? "await " : "")
            let head = n.name.trimmedDescription + (n.genericParameterClause?.trimmedDescription ?? "") + n.signature.trimmedDescription + " " + (n.genericWhereClause?.trimmedDescription ?? "")
            types[key]!.overrides.append("\(lead(e, n.attributes, n.modifiers)) func \(head.replacingOccurrences(of: "\n", with: " ")) { \(call)\(overridden(path, base))(\(arguments.joined(separator: ", "))) }")
        }
        if isObjC(n.attributes), argument(of: n.attributes, "nonobjc") == nil, argument(of: n.attributes, "NSManaged") == nil, n.signature.effectSpecifiers?.asyncSpecifier == nil, n.genericParameterClause == nil,
           !n.signature.parameterClause.parameters.contains(where: { $0.type.trimmedDescription.hasPrefix("inout") || $0.type.trimmedDescription.contains("->") }) {
            let given = argument(of: n.attributes, "objc") ?? ""
            let r = n.signature.returnClause?.type.trimmedDescription ?? "Void"
            types[key]!.actions.append(Function(name: base, selector: given.isEmpty ? objcName(base, l) : given, labels: l, returnsValue: r != "Void" && r != "()",
                                                isStatic: n.modifiers.contains { ["static", "class"].contains($0.name.text) }, condition: condition(n)))
        }
        return .skipChildren
    }
    override func visit(_ n: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        guard !path.isEmpty else { return .skipChildren }
        let key = path.joined(separator: ".")
        for b in n.bindings {
            guard let id = b.pattern.as(IdentifierPatternSyntax.self)?.identifier.text else { continue }
            types[key, default: TypeInfo()].names.insert(id)
            if isOverride(n.modifiers), let e = extensionAround(n), let type = b.typeAnnotation?.trimmedDescription {
                var settable = false
                if case .accessors(let list)? = b.accessorBlock?.accessors { settable = list.contains { $0.accessorSpecifier.text == "set" } }
                let own = overridden(path, id), body = settable ? "get { \(own) } set { \(own) = newValue }" : own
                types[key]!.overrides.append("\(lead(e, n.attributes, n.modifiers)) var \(id)\(type) { \(body) }")
            }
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
    var uses = false, usesErrorKeys = false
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
        if n.name.text == "private", n.detail == nil, !path.isEmpty, !isInGeneric(path, module), let c = n.parent?.parent?.as(ClassDeclSyntax.self), let t = module[path.joined(separator: ".")] ?? module[(path + [c.name.text]).joined(separator: ".")], !t.isGeneric, c.genericParameterClause == nil, t.inherits || !t.actions.isEmpty, path.last != c.name.text || path.count > 1 { edits.append((range(n), "fileprivate")) }
        return .visitChildren
    }
    override func visit(_ n: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        path.append(n.name.text)
        if let o = module[path.joined(separator: ".")]?.overrides, !o.isEmpty {
            let brace = n.memberBlock.rightBrace, at = brace.positionAfterSkippingLeadingTrivia.utf8Offset
            let first = n.memberBlock.members.isEmpty || brace.leadingTrivia.contains { if case .newlines = $0 { true } else { false } }
            edits.append((at..<at, (first ? "" : "; ") + o.joined(separator: "; ") + " "))
        }
        return .visitChildren
    }
    override func visitPost(_ n: ClassDeclSyntax) { path.removeLast() }
    /// An override in an extension gets another name. The class overrides the member and calls it.
    private func rename(_ name: TokenSyntax, _ modifiers: DeclModifierListSyntax, _ n: some SyntaxProtocol) {
        guard isOverride(modifiers), extensionAround(n) != nil, module[path.joined(separator: ".")]?.isClass == true else { return }
        for m in modifiers where m.name.text == "override" { blank(m) }
        edits.append((range(name), overridden(path, name.text.trimmingCharacters(in: ["`"]))))
    }

    /// Defaults of the optional members of this file's @objc protocols.
    var defaults = ""
    private func fill(_ n: some SyntaxProtocol, _ attributes: AttributeListSyntax, _ modifiers: DeclModifierListSyntax, _ declaration: String, _ body: String) -> SyntaxVisitorContinueKind {
        guard let p = n.parent?.parent?.parent?.parent?.as(ProtocolDeclSyntax.self) else { return .visitChildren }
        let old = attributes.contains { $0.trimmedDescription.hasPrefix("@available") && ["(*, unavailable", "(iOS, unavailable", "(swift, unavailable", "(swift, obsoleted"].contains(where: $0.trimmedDescription.contains) }
        if old, argument(of: p.attributes, "objc") != nil { blank(n); return .skipChildren }
        guard isOptional(modifiers) else { return .visitChildren }
        for m in modifiers where m.name.text == "optional" { blank(m) }
        let access = p.modifiers.map(\.trimmedDescription).filter { ["public", "package", "fileprivate", "private"].contains($0) }.map { ($0 == "private" ? "fileprivate" : $0) + " " }.joined()
        defaults += "extension \((path + [p.name.text]).joined(separator: ".")) { \(access)\(declaration.replacingOccurrences(of: "\n", with: " ")) { \(body) } }\n"
        return .visitChildren
    }
    override func visit(_ n: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
        if argument(of: n.attributes, "objc") != nil, n.inheritanceClause == nil { edits.append((range(n.name), n.name.text + ": AnyObject")) }
        return .visitChildren
    }
    override func visit(_ n: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        rename(n.name, n.modifiers, n)
        // A formatter that reads text. Its class says so with a protocol, because there is nothing to override.
        if n.name.text == "getObjectValue", isOverride(n.modifiers), n.parent?.parent?.parent?.parent?.is(ClassDeclSyntax.self) == true {
            let throwing = labels(n.signature.parameterClause) == ["_", "for", "range"]
            if throwing || labels(n.signature.parameterClause) == ["_", "for", "errorDescription"] {
                for m in n.modifiers where m.name.text == "override" { blank(m) }
                let call = throwing ? "(try? getObjectValue(.init(&o), for: text, range: nil)) != nil" : "getObjectValue(.init(&o), for: text, errorDescription: nil)"
                if !defaults.contains("extension \(path.joined(separator: ".")): FoundationAdditions._TextReading") {
                    defaults += "import FoundationAdditions\nextension \(path.joined(separator: ".")): FoundationAdditions._TextReading { public func _read(_ text: String) -> Any? { var o: AnyObject?; return \(call) ? o : nil } }\n"
                }
            }
        }
        // Foundation for Linux compares numbers itself, so an app's own `<` for NSNumber (SwiftyJSON has one) is ambiguous. Foundation's stays.
        if n.name.text == "<", n.signature.parameterClause.parameters.map({ $0.type.trimmedDescription }) == ["NSNumber", "NSNumber"], n.parent?.parent?.parent?.is(SourceFileSyntax.self) == true {
            edits.append((range(n.name), "_simIsLess"))
        }
        let r = n.signature.returnClause?.type.trimmedDescription ?? "Void"
        return fill(n, n.attributes, n.modifiers, "func \(n.name.trimmedDescription)\(n.signature.trimmedDescription)", r != "Void" && r != "()" ? "_simMissing(); return _simNothing()" : "")
    }
    override func visit(_ n: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        guard let b = n.bindings.first, let id = b.pattern.as(IdentifierPatternSyntax.self)?.identifier else { return .visitChildren }
        rename(id, n.modifiers, n)
        note(b.pattern, b.typeAnnotation, b.initializer)
        guard isOptional(n.modifiers), let type = b.typeAnnotation?.trimmedDescription else { return .visitChildren }
        let settable = b.accessorBlock?.trimmedDescription.contains("set") ?? false
        return fill(n, n.attributes, n.modifiers, "var \(id.text)\(type)", "get { _simMissing(); return _simNothing() }\(settable ? " set {}" : "")")
    }

    // Objective-C finds methods of AnyClass and AnyObject by their name
    var classes: Set<String> = [], objects: Set<String> = []
    private func note(_ p: PatternSyntax, _ type: TypeAnnotationSyntax?, _ value: InitializerClauseSyntax?) {
        let name = p.trimmedDescription, t = type?.type.trimmedDescription ?? ""
        if ["AnyClass", "AnyClass!", "AnyObject.Type"].contains(t) { classes.insert(name) }
        if t == "AnyObject" || value?.value.trimmedDescription.hasSuffix(" AnyObject") == true { objects.insert(name) }
    }
    override func visit(_ n: OptionalBindingConditionSyntax) -> SyntaxVisitorContinueKind { note(n.pattern, n.typeAnnotation, n.initializer); return .visitChildren }
    override func visit(_ n: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
        guard let base = n.base else { return .visitChildren }
        let name = n.declName.baseName.text, text = base.trimmedDescription
        if ["doubleValue", "floatValue", "intValue", "boolValue"].contains(name) {
            let object = text.hasSuffix("?") ? String(text.dropLast()) : text
            if objects.contains(object) { edits.append((range(base), "_simNumber(\(object))?")) }
            if let c = base.as(OptionalChainingExprSyntax.self)?.expression.as(TupleExprSyntax.self), c.elements.count == 1, c.elements.first!.trimmedDescription.hasSuffix(" AnyObject") {
                let at = range(c).lowerBound; edits.append((at..<at, "_simNumber"))
            }
        }
        if classes.contains(text), n.parent?.is(FunctionCallExprSyntax.self) == true,
           let owner = module.sorted(by: { $0.key < $1.key }).first(where: { $0.value.actions.contains { $0.isStatic && $0.name == name } })?.key { edits.append((range(base), "(\(text) as! \(owner).Type)")) }
        let owner = text.lowercased()
        // A method without its arguments: `if let done = delegate.done { done(self) }`
        if owner.hasSuffix("delegate"), n.parent?.is(InitializerClauseSyntax.self) == true, n.parent?.parent?.is(OptionalBindingConditionSyntax.self) == true,
           optionals.keys.contains(where: { $0.hasPrefix(name + "(") }) { edits.append((range(n), "Optional(\(n.trimmedDescription))")) }
        if optionals[name] != nil, owner.hasSuffix("delegate?") || owner.hasSuffix("delegate") || owner.hasSuffix("datasource?") || owner.hasSuffix("datasource"),
           n.parent?.is(FunctionCallExprSyntax.self) != true { wrap(ExprSyntax(n), name) }
        return .visitChildren
    }
    /// Optional members have a default, which says that it ran. Then the whole chain gives nil.
    private func wrap(_ e: ExprSyntax, _ name: String) {
        var e = e
        while let p = e.parent, p.is(MemberAccessExprSyntax.self) || p.is(OptionalChainingExprSyntax.self) || p.is(ForceUnwrapExprSyntax.self) || p.as(FunctionCallExprSyntax.self)?.calledExpression.id == e.id { e = p.as(ExprSyntax.self)! }
        if e.parent?.is(AwaitExprSyntax.self) == true { return }
        if let list = e.parent?.as(ExprListSyntax.self), let i = list.firstIndex(where: { $0.id == e.id }), list.index(after: i) != list.endIndex, list[list.index(after: i)].is(AssignmentExprSyntax.self) { return }
        let r = range(e)
        edits.append((r.lowerBound..<r.lowerBound, "_simOptional(\"\(name)\", "))
        edits.append((r.upperBound..<r.upperBound, ")"))
    }
    /// The name of an optional method that a call such as delegate.done?(self) means.
    private func optional(_ name: String, _ n: FunctionCallExprSyntax) -> String? {
        let given = n.arguments.map { $0.label?.text ?? "_" }, full = swiftName(name, given)
        if n.trailingClosure == nil { return optionals[full] == nil ? nil : full }
        let start = name + "(" + given.map { $0 + ":" }.joined()
        return optionals.keys.sorted().first { $0.hasPrefix(start) && $0.dropFirst(start.count).filter { $0 == ":" }.count == 1 + n.additionalTrailingClosures.count }
    }
    // A function pointer to a method takes Objective-C's types, which C functions can't have here. The cast of an IMP gives a closure.
    override func visit(_ n: AttributedTypeSyntax) -> SyntaxVisitorContinueKind {
        if let f = n.baseType.as(FunctionTypeSyntax.self), f.parameters.count > 1, f.parameters.first!.trimmedDescription.contains("AnyObject"), f.parameters.trimmedDescription.contains("Selector") {
            for case .attribute(let a) in n.attributes where a.attributeName.trimmedDescription == "convention" { blank(a) }
        }
        return .visitChildren
    }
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
        // The keys of an NSError are NSString, which only Apple's Swift turns into String
        if usesErrorKeys { for i in e.indices.dropFirst().dropLast() {
            guard let cast = e[i].as(UnresolvedAsExprSyntax.self), cast.questionOrExclamationMark == nil, !e[i - 1].is(DictionaryExprSyntax.self), !e[i - 1].is(StringLiteralExprSyntax.self),
                  let to = ["String": "._simString", "[String: Any]": "._simStrings"][e[i + 1].trimmedDescription] else { continue }
            edits.append((range(e[i - 1]).upperBound..<range(e[i + 1]).upperBound, to))
        } }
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
        if n.calledExpression.trimmedDescription == "ProcessInfo", n.arguments.isEmpty, n.trailingClosure == nil { edits.append((range(n), "ProcessInfo.processInfo")) }
        // The members of an unknown class, by name
        if let m = n.calledExpression.as(MemberAccessExprSyntax.self), m.declName.baseName.text == "value", n.arguments.count == 1, let label = n.arguments.first?.label, label.text == "forKey",
           let c = m.base?.as(FunctionCallExprSyntax.self)?.calledExpression.as(MemberAccessExprSyntax.self)?.base, classes.contains(c.trimmedDescription) { edits.append((range(label), "forKeyPath")) }
        // Linux's NSError doesn't promise its subclasses this initializer
        if let m = n.calledExpression.as(MemberAccessExprSyntax.self), m.base == nil, m.declName.baseName.text == "init", n.arguments.map({ $0.label?.text }) == ["domain", "code", "userInfo"] {
            var p = n.parent
            while let q = p, !q.is(FunctionDeclSyntax.self) { p = q.parent }
            if p?.as(FunctionDeclSyntax.self)?.genericParameterClause?.trimmedDescription.contains(": NSError") == true { edits.append((range(m), "_simError")) }
        }
        // An error without anything, common in previews and examples. Linux's has no such initializer.
        if n.calledExpression.trimmedDescription == "NSError", n.arguments.isEmpty, n.trailingClosure == nil { edits.append((range(n), "NSError(domain: \"\", code: 0)")) }
        // The methods of URLSession's delegates are optional on Apple's platforms. On Linux they all exist.
        if let c = n.calledExpression.as(OptionalChainingExprSyntax.self), let m = c.expression.as(MemberAccessExprSyntax.self), m.declName.baseName.text == "urlSession", m.base != nil {
            edits.append((range(c.questionMark), ""))
        } else if let c = n.calledExpression.as(OptionalChainingExprSyntax.self), let m = c.expression.as(MemberAccessExprSyntax.self), m.base != nil, let name = optional(m.declName.baseName.text, n) {
            blank(c.questionMark)
            if optionals[name] == true { wrap(ExprSyntax(n), name) }
        }
        return .visitChildren
    }
    /// Apple's SwiftUI brings UIKit along, so apps use its names without importing it.
    var imports: Set<String> = [], usesUIKitNames = false, usesSelector = false
    var access = ""  // public, package and so on, of the SwiftUI import
    override func visit(_ t: TokenSyntax) -> SyntaxVisitorContinueKind {
        if case .identifier("Selector") = t.tokenKind, !declared.contains("Selector"), t.parent?.is(IdentifierTypeSyntax.self) == true || t.parent?.is(DeclReferenceExprSyntax.self) == true { usesSelector = true }
        if case .identifier("NSSelectorFromString") = t.tokenKind { usesSelector = true }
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
        if name == "selector" { usesSelector = true; edits.append((range(n), "Selector(\"\(selector(first.expression, first.label?.text))\")")); uses = true; return .skipChildren }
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
        guard !isInGeneric(name.split(separator: ".").map(String.init), all), isClass && (whole!.inherits || !t.actions.isEmpty) || (!isClass && whole?.names == t.names && !t.actions.isEmpty && whole?.isClass != true) else { continue }
        let f = "_simObjC_\(id)_\(calls.count)"
        func when(_ condition: String, _ line: String) -> String { condition.isEmpty ? line + "\n" : "#if \(condition)\n\(line)\n#endif\n" }
        // One statement for each method: the compiler takes too long over a long list of closures
        var actions = t.actions.filter { !$0.isStatic }.map { a -> String in
            let args = a.labels.enumerated().map { ($1 == "_" ? "" : $1 + ": ") + "a(\($0))" }.joined(separator: ", ")
            return when(a.condition == t.condition ? "" : a.condition, "m[\"\(a.selector)\"] = { o, a in \(a.returnsValue ? "return " : "")o.`\(a.name)`(\(args))\(a.returnsValue ? "" : "; return nil") }")
        }
        actions += t.outlets.map { "m[\"set\(capitalized($0)):\"] = { o, a in o.\($0) = a(0); return nil }\n" }
        let members = actions.isEmpty ? "[:]" : "m", make = actions.isEmpty ? "" : "\nvar m: [String: @MainActor @Sendable (\(name), UIKit._SIMArguments) -> Any?] = [:]\n\(actions.joined())"
        out += when(t.condition, "extension \(name) { nonisolated fileprivate static func \(f)() { \(make)UIKit._simMembers(\(name).self, [\(t.names.sorted().map { "\"\($0)\"" }.joined(separator: ", "))], \(members)) } }")
        calls.append(when(t.condition, "\(name).\(f)()"))
    }
    guard !calls.isEmpty else { return "" }
    return "\nimport UIKit\n" + out + "@used @section(\".init_array\") private let _simLoad_\(id): @convention(c) () -> Void = { UIKit._simRegister {\n\(calls.joined())} }\n"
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
// Written by scripts/generate.py: the optional methods of UIKit's delegates
for (name, value) in framework.removeValue(forKey: "?") ?? [:] { optionals[name] = value == "value" }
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
        m.names.formUnion(t.names); m.actions += t.actions; m.outlets += t.outlets; m.overrides += t.overrides
        all[name] = m
    }
}
for (f, bytes, tree, types) in parsed {
    let r = Rewriter(all, declared, framework)
    r.usesErrorKeys = String(decoding: bytes, as: UTF8.self).contains("NSError.UserInfoKey")
    r.walk(tree)
    if !r.defaults.isEmpty { r.edits.append((bytes.count..<bytes.count, "\n" + r.defaults)) }
    var out: [UInt8] = [], at = 0
    for (range, text) in r.edits.sorted(by: { ($0.0.lowerBound, $0.0.isEmpty ? 0 : 1) < ($1.0.lowerBound, $1.0.isEmpty ? 0 : 1) }) where range.lowerBound >= at {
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
    let wantsUIKit = r.usesUIKitNames && !r.imports.isDisjoint(with: ["SwiftUI", "StoreKit"]) || r.usesSelector && !r.imports.isDisjoint(with: ["Foundation", "ObjectiveC", "SwiftUI", "StoreKit"])
    // These bring UIKit with them, so their delegates can be written without importing it
    let bringUIKit: Set = ["AuthenticationServices", "AVFoundation", "AVKit", "MediaPlayer", "MessageUI", "Photos", "PhotosUI", "QuartzCore", "QuickLook", "SafariServices", "WebKit"]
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
