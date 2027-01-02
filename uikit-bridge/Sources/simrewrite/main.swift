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

struct Function { var name: String; var selector: String; var labels: [String]; var returnsValue: Bool; var isStatic: Bool; var condition = ""; var types: [String] = [], canThrow = false }
struct TypeInfo { var isClass = false, isGeneric = false, isPrivate = false; var names: Set<String> = []; var actions: [Function] = [], late: [Function] = []; var outlets: [String] = [], values: [String] = []; var inherits = false; var overrides: [(name: String, line: String, condition: String)] = []; var condition = ""
    /// Overrides in an extension of one of UIKit's classes: the lines that put them in its place. And the methods that a class overrides in its own body.
    var extended: [String] = [], replaced: Set<String> = [], replacedInExtension: Set<String> = []
    /// Methods with @objc in extensions, which Objective-C's subclasses can override.
    var added: Set<String> = []
    /// `open` members in extensions of an app's own class, which classes of other modules can override at Apple: the lines that put them in the
    /// class's body, and what the file imports. And the members for which that is done.
    var opened: [(name: String, line: String, condition: String, imports: Set<String>)] = [], lifted: Set<String> = [], imports: Set<String> = []
    /// Methods that differ only in the types of their arguments.
    var overloaded: Set<String> = []
    /// For a class: what it says it inherits from first, and where its body starts.
    var parent = "", body = 0, parentRange = 0..<0, hasInit = false
    /// It has an `@objc init()` that overrides nothing in Swift. Objective-C's `init` still means this one.
    var hasOwnInit = false
    /// In a generic type, a private class with no actions stays private and gets no table: its members may need other private types.
    var staysPrivate: Bool { isPrivate && actions.isEmpty && outlets.isEmpty }
    var needsTable: Bool { isClass && (inherits || !actions.isEmpty) } }
/// Core Location's delegate is a Swift protocol here, so its optional methods are named by hand.
let locationMethods = [
    "locationManagerDidChangeAuthorization(_:)", "locationManager(_:didChangeAuthorization:)", "locationManager(_:didUpdateLocations:)", "locationManager(_:didFailWithError:)",
    "locationManager(_:didUpdateHeading:)", "locationManagerShouldDisplayHeadingCalibration(_:)", "locationManager(_:didDetermineState:for:)", "locationManager(_:didEnterRegion:)",
    "locationManager(_:didExitRegion:)", "locationManager(_:didStartMonitoringFor:)", "locationManager(_:monitoringDidFailFor:withError:)", "locationManager(_:didRange:satisfying:)",
    "locationManager(_:didVisit:)", "locationManagerDidPauseLocationUpdates(_:)", "locationManagerDidResumeLocationUpdates(_:)",
]
/// Optional members of @objc protocols: whether they return something, by their Swift name. Properties have no parentheses.
/// The names that several methods of one delegate have, and which argument's type differs. Written by scripts/generate.py.
var overloads: [String: Int] = [:]
var optionals = Dictionary(uniqueKeysWithValues: locationMethods.map { ($0, $0 == "locationManagerShouldDisplayHeadingCalibration(_:)") })
/// Protocols that have nothing to do with UIKit. A class with only these needs no table.
let valueProtocols: Set = ["Sendable", "Equatable", "Hashable", "Comparable", "Identifiable", "Codable", "Encodable", "Decodable", "Error", "CustomStringConvertible", "CustomDebugStringConvertible", "ObservableObject"]
/// The name of an override that stands in an extension. A subclass can have one of the same name, so the class is part of it.
func overridden(_ path: [String], _ name: String) -> String { "_simOverride_" + path.joined(separator: "_").replacingOccurrences(of: ".", with: "_") + "_" + name }
/// Other names that the module gives to types: `typealias PlatformView = UIView`.
var aliases: [String: [String]] = [:], frameworkNames: Set<String> = [], ownNames: Set<String> = []
/// One of UIKit's classes, also by such a name.
func isFramework(_ name: String) -> Bool { aliases[name].map { $0.contains(where: isFramework) } ?? (frameworkNames.contains(name) && !ownNames.contains(name)) }
/// Methods with a CTFont in the module's protocols, whose types have to stay.
var fontRequirements: Set<String> = []
let original = "_simBase_"

let removed: Set<String> = ["objc", "objcMembers", "nonobjc", "IBAction", "IBOutlet", "IBInspectable", "IBDesignable", "IBSegueAction", "GKInspectable"]

let uikitNames: Set<String> = ["uiColor", "uiImage", "colorLiteral", "imageLiteral", "NSParagraphStyle", "NSMutableParagraphStyle", "NSTextAttachment", "NSUnderlineStyle", "NSLayoutConstraint", "NSTextAlignment", "NSLineBreakMode", "NSShadow",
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
/// The type that an argument is cast to. An implicitly unwrapped one can't be named in a cast.
func argumentType(_ t: TypeSyntax) -> String {
    if let i = t.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) { return i.wrappedType.trimmedDescription + "?" }
    return (t.as(AttributedTypeSyntax.self)?.baseType ?? t).trimmedDescription
}
func isOverride(_ m: DeclModifierListSyntax) -> Bool { m.contains { $0.name.text == "override" } }
/// Whether nothing may call a declaration, because it or a type around it is marked so.
func isUnavailable(_ n: some SyntaxProtocol) -> Bool {
    var p: Syntax? = Syntax(n)
    while let q = p {
        if let a = q.asProtocol(WithAttributesSyntax.self)?.attributes, a.contains(where: { $0.trimmedDescription.hasPrefix("@available") && ["(*, unavailable", "(iOS, unavailable", "(swift, unavailable", "(swift, obsoleted", "(iOS, obsoleted", "(*, obsoleted"].contains(where: $0.trimmedDescription.contains) }) { return true }
        p = q.parent
    }
    return false
}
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

/// Foundation and Combine come with every file of a build here, so an app's package that has a type of one of these names clashes with it in files that
/// import only that package. The module's other files often write `Models.Notification`, which tells whose it is.
let foundationNames: Set = ["Notification", "Operation", "OperationQueue", "Process", "Thread", "Port", "Stream", "Host", "Scanner", "Timer", "Bundle", "Progress", "Unit", "Measurement", "Formatter",
                            "Data", "Date", "Calendar", "Locale", "TimeZone", "Decimal", "IndexPath", "IndexSet", "CharacterSet", "Dimension", "Predicate", "Expression", "Cancellable", "Record", "Publisher", "Subject"]
var packageTypes: [String: Set<String>] = [:]  // by name, the modules that were written before it

final class PackageTypes: SyntaxVisitor {
    override func visit(_ n: MemberTypeSyntax) -> SyntaxVisitorContinueKind {
        if foundationNames.contains(n.name.text), let m = n.baseType.as(IdentifierTypeSyntax.self) { packageTypes[n.name.text, default: []].insert(m.name.text) }
        return .visitChildren
    }
    override func visit(_ n: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
        if foundationNames.contains(n.declName.baseName.text), let m = n.base?.as(DeclReferenceExprSyntax.self) { packageTypes[n.declName.baseName.text, default: []].insert(m.baseName.text) }
        return .visitChildren
    }
}

/// Classes of Apple's Foundation that Swift's own doesn't have. Here they are in FoundationAdditions, also for a source that writes Foundation.UndoManager.
let lateFoundation: Set = ["DateComponentsFormatter", "FileWrapper", "ListFormatter", "MeasurementFormatter", "NSComparisonPredicate", "NSDataDetector", "NSException", "NSExpression", "NSExtensionContext", "NSExtensionItem", "NSFileAccessIntent",
    "NSFileCoordinator", "NSFileVersion", "NSHashTable", "NSItemProvider", "NSKeyValueObservation", "NSLinguisticTagger", "NSMapTable", "NSMetadataItem", "NSMetadataQuery", "NSURLConnection", "NSUbiquitousKeyValueStore", "NSUserActivity",
    "PersonNameComponentsFormatter", "RelativeDateTimeFormatter", "UndoManager", "ValueTransformer"]

/// First pass: what every type in the module declares.
final class Collector: SyntaxVisitor {
    var optionals: [String: Bool] = [:]
    var aliases: [String: [String]] = [:], fonts: Set<String> = []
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
        if let c = n.as(ClassDeclSyntax.self) {
            types[key, default: TypeInfo()].isPrivate = path.count > 1 && c.modifiers.contains { $0.name.text == "private" }
            types[key, default: TypeInfo()].body = c.memberBlock.leftBrace.endPositionBeforeTrailingTrivia.utf8Offset
            // Of two declarations, one for iOS and one for the Mac, the one for iOS counts
            if let p = c.inheritanceClause?.inheritedTypes.first?.type, !types[key]!.parent.hasPrefix("UI") {
                types[key]!.parent = p.trimmedDescription
                types[key]!.parentRange = p.positionAfterSkippingLeadingTrivia.utf8Offset..<p.endPositionBeforeTrailingTrivia.utf8Offset
            }
        }
        return .visitChildren
    }
    private func leave() { path.removeLast(); objcMembers.removeLast() }
    override func visit(_ n: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        enter(n, n.name.text, n.attributes, isClass: true, generic: n.genericParameterClause != nil, inherits: !isUnavailable(n) && n.inheritanceClause?.inheritedTypes.contains { !valueProtocols.contains($0.type.trimmedDescription.replacingOccurrences(of: "@unchecked ", with: "")) } ?? false)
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
            if let f = m.decl.as(FunctionDeclSyntax.self), takesFont(f.signature) { fonts.insert(f.name.text) }
            if m.decl.as(InitializerDeclSyntax.self).map({ takesFont($0.signature) }) == true { fonts.insert("init") }
            if let f = m.decl.as(FunctionDeclSyntax.self), isOptional(f.modifiers) {
                let r = f.signature.returnClause?.type.trimmedDescription ?? "Void"
                optionals[swiftName(f.name.text, labels(f.signature.parameterClause))] = r != "Void" && r != "()"
            } else if let v = m.decl.as(VariableDeclSyntax.self), isOptional(v.modifiers), let id = v.bindings.first?.pattern.trimmedDescription { optionals[id] = true }
        }
        return .skipChildren
    }
    override func visit(_ n: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind {
        // `typealias UIImage = NSImage` is for Macs
        let isForMacs = n.name.text.hasPrefix("UI") && n.initializer.value.trimmedDescription.hasPrefix("NS")
        if path.isEmpty, !isForMacs { declared.insert(n.name.text); aliases[n.name.text, default: []].append(n.initializer.value.trimmedDescription) }
        else if n.initializer.value.trimmedDescription.hasPrefix("NSCache<") { aliases[n.name.text, default: []].append(n.initializer.value.trimmedDescription) }
        return .skipChildren
    }
    override func visit(_ n: CodeBlockSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
    override func visit(_ n: AccessorBlockSyntax) -> SyntaxVisitorContinueKind { .skipChildren }

    private func isOpenInExtension(_ modifiers: DeclModifierListSyntax, _ n: some SyntaxProtocol) -> Bool {
        extensionAround(n).map { $0.genericWhereClause == nil } == true && modifiers.contains { $0.name.text == "open" } && !isOverride(modifiers) && !modifiers.contains { ["static", "class"].contains($0.name.text) }
    }
    private func extend(_ key: String, _ n: some SyntaxProtocol, _ line: String) {
        let around = condition(n), line = "UIKit::_simExtend(\(key).self, " + line + "\n"
        types[key]!.extended.append(around.isEmpty ? line : "#if \(around)\n\(line)#endif\n")
    }
    private func isObjC(_ a: AttributeListSyntax) -> Bool {
        // For Objective-C only. Swift code may not even name it.
        if a.contains(where: { $0.trimmedDescription.contains(#/swift, *obsoleted/#) }) { return false }
        return argument(of: a, "objc") != nil || argument(of: a, "IBAction") != nil || argument(of: a, "IBSegueAction") != nil || (objcMembers.last ?? false)
    }
    override func visit(_ n: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        guard !path.isEmpty else { return .skipChildren }
        let key = path.joined(separator: "."), l = labels(n.signature.parameterClause), base = n.name.text.trimmingCharacters(in: ["`"])
        if !types[key, default: TypeInfo()].names.insert(swiftName(base, l)).inserted { types[key]!.overloaded.insert(swiftName(base, l)) }
        // Delegates' methods that differ only in one type, such as shouldReceive for a touch or an event, are told apart by that.
        let parameters = Array(n.signature.parameterClause.parameters)
        var told = swiftName(base, l)
        if let at = overloads[told], at < parameters.count {
            told += "|" + argumentType(parameters[at].type).filter { $0 != "?" }.components(separatedBy: ".").last!
            types[key]!.names.insert(told)
        }
        if isOverride(n.modifiers), extensionAround(n) != nil { types[key]!.replacedInExtension.insert(swiftName(base, l)) }
        let isOpen = isOpenInExtension(n.modifiers, n)
        if isOverride(n.modifiers) || isOpen, let e = extensionAround(n) {
            // A parameter that the app leaves nameless gets a name here, as it's passed on.
            var signature = n.signature
            signature.parameterClause.parameters = FunctionParameterListSyntax(signature.parameterClause.parameters.enumerated().map { i, p in
                guard (p.secondName ?? p.firstName).text == "_" else { return p }
                var named = p
                named.firstName = .identifier(p.firstName.text, trailingTrivia: .space); named.secondName = .identifier("_sim\(i)")
                return named
            })
            let arguments = signature.parameterClause.parameters.map { p -> String in
                let name = (p.secondName ?? p.firstName).text, type = p.type.trimmedDescription
                return (p.firstName.text == "_" ? "" : p.firstName.text + ": ") + (type.hasPrefix("inout ") ? "&" : "") + name + (type.contains("@autoclosure") ? "()" : "")
            }
            let effects = n.signature.effectSpecifiers, call = (effects?.throwsClause != nil ? "try " : "") + (effects?.asyncSpecifier != nil ? "await " : "")
            let head = n.name.trimmedDescription + (n.genericParameterClause?.trimmedDescription ?? "") + signature.trimmedDescription + " " + (n.genericWhereClause?.trimmedDescription ?? "")
            if isOpen {
                types[key]!.opened.append((swiftName(base, l), "\(lead(e, n.attributes, n.modifiers)) func \(head.replacingOccurrences(of: "\n", with: " ")) { \(call)\(original)\(base)(\(arguments.joined(separator: ", "))) }", condition(n), []))
            } else if effects?.asyncSpecifier == nil, effects?.throwsClause == nil {
                let given = arguments.enumerated().map { i, a in a.contains(": ") ? a.components(separatedBy: ": ")[0] + ": a(\(i))" : "a(\(i))" }.joined(separator: ", ")
                let r = n.signature.returnClause?.type.trimmedDescription ?? "Void", returns = r != "Void" && r != "()"
                extend(key, n, "\"\(swiftName(base, l))\") { o, a in \(returns ? "return " : "")o.\(overridden(path, base))(\(given))\(returns ? "" : "; return nil") }")
            }
            if !isOpen { types[key]!.overrides.append((swiftName(base, l), "\(lead(e, n.attributes, n.modifiers)) func \(head.replacingOccurrences(of: "\n", with: " ")) { \(call)\(overridden(path, base))(\(arguments.joined(separator: ", "))) }", condition(n))) }
        }
        if isOverride(n.modifiers), extensionAround(n) == nil { types[key]!.replaced.insert(swiftName(base, l)) }
        // The methods of a delegate are Objective-C's without saying so, so that a class of the app can override them where an extension has them.
        if !isOverride(n.modifiers), !n.modifiers.contains(where: { ["static", "class", "private", "fileprivate"].contains($0.name.text) }),
           extensionAround(n)?.inheritanceClause?.inheritedTypes.contains(where: { $0.type.trimmedDescription.hasPrefix("UI") && ["Delegate", "DataSource"].contains(where: $0.type.trimmedDescription.hasSuffix) }) == true { types[key]!.added.insert(swiftName(base, l)) }
        if isObjC(n.attributes), !isUnavailable(n), argument(of: n.attributes, "nonobjc") == nil, argument(of: n.attributes, "NSManaged") == nil, n.signature.effectSpecifiers?.asyncSpecifier == nil, n.genericParameterClause == nil,
           !n.signature.parameterClause.parameters.contains(where: { $0.type.trimmedDescription.hasPrefix("inout") || $0.type.trimmedDescription.contains("->") }) {
            if extensionAround(n) != nil, !isOverride(n.modifiers) { types[key]!.added.insert(swiftName(base, l)) }
            let given = argument(of: n.attributes, "objc") ?? ""
            let r = n.signature.returnClause?.type.trimmedDescription ?? "Void"
            // Objective-C gets an error through one more argument.
            let throwing = n.signature.effectSpecifiers?.throwsClause != nil, plain = objcName(base, l)
            types[key]!.actions.append(Function(name: base, selector: !given.isEmpty ? given : !throwing ? plain : l.isEmpty ? plain + "AndReturnError:" : plain + "error:", labels: l, returnsValue: r != "Void" && r != "()",
                                                isStatic: n.modifiers.contains { ["static", "class"].contains($0.name.text) }, condition: condition(n),
                                                types: n.signature.parameterClause.parameters.map { $0.ellipsis == nil ? argumentType($0.type) : "" }, canThrow: throwing))
        }
        let r = n.signature.returnClause?.type.trimmedDescription ?? "Void"
        if !isOverride(n.modifiers), !isUnavailable(n), n.genericParameterClause == nil, n.signature.effectSpecifiers?.asyncSpecifier == nil, n.signature.effectSpecifiers?.throwsClause == nil,
           !n.modifiers.contains(where: { ["static", "class", "private", "fileprivate"].contains($0.name.text) }),
           !n.signature.parameterClause.parameters.contains(where: { $0.ellipsis != nil || $0.type.trimmedDescription.hasPrefix("inout") || $0.type.trimmedDescription.contains("->") }) {
            types[key]!.late.append(Function(name: base, selector: "?" + told, labels: l, returnsValue: r != "Void" && r != "()", isStatic: false, condition: condition(n), types: n.signature.parameterClause.parameters.map { argumentType($0.type) }))
        }
        return .skipChildren
    }
    override func visit(_ n: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        guard !path.isEmpty else { return .skipChildren }
        let key = path.joined(separator: ".")
        for b in n.bindings {
            guard let id = b.pattern.as(IdentifierPatternSyntax.self)?.identifier.text else { continue }
            types[key, default: TypeInfo()].names.insert(id)
            if isOverride(n.modifiers) {
                if extensionAround(n) != nil { types[key]!.replacedInExtension.insert(id) } else { types[key]!.replaced.insert(id) }
            } else if extensionAround(n) != nil, isObjC(n.attributes), b.typeAnnotation != nil, b.accessorBlock != nil { types[key]!.added.insert(id) }
            if n.bindings.count == 1, isOpenInExtension(n.modifiers, n), let e = extensionAround(n), let type = b.typeAnnotation?.trimmedDescription, let block = b.accessorBlock {
                var settable = false, plain = true
                if case .accessors(let list) = block.accessors {
                    settable = list.contains { $0.accessorSpecifier.text == "set" }
                    plain = list.allSatisfy { ["get", "set"].contains($0.accessorSpecifier.text) && $0.effectSpecifiers == nil }
                }
                if plain { types[key]!.opened.append((id, "\(lead(e, n.attributes, n.modifiers)) var \(id)\(type) { \(settable ? "get { \(original)\(id) } set { \(original)\(id) = newValue }" : original + id) }", condition(n), [])) }
            }
            if isOverride(n.modifiers), let e = extensionAround(n), let type = b.typeAnnotation?.trimmedDescription {
                var settable = false
                if case .accessors(let list)? = b.accessorBlock?.accessors { settable = list.contains { $0.accessorSpecifier.text == "set" } }
                let own = overridden(path, id)
                if let observers = observers(b) {
                    let calls = observers.map { "\($0.accessorSpecifier.text) { \(own)_\($0.accessorSpecifier.text)(\($0.accessorSpecifier.text == "didSet" ? "oldValue" : "newValue")) }" }
                    extend(key, n, "\"\(id)\") { o, _ in return o.\(id) }")
                    types[key]!.overrides.append((id, "\(lead(e, n.attributes, n.modifiers)) var \(id)\(type) { \(calls.joined(separator: " ")) }", condition(n)))
                    continue
                }
                let body = settable ? "get { \(own) } set { \(own) = newValue }" : own
                extend(key, n, "\"\(id)\") { o, _ in return o.\(own) }")
                types[key]!.overrides.append((id, "\(lead(e, n.attributes, n.modifiers)) var \(id)\(type) { \(body) }", condition(n)))
            }
            if isOverride(n.modifiers), extensionAround(n) == nil { types[key]!.replaced.insert(id) }
            if argument(of: n.attributes, "objc") != nil, extensionAround(n) != nil, !isOverride(n.modifiers) { types[key]!.added.insert(id) }
            // Stored @objc properties can be set by their name as well: animations and key-value coding do.
            let stored = b.accessorBlock == nil || observers(b) != nil, limited = n.modifiers.contains { ["static", "class", "override"].contains($0.name.text) || $0.detail?.detail.text == "set" }
            let named = n.bindingSpecifier.text == "var" && argument(of: n.attributes, "objc") != nil && argument(of: n.attributes, "NSManaged") == nil && stored && !limited
            if named { types[key]!.values.append(id) }  // read by animations of layers
            if named || argument(of: n.attributes, "IBOutlet") != nil || argument(of: n.attributes, "IBInspectable") != nil { types[key]!.outlets.append(id) }
        }
        return .skipChildren
    }
    override func visit(_ n: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
        if !path.isEmpty { types[path.joined(separator: "."), default: TypeInfo()].hasInit = true; types[path.joined(separator: ".")]!.names.insert(swiftName("init", labels(n.signature.parameterClause)))
            let isPlain = n.signature.parameterClause.parameters.isEmpty && n.signature.effectSpecifiers == nil && n.optionalMark == nil && n.genericParameterClause == nil
            if isPlain, argument(of: n.attributes, "objc") != nil, !n.modifiers.contains(where: { $0.name.text == "override" }) { types[path.joined(separator: ".")]!.hasOwnInit = true }
        }
        return .skipChildren
    }
}

/// The `willSet` and `didSet` of a property that has nothing else.
func observers(_ b: PatternBindingSyntax) -> [AccessorDeclSyntax]? {
    guard case .accessors(let list)? = b.accessorBlock?.accessors, !list.isEmpty, list.allSatisfy({ ["willSet", "didSet"].contains($0.accessorSpecifier.text) }) else { return nil }
    return Array(list)
}

func takesFont(_ s: FunctionSignatureSyntax) -> Bool { s.parameterClause.parameters.contains { $0.type.trimmedDescription == "CTFont" } }
/// What a function gives back in its own `return`s, and whether some of them stand behind a question about the version of iOS.
final class Returns: SyntaxVisitor {
    var values: [ExprSyntax] = [], dependOnVersion = false
    override func visit(_ n: ReturnStmtSyntax) -> SyntaxVisitorContinueKind {
        if let e = n.expression { values.append(e) }
        var up = n.parent
        while let p = up, !dependOnVersion {
            if let i = p.as(IfExprSyntax.self) { dependOnVersion = Self.asksVersion(i.conditions) } else if let g = p.as(GuardStmtSyntax.self) { dependOnVersion = Self.asksVersion(g.conditions) }
            up = p.is(CodeBlockItemListSyntax.self) || p.is(CodeBlockItemSyntax.self) || p.is(CodeBlockSyntax.self) || p.is(ExpressionStmtSyntax.self) || p.is(IfExprSyntax.self) || p.is(GuardStmtSyntax.self) ? p.parent : nil
        }
        return .skipChildren
    }
    static func asksVersion(_ c: ConditionElementListSyntax) -> Bool { c.contains { $0.condition.is(AvailabilityConditionSyntax.self) || $0.trimmedDescription.contains("_SimIOS.runs(") } }
    override func visit(_ n: ClosureExprSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
    override func visit(_ n: FunctionDeclSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
    override func visit(_ n: AccessorBlockSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
}

/// Second pass: the edits to one file.
final class PrivateTypes: SyntaxVisitor {
    var names: Set<String> = [], nested: Set<String> = []
    private func add(_ m: DeclModifierListSyntax, _ name: TokenSyntax) -> SyntaxVisitorContinueKind {
        if m.contains(where: { ["private", "fileprivate"].contains($0.name.text) }) {
            names.insert(name.text)
            if name.parent?.parent?.is(MemberBlockItemSyntax.self) == true { nested.insert(name.text) }
        }
        return .visitChildren
    }
    override func visit(_ n: StructDeclSyntax) -> SyntaxVisitorContinueKind { add(n.modifiers, n.name) }
    override func visit(_ n: ClassDeclSyntax) -> SyntaxVisitorContinueKind { add(n.modifiers, n.name) }
    override func visit(_ n: EnumDeclSyntax) -> SyntaxVisitorContinueKind { add(n.modifiers, n.name) }
    override func visit(_ n: ActorDeclSyntax) -> SyntaxVisitorContinueKind { add(n.modifiers, n.name) }
    override func visit(_ n: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind { add(n.modifiers, n.name) }
    override func visit(_ n: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind { add(n.modifiers, n.name) }
}
/// Classes of Apple's for any thread that apps inherit from, with the initializers that a subclass inherits
struct Inherited { var labels: String, line: String, call: String, isRequired = false }
let freeClasses: [String: [Inherited]] = {
    let plain = Inherited(labels: "", line: "init()", call: "super.init()")
    let coder = Inherited(labels: "coder", line: "init?(coder: NSCoder)", call: "super.init(coder: coder)", isRequired: true)
    var all = ["CIFilter": [plain], "Operation": [plain], "ValueTransformer": [], "NSManagedObject": [], "URLProtocol": [], "CIImageProcessorKernel": []]
    for name in ["", "Transform", "Text", "Scroll", "Tiled", "Gradient", "Replicator", "Shape", "Emitter"] {
        all["CA\(name)Layer"] = [plain, Inherited(labels: "layer", line: "init(layer: Any)", call: "super.init(layer: layer)"), coder]
    }
    return all
}()
final class Rewriter: SyntaxVisitor {
    var edits: [(Range<Int>, String)] = []
    var path: [String] = []
    let module: [String: TypeInfo], framework: [String: [String: String]]
    var uses = false, usesErrorKeys = false
    let declared: Set<String>
    /// Parameters and variables of the type NSTextStorage.
    var storages: Set<String> = []
    init(_ module: [String: TypeInfo], _ declared: Set<String>, _ framework: [String: [String: String]]) { self.module = module; self.declared = declared; self.framework = framework; super.init(viewMode: .sourceAccurate) }

    private func blank(_ n: some SyntaxProtocol) { edits.append((range(n), "")) }
    /// Swift 6.3 gives up on `isOn ? model.open(path:) : nil` in a view when the function wanted is on the main actor. With `.none` it doesn't.
    override func visit(_ n: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
        edits += protocolNumber(n, imports)
        return .visitChildren
    }
    override func visit(_ n: NilLiteralExprSyntax) -> SyntaxVisitorContinueKind {
        guard let all = n.parent?.as(ExprListSyntax.self), let i = all.index(of: ExprSyntax(n)), i != all.startIndex,
              let choice = all[all.index(before: i)].as(UnresolvedTernaryExprSyntax.self),
              let method = choice.thenExpression.as(MemberAccessExprSyntax.self), method.base != nil, method.declName.argumentNames != nil else { return .visitChildren }
        edits.append((range(n), ".none"))
        return .visitChildren
    }
    /// Properties that hold a class are known before the first method: some stand below it.
    override func visit(_ n: SourceFileSyntax) -> SyntaxVisitorContinueKind {
        func look(_ members: MemberBlockItemListSyntax) {
            for m in members {
                if let v = m.decl.as(VariableDeclSyntax.self) {
                    for b in v.bindings { if let t = b.typeAnnotation?.type.trimmedDescription, t.contains(".Type"), let v = viewType(t) { viewTypes[b.pattern.trimmedDescription] = v } }
                } else if let inner = m.decl.asProtocol(DeclGroupSyntax.self) { look(inner.memberBlock.members) }
            }
        }
        for s in n.statements { if let d = s.item.asProtocol(DeclGroupSyntax.self) { look(d.memberBlock.members) } }
        return .visitChildren
    }

    override func visit(_ n: AttributeSyntax) -> SyntaxVisitorContinueKind {
        let name = n.attributeName.trimmedDescription
        if removed.contains(name) { blank(n); return .skipChildren }
        // Such a property is for Interface Builder alone, which sets it by name
        if name == "available", n.arguments?.trimmedDescription.contains("unavailable") == true, let v = n.parent?.parent?.as(VariableDeclSyntax.self), argument(of: v.attributes, "IBInspectable") != nil { blank(n); return .skipChildren }
        // Macros of the CoreData module in frameworks/. One macro can't serve both properties and functions.
        // An app's own animatable property of a layer. The layer keeps the value.
        if name == "NSManaged", let v = n.parent?.parent?.as(VariableDeclSyntax.self), let b = v.bindings.first, let type = b.typeAnnotation?.type, isLayer {
            blank(n)
            let key = "\"\(b.pattern.trimmedDescription)\"", end = b.endPositionBeforeTrailingTrivia.utf8Offset
            edits.append((end..<end, " { get { UIKit::_simLayerValue(self, \(key)) as \(type.trimmedDescription) } set { UIKit::_simSetLayerValue(self, newValue as \(type.trimmedDescription), \(key)) } }"))
        } else if name == "NSManaged" { edits.append((range(n), n.parent?.parent?.is(FunctionDeclSyntax.self) == true ? "@_NSManagedFunction" : "@_NSManaged")) }
        if name == "UIApplicationMain" { edits.append((range(n), "@main")) }
        // Apple's newest SwiftUI has a macro of this name, which a view's own type of the same name doesn't hide
        if name == "State", hasOwnState(n) { edits.append((range(n.attributeName), "SwiftUI.State")) }
        return .visitChildren
    }
    private func hasOwnState(_ n: AttributeSyntax) -> Bool {
        var around = n.parent
        while let p = around {
            if let members = p.as(MemberBlockItemListSyntax.self), members.contains(where: { m in
                (m.decl.as(EnumDeclSyntax.self)?.name ?? m.decl.as(StructDeclSyntax.self)?.name ?? m.decl.as(ClassDeclSyntax.self)?.name ?? m.decl.as(TypeAliasDeclSyntax.self)?.name)?.text == "State"
            }) { return true }
            around = p.parent
        }
        return false
    }
    /// Swift 6.4 leaves private variables that have a value out of the initializer that a structure gets by itself. Before, one of them made
    /// that initializer private. So such a variable loses the word, or becomes fileprivate when its type is private to the file.
    /// Gives what to write in its place.
    private func insteadOfPrivate(_ v: VariableDeclSyntax) -> String? {
        guard v.bindingSpecifier.text == "var", v.attributes.isEmpty, v.modifiers.count == 1, let members = v.parent?.parent?.as(MemberBlockItemListSyntax.self) ?? v.parent?.as(MemberBlockItemSyntax.self)?.parent?.as(MemberBlockItemListSyntax.self),
              members.parent?.parent?.is(StructDeclSyntax.self) == true, !members.contains(where: { $0.decl.is(InitializerDeclSyntax.self) }),
              v.bindings.allSatisfy({ $0.initializer != nil && $0.accessorBlock == nil }) else { return nil }
        // Only a structure that takes values from outside is made by its own initializer
        let takes = members.contains { m in
            guard let o = m.decl.as(VariableDeclSyntax.self), !o.modifiers.contains(where: { ["private", "fileprivate", "static", "lazy"].contains($0.name.text) }), !["Environment", "EnvironmentObject", "State", "Query"].contains(where: { argument(of: o.attributes, $0) != nil }) else { return false }
            return o.bindings.contains { $0.accessorBlock == nil && !(o.bindingSpecifier.text == "let" && $0.initializer != nil) }
        }
        guard takes else { return nil }
        let words = Set(v.bindings.tokens(viewMode: .sourceAccurate).map(\.text))
        let calls = v.bindings.contains { b in guard let f = b.initializer?.value.as(FunctionCallExprSyntax.self)?.calledExpression.trimmedDescription else { return false }; return f.first?.isLowercase == true }
        let hidden = words.intersection(privateTypes(v))
        if calls { return nil }
        return hidden.isEmpty ? "" : hidden.isDisjoint(with: nestedTypes) ? "fileprivate" : nil
    }
    private var hiddenTypes: Set<String>?, nestedTypes: Set<String> = []
    private func privateTypes(_ n: some SyntaxProtocol) -> Set<String> {
        if let hiddenTypes { return hiddenTypes }
        let finder = PrivateTypes(viewMode: .sourceAccurate)
        finder.walk(n.root)
        hiddenTypes = finder.names; nestedTypes = finder.nested
        return finder.names
    }
    /// In a generic type, private classes without actions stay private, and what is next to them with them.
    private func allStayPrivate(beside d: Syntax) -> Bool {
        // A type's own name is on the path by the time its modifiers are read, and the question is about the type around it.
        let isOnPath = d.is(StructDeclSyntax.self) || d.is(EnumDeclSyntax.self) || d.is(ClassDeclSyntax.self) || d.is(ActorDeclSyntax.self)
        let here = (isOnPath ? path.dropLast() : path[...]).joined(separator: ".")
        return isGeneric(here, module) && !module.contains { $0.key.hasPrefix(here + ".") && $0.value.needsTable && !$0.value.staysPrivate }
    }
    override func visit(_ n: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
        if !isOverride(n.modifiers) { edits += bothFonts("init", n.signature, n.body) }
        // For the same reason, a managed object can't take back an initializer. Without this one it inherits Core Data's.
        if module[path.joined(separator: ".")]?.parent.hasSuffix("NSManagedObject") == true, isUnavailable(n), [[], ["context"]].contains(labels(n.signature.parameterClause)) {
            edits.append((range(n), String(repeating: "\n", count: n.trimmedDescription.filter { $0 == "\n" }.count))); return .skipChildren
        }
        return .visitChildren
    }
    override func visit(_ n: DeclModifierSyntax) -> SyntaxVisitorContinueKind {
        if n.name.text == "private", n.detail == nil, let v = n.parent?.parent?.as(VariableDeclSyntax.self), let other = insteadOfPrivate(v) {
            if other.isEmpty { blank(n) } else { edits.append((range(n.name), other)) }
            return .visitChildren
        }
        if n.name.text == "dynamic" { blank(n) }
        // Swift's own importer lets `override weak var` replace UIKit's weak properties. Here those hold their object weakly themselves.
        if n.name.text == "weak", let v = n.parent?.parent?.as(VariableDeclSyntax.self), isOverride(v.modifiers) { blank(n) }
        // Managed object classes are made by their entity's name, which needs an initializer that every subclass has
        // UndoManager's own one is in an extension.
        if n.name.text == "override", let f = n.parent?.parent?.as(FunctionDeclSyntax.self), f.name.text == "registerUndo", labels(f.signature.parameterClause) == ["withTarget", "selector", "object"] { edits.append((range(n), "")) }
        if n.name.text == "override", let i = n.parent?.parent?.as(InitializerDeclSyntax.self), [["entity", "insertInto"], ["request", "cachedResponse", "client"]].contains(labels(i.signature.parameterClause)) { edits.append((range(n), "required")) }
        if ["private", "fileprivate"].contains(n.name.text), let i = n.parent?.parent?.as(InitializerDeclSyntax.self), isOverride(i.modifiers), labels(i.signature.parameterClause) == ["entity", "insertInto"] { blank(n) }
        // A class below may stop being private, and its members can use the private types next to it
        if n.name.text == "private", n.detail == nil, !path.isEmpty, let d = n.parent?.parent, !allStayPrivate(beside: d), d.is(TypeAliasDeclSyntax.self) || d.is(StructDeclSyntax.self) || d.is(EnumDeclSyntax.self) || d.is(ProtocolDeclSyntax.self) { edits.append((range(n), "fileprivate")) }
        if n.name.text == "private", n.detail == nil, !path.isEmpty, let d = n.parent?.parent, !allStayPrivate(beside: d) {
            let c = d.as(ClassDeclSyntax.self), t = c.flatMap { module[path.joined(separator: ".")] ?? module[(path + [$0.name.text]).joined(separator: ".")] }
            if d.is(ActorDeclSyntax.self) || c != nil && t?.inherits != true && t?.actions.isEmpty != false { edits.append((range(n), "fileprivate")) }
        }
        // The table at the end of the file has to name the class. One without a table changes too, because the types next to it do.
        if n.name.text == "private", n.detail == nil, !path.isEmpty, let c = n.parent?.parent?.as(ClassDeclSyntax.self) {
            let t = module[path.joined(separator: ".")] ?? module[(path + [c.name.text]).joined(separator: ".")]
            let hasTable = t.map { $0.inherits || !$0.actions.isEmpty } ?? false
            if !hasTable && path.count > 1 && !allStayPrivate(beside: Syntax(c)) || hasTable && (path.last != c.name.text || path.count > 1) && !(t!.staysPrivate && isGeneric(path.joined(separator: "."), module)) { edits.append((range(n), "fileprivate")) }
        }
        return .visitChildren
    }
    override func visit(_ n: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        path.append(n.name.text)
        freeOverrides(n)
        if let parent = n.inheritanceClause?.inheritedTypes.first?.type, ["Bundle", "Foundation.Bundle"].contains(parent.trimmedDescription), !declared.contains("Bundle") {
            // Swift can't make subclasses of Linux's Bundle itself, see frameworks/Sources/_SubBundles. No bundle belongs to an actor.
            edits.append((range(parent), "_SubBundles._SubBundle"))
            if !defaults.contains("import _SubBundles\n") { defaults += "import _SubBundles\n" }
            if !n.modifiers.contains(where: { $0.name.text == "nonisolated" }), !n.attributes.trimmedDescription.contains("Actor") { let at = n.classKeyword.positionAfterSkippingLeadingTrivia.utf8Offset; edits.append((at..<at, "nonisolated ")) }
        }
        if var o = module[path.joined(separator: ".")]?.overrides, !o.isEmpty {
            // The two that UIKit asks for through a protocol, from an extension this time.
            let asked = Set(o.map(\.name)).intersection(["responds(to:)", "forwardingTarget(for:)"])
            let inBody = n.memberBlock.members.contains { $0.decl.as(FunctionDeclSyntax.self).map { isOverride($0.modifiers) && ["responds", "forwardingTarget"].contains($0.name.text) } ?? false }
            if !asked.isEmpty {
                for i in o.indices where asked.contains(o[i].name) { o[i].line = o[i].line.replacingOccurrences(of: #"^(.*?)\boverride "#, with: "$1", options: .regularExpression) }
                if !inBody { defaults += answering(path.joined(separator: "."), asked.contains("responds(to:)"), asked.contains("forwardingTarget(for:)")) }
            }
            let brace = n.memberBlock.rightBrace, at = brace.positionAfterSkippingLeadingTrivia.utf8Offset
            let first = n.memberBlock.members.isEmpty || brace.leadingTrivia.contains { if case .newlines = $0 { true } else { false } }
            let around = condition(n), plain = o.filter { $0.condition.isEmpty || $0.condition == around }
            edits.append((at..<at, (first ? "" : "; ") + plain.map(\.line).joined(separator: "; ") + " "
                // Extensions for another system, as in RichTextKit, which has one file for AppKit and one for UIKit
                + o.filter { !$0.condition.isEmpty && $0.condition != around }.map { "\n#if \($0.condition)\n\($0.line)\n#endif\n" }.joined()))
        }
        return .visitChildren
    }
    override func visitPost(_ n: ClassDeclSyntax) { path.removeLast() }
    /// A class of the main actor may override what Apple's Objective-C classes declare for any thread, such as a filter's `outputImage`. Swift refuses
    /// the same with a class written in Swift, as ours are. So these overrides belong to no actor, and their bodies run as the main actor's, unchecked as at Apple.
    private func freeOverrides(_ n: ClassDeclSyntax) {
        func has(_ m: DeclModifierListSyntax, _ name: String) -> Bool { m.contains { $0.name.text == name } }
        func actor(_ a: AttributeListSyntax) -> Bool { a.contains { $0.trimmedDescription == "@MainActor" } }
        let chain = [path.joined(separator: ".")] + ancestors(path.joined(separator: "."))
        guard !has(n.modifiers, "nonisolated"), mainActor || actor(n.attributes), let root = module[chain.last!]?.parent, !root.isEmpty else { return }
        let inits = freeClasses[String(root.split(separator: ".").last!)], own: Set = ["description", "debugDescription", "hash", "isEqual"]
        func wrap(_ body: CodeBlockItemListSyntax, _ type: String, throwing: Bool = false) {
            guard let first = body.first, let last = body.last else { return }
            let start = range(first).lowerBound, end = range(last).upperBound
            edits.append((start..<start, "\(throwing ? "try " : "")UIKit::_simMain { () \(throwing ? "throws " : "")-> \(type) in "))
            edits.append((end..<end, " }")); uses = true
        }
        func free(_ m: DeclModifierListSyntax, _ keyword: TokenSyntax) { let at = m.first.map { range($0).lowerBound } ?? range(keyword).lowerBound; edits.append((at..<at, "nonisolated ")) }
        var found: Set<String> = [], designated = false
        func look(_ members: MemberBlockItemListSyntax) {
            for m in members {
                if let f = m.decl.as(FunctionDeclSyntax.self), isOverride(f.modifiers), inits != nil || own.contains(f.name.text), !has(f.modifiers, "nonisolated"), !actor(f.attributes),
                   f.signature.effectSpecifiers?.asyncSpecifier == nil, let body = f.body {
                    free(f.modifiers, f.funcKeyword)
                    wrap(body.statements, f.signature.returnClause?.type.trimmedDescription ?? "Void", throwing: f.signature.effectSpecifiers?.throwsClause != nil)
                } else if let v = m.decl.as(VariableDeclSyntax.self), isOverride(v.modifiers), !has(v.modifiers, "nonisolated"), !actor(v.attributes), let b = v.bindings.first,
                          inits != nil || own.contains(b.pattern.trimmedDescription), let type = b.typeAnnotation?.type.trimmedDescription, let block = b.accessorBlock {
                    free(v.modifiers, v.bindingSpecifier)
                    switch block.accessors {
                    case .getter(let body): wrap(body, type)
                    case .accessors(let all): for a in all { if let body = a.body { wrap(body.statements, a.accessorSpecifier.text == "get" ? type : "Void", throwing: a.effectSpecifiers?.throwsClause != nil) } }
                    }
                } else if let i = m.decl.as(InitializerDeclSyntax.self), let inits {
                    if !has(i.modifiers, "convenience") { designated = true }
                    let name = i.signature.parameterClause.parameters.map(\.firstName.text).joined(separator: ":")
                    guard inits.contains(where: { $0.labels == name }) else { continue }
                    found.insert(name)
                    guard !has(i.modifiers, "nonisolated"), let body = i.body?.statements else { continue }
                    free(i.modifiers, i.initKeyword)
                    // What follows the parent's initializer may use the whole object.
                    if let at = body.firstIndex(where: { $0.trimmedDescription.contains("super.init(") || $0.trimmedDescription.contains("self.init(") }), body.index(after: at) != body.endIndex {
                        let rest = CodeBlockItemListSyntax(body[body.index(after: at)...])
                        if !rest.trimmedDescription.contains("return") { let start = range(body[body.index(after: at)]).lowerBound, end = range(body.last!).upperBound
                            edits.append((start..<start, "UIKit::_simMain { () -> Void in ")); edits.append((end..<end, " }")); uses = true }
                    }
                } else if let block = m.decl.as(IfConfigDeclSyntax.self) {
                    for c in block.clauses { if case .decls(let inner)? = c.elements { look(inner) } }
                }
            }
        }
        look(n.memberBlock.members)
        // The initializers that the class inherits are the main actor's otherwise.
        let access = has(n.modifiers, "public") || has(n.modifiers, "open") ? "public " : ""
        let more = (inits ?? []).filter { !found.contains($0.labels) && !(designated && $0.isRequired) }.map {
            "nonisolated \(access)\($0.isRequired ? "required" : "override") \($0.line) { \(designated ? "fatalError(\"\(path.last!) has no \($0.line)\")" : $0.call) }"
        }
        if !more.isEmpty { let at = range(n.memberBlock.leftBrace).upperBound; edits.append((at..<at, " " + more.joined(separator: "; ") + ";")) }
    }
    /// The class may belong to the main actor, where UIKit asks from.
    private func answering(_ type: String, _ responds: Bool, _ forwards: Bool) -> String {
        "extension \(type): @preconcurrency UIKit::_SIMAnswering { public func _simResponds(_ s: UIKit.Selector) -> Bool { \(responds ? "responds(to: s)" : "_simOwn(s)") }; public func _simTarget(_ s: UIKit.Selector) -> Any? { \(forwards ? "forwardingTarget(for: s)" : "nil") } }\n"
    }
    /// The app's classes that a class inherits from, from the nearest on.
    private func ancestors(_ name: String) -> [String] {
        var out: [String] = [], at = name
        while let parent = module[at]?.parent, !parent.isEmpty {
            let base = String(parent.prefix { $0 != "<" })
            guard let key = module[base]?.isClass == true ? base : module.keys.sorted().first(where: { $0.hasSuffix("." + base) && module[$0]!.isClass }), key != name, !out.contains(key) else { break }
            out.append(key); at = key
        }
        return out
    }
    private var isLayer: Bool {
        let here = path.joined(separator: "."), top = ancestors(here).last ?? here
        return module[top]?.parent.hasPrefix("CA") == true
    }
    /// An @objc method that the app adds in an extension of a class, UIKit's or its own, and that some of the app's own classes override: these classes,
    /// the ones furthest down first. Swift can't override it, so it asks for them itself.
    private func overriders(_ name: String) -> [String] {
        let owners = module.filter { $0.value.added.contains(name) }.map(\.key)
        guard !owners.isEmpty else { return [] }
        let ofUIKit = owners.contains(where: isFramework)
        return module.filter { $0.value.isClass && !$0.value.isGeneric && $0.value.replaced.contains(name) }
            .map { ($0.key, ancestors($0.key)) }.filter { c in ofUIKit || c.1.contains(where: owners.contains) }
            .sorted { ($0.1.count, $0.0) > ($1.1.count, $1.0) }.map(\.0)
            + (ofUIKit ? module.filter { isFramework($0.key) && $0.value.replacedInExtension.contains(name) }.map(\.key).sorted { (general.firstIndex(of: $0) ?? -1, $0) < (general.firstIndex(of: $1) ?? -1, $1) } : [])
    }
    /// UIKit's classes that others derive from, which are asked last.
    private let general = ["UIScrollView", "UIControl", "UIView", "UIViewController", "UIResponder"]
    /// `self.init()` in a class member that the app adds to one of UIKit's classes: an object of the class that is asked.
    private func selfMade(_ n: some SyntaxProtocol) -> String? {
        let here = path.joined(separator: ".")
        guard isFramework(here), viewType(here + ".Type") != nil else { return nil }
        var up = n.parent
        while let p = up {
            if let f = p.as(FunctionDeclSyntax.self) { return ofType(f.modifiers) ? "Self" : nil }
            if let v = p.as(VariableDeclSyntax.self), v.parent?.is(MemberBlockItemSyntax.self) == true { return ofType(v.modifiers) ? "Self" : nil }
            if p.is(InitializerDeclSyntax.self) { return nil }
            up = p.parent
        }
        return nil
    }
    /// The framework class whose extension has this method or property of the type, when that says it returns exactly this class
    private func madeHere(_ n: some SyntaxProtocol) -> String? {
        let here = path.joined(separator: ".")
        guard isFramework(here) else { return nil }
        var up = n.parent
        while let p = up {
            if let f = p.as(FunctionDeclSyntax.self) { return ofType(f.modifiers) && f.signature.returnClause?.type.trimmedDescription == here ? here : nil }
            if let v = p.as(VariableDeclSyntax.self), v.parent?.is(MemberBlockItemSyntax.self) == true {
                return ofType(v.modifiers) && v.bindings.first?.typeAnnotation?.type.trimmedDescription == here ? here : nil
            }
            if p.is(InitializerDeclSyntax.self) { return nil }
            up = p.parent
        }
        return nil
    }
    private func ofType(_ m: DeclModifierListSyntax) -> Bool { m.contains { $0.name.text == "class" || $0.name.text == "static" } }
    private func share(_ n: FunctionDeclSyntax) {
        guard !path.isEmpty, n.genericParameterClause == nil else { return }
        let base = n.name.text.trimmingCharacters(in: ["`"]), name = swiftName(base, labels(n.signature.parameterClause)), here = path.joined(separator: ".")
        let classes = overriders(name)
        guard !classes.isEmpty else { return }
        if isOverride(n.modifiers), classes.contains(here) {
            if extensionAround(n) == nil {  // else `rename` did it
                for m in n.modifiers where m.name.text == "override" { blank(m) }
                edits.append((range(n.name), overridden(path, base)))
            }
            supers.append((n.id, base, ancestors(here).first(where: classes.contains).map { overridden([$0], base) } ?? original + base))
        } else if extensionAround(n) != nil, isFramework(here) || module[here]?.added.contains(name) == true, !isOverride(n.modifiers) {
            // A parameter that the app leaves without a name gets one here, to pass it on
            var signature = n.signature, arguments: [String] = []
            signature.parameterClause.parameters = FunctionParameterListSyntax(n.signature.parameterClause.parameters.enumerated().map { i, p in
                var named = p, inner = (p.secondName ?? p.firstName).text
                if inner == "_" {
                    inner = "_simValue\(i)"
                    named.firstName = .identifier(p.firstName.text, trailingTrivia: .space)
                    named.secondName = .identifier(inner)
                }
                arguments.append((p.firstName.text == "_" ? "" : p.firstName.text + ": ") + inner)
                return named
            })
            let start = n.positionAfterSkippingLeadingTrivia.utf8Offset, words = n.modifiers.map(\.trimmedDescription).filter { $0 != "dynamic" }.joined(separator: " ")
            let meta = ofType(n.modifiers) ? ".Type" : "", effects = n.signature.effectSpecifiers
            let go = (effects?.throwsClause == nil ? "" : "try ") + (effects?.asyncSpecifier == nil ? "" : "await ")
            let asks = classes.filter { isFramework(here) || ancestors($0).contains(here) }.map { "if let o = self as? \($0)\(meta) { return \(go)o.\(overridden([$0], base))(\(arguments.joined(separator: ", "))) }; " }.joined()
            edits.append((start..<start, "\(words) func \(n.name.trimmedDescription)\(signature.trimmedDescription.replacingOccurrences(of: "\n", with: " ")) { \(asks)return \(go)\(original)\(base)(\(arguments.joined(separator: ", "))) }; "))
            edits.append((range(n.name), original + base))
        } else if extensionAround(n) != nil, isFramework(here), isOverride(n.modifiers), classes.contains(here) {
            supers.append((n.id, base, original + base))  // rename() does the rest
        }
    }
    /// The same for a computed property.
    private func share(_ n: VariableDeclSyntax, _ b: PatternBindingSyntax, _ id: TokenSyntax) {
        guard !path.isEmpty, n.bindings.count == 1, let type = b.typeAnnotation?.trimmedDescription, let block = b.accessorBlock else { return }
        let name = id.text.trimmingCharacters(in: ["`"]), here = path.joined(separator: "."), classes = overriders(name)
        var settable = false
        if case .accessors(let list) = block.accessors {
            settable = list.contains { $0.accessorSpecifier.text == "set" }
            guard list.contains(where: { $0.accessorSpecifier.text == "get" }) else { return }
        }
        guard !classes.isEmpty else { return }
        if isOverride(n.modifiers), classes.contains(here) {
            if extensionAround(n) == nil {
                for m in n.modifiers where m.name.text == "override" { blank(m) }
                edits.append((range(id), overridden(path, name)))
            }
            supers.append((n.id, name, ancestors(here).first(where: classes.contains).map { overridden([$0], name) } ?? original + name))
        } else if extensionAround(n) != nil, isFramework(here) || module[here]?.added.contains(name) == true, !isOverride(n.modifiers) {
            let start = n.positionAfterSkippingLeadingTrivia.utf8Offset, words = n.modifiers.map(\.trimmedDescription).filter { $0 != "dynamic" }.joined(separator: " ")
            let own = classes.filter { isFramework(here) || ancestors($0).contains(here) }
            let meta = ofType(n.modifiers) ? ".Type" : ""
            let get = own.map { "if let o = self as? \($0)\(meta) { return o.\(overridden([$0], name)) }; " }.joined() + "return \(original)\(name)"
            let set = own.map { "if let o = self as? \($0)\(meta) { o.\(overridden([$0], name)) = newValue; return }; " }.joined() + "\(original)\(name) = newValue"
            edits.append((start..<start, "\(words) var \(id.trimmedDescription)\(type) { get { \(get) }\(settable ? " set { \(set) }" : "") }; "))
            edits.append((range(id), original + name))
        }
    }
    private var supers: [(SyntaxIdentifier, String, String)] = []
    override func visitPost(_ n: VariableDeclSyntax) { if supers.last?.0 == n.id { supers.removeLast() } }
    override func visitPost(_ n: FunctionDeclSyntax) { if supers.last?.0 == n.id { supers.removeLast() } }
    /// An override in an extension gets another name. The class overrides the member and calls it.
    private func rename(_ name: TokenSyntax, _ modifiers: DeclModifierListSyntax, _ n: some SyntaxProtocol, _ whole: String) {
        if !isOverride(modifiers), extensionAround(n) != nil, modifiers.contains(where: { $0.name.text == "open" }), module[path.joined(separator: ".")]?.lifted.contains(whole) == true {
            edits.append((range(name), original + name.text.trimmingCharacters(in: ["`"])))
        }
        guard isOverride(modifiers), extensionAround(n) != nil, module[path.joined(separator: ".")]?.isClass == true || isFramework(path.joined(separator: "."))
                || ["description", "debugDescription"].contains(name.text) else { return }  // of a class of another framework, which keeps its own
        for m in modifiers where m.name.text == "override" { blank(m) }
        // NSObject's own belong to no actor, and an override in a class of the main actor doesn't either.
        if ["description", "debugDescription", "isEqual", "hash"].contains(name.text), !modifiers.contains(where: { $0.name.text == "nonisolated" }), let first = modifiers.first {
            edits.append((range(first).lowerBound..<range(first).lowerBound, "nonisolated "))
        }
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
    // Swift lets `some View` be another type for each version of iOS, but only where it knows the platform's versions, which isn't on Linux.
    private func eraseByVersion(_ type: TypeSyntax?, _ body: CodeBlockItemListSyntax?) {
        guard let type = type?.trimmedDescription, let body else { return }
        let wrapper: String
        if type == "some View" || type == "some SwiftUI.View" { wrapper = "AnyView(" } else if type == "some ToolbarContent" { wrapper = "SwiftUI._ToolbarList(" } else if type.hasPrefix("some AsyncSequence<") { wrapper = "FoundationAdditions._SimSequence(" } else { return }
        let r = Returns(viewMode: .sourceAccurate)
        r.walk(body)
        guard r.dependOnVersion else { return }
        for v in r.values { edits.append((range(v).lowerBound..<range(v).lowerBound, wrapper)); edits.append((range(v).upperBound..<range(v).upperBound, ")")) }
    }
    /// A cache with `func object<T: AnyObject>(…) -> T` that its neighbors ask for an MTLTexture. A protocol of
    /// Objective-C counts as a class there and one of Swift doesn't, so the function is written once more for the protocol.
    private func copyForMetal(_ n: FunctionDeclSyntax) {
        guard !path.isEmpty, n.body != nil, !isOverride(n.modifiers), n.genericWhereClause == nil, let clause = n.genericParameterClause, clause.parameters.count == 1,
              let one = clause.parameters.first, one.inheritedType?.trimmedDescription == "AnyObject", let members = n.parent?.parent?.as(MemberBlockItemListSyntax.self) else { return }
        let name = one.name.text, whole = n.trimmedDescription
        if whole.contains("#selector") || whole.contains("Unmanaged") || whole.contains("@objc") { return }
        var wanted = Set<String>()
        for case let f? in members.map({ $0.decl.as(FunctionDeclSyntax.self) }) where f.id != n.id && f.body?.description.contains("\(n.name.text)(") == true {
            for t in f.signature.tokens(viewMode: .sourceAccurate) where ["MTLTexture", "MTLBuffer", "MTLSamplerState", "MTLHeap", "MTLLibrary", "MTLFunction", "MTLComputePipelineState", "MTLRenderPipelineState", "MTLDepthStencilState"].contains(t.text) { wanted.insert(t.text) }
        }
        for type in wanted.sorted() {
            var text = ""
            for t in n.tokens(viewMode: .sourceAccurate) {
                if t.position >= clause.position, t.endPosition <= clause.endPosition { continue }
                text += t.leadingTrivia.description + (t.text == name ? "(any \(type))" : t.text) + t.trailingTrivia.description
            }
            defaults += "extension \(path.joined(separator: ".")) {\n\(text)\n}\n"
        }
    }
    override func visit(_ n: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        // LinkPresentation comes after UIKit, so a share sheet's provider has nothing to override there.
        if n.name.text == "activityViewControllerLinkMetadata" { for m in n.modifiers where m.name.text == "override" { blank(m) } }
        eraseByVersion(n.signature.returnClause?.type, n.body?.statements)
        if extensionAround(n) == nil || !isOverride(n.modifiers) { edits += bothFonts(n.name.text, n.signature, n.body) }
        rename(n.name, n.modifiers, n, swiftName(n.name.text.trimmingCharacters(in: ["`"]), labels(n.signature.parameterClause)))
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
        // An observer by key path that derives from NSObject, where Linux Foundation has nothing to override.
        if n.name.text == "observeValue", isOverride(n.modifiers), labels(n.signature.parameterClause) == ["forKeyPath", "of", "change", "context"],
           let c = n.parent?.parent?.parent?.parent?.as(ClassDeclSyntax.self), let parents = c.inheritanceClause {
            let here = path.joined(separator: "."), above = ancestors(here), base = module[above.last ?? here]?.parent ?? ""
            if base == "NSObject" || base == "Foundation.NSObject", !above.contains(where: { module[$0]!.replaced.contains(swiftName("observeValue", ["forKeyPath", "of", "change", "context"])) }) {
                for m in n.modifiers where m.name.text == "override" { blank(m) }
                let end = parents.inheritedTypes.last!.endPositionBeforeTrailingTrivia.utf8Offset
                edits.append((end..<end, ", UIKit::_SIMKeyPathObserver"))
                supers.append((n.id, "observeValue", "_simUnobserved"))
                if !defaults.contains("import UIKit\n") { defaults += "import UIKit\n" }
            }
        }
        // The same for what an object in a storyboard does once it's there. UIKit calls it through the class's table: see wakes().
        if n.name.text == "awakeFromNib", isOverride(n.modifiers), n.signature.parameterClause.parameters.isEmpty, n.parent?.parent?.parent?.parent?.is(ClassDeclSyntax.self) == true {
            let here = path.joined(separator: ".")
            if wakes(here), !ancestors(here).contains(where: { module[$0]!.replaced.contains("awakeFromNib()") }) {
                for m in n.modifiers where m.name.text == "override" { blank(m) }
                supers.append((n.id, "awakeFromNib", "_simAwoke"))
                if !defaults.contains("import UIKit\n") { defaults += "import UIKit\n" }
            }
        }
        // NSObject's own on Apple's platforms. UIKit asks these through a protocol here.
        if ["responds(to:)", "forwardingTarget(for:)"].contains("\(n.name.text)(\(labels(n.signature.parameterClause).map { $0 + ":" }.joined()))"), isOverride(n.modifiers), let c = n.parent?.parent?.parent?.parent?.as(ClassDeclSyntax.self) {
            for m in n.modifiers where m.name.text == "override" { blank(m) }
            let all = c.memberBlock.members.compactMap { $0.decl.as(FunctionDeclSyntax.self) }.filter { isOverride($0.modifiers) && ["responds", "forwardingTarget"].contains($0.name.text) }
            if all.first?.id == n.id {
                let responds = all.contains { $0.name.text == "responds" }, forwards = all.contains { $0.name.text == "forwardingTarget" }
                defaults += answering(path.joined(separator: "."), responds, forwards)
            }
        }
        share(n)
        // Foundation for Linux compares numbers itself, so an app's own `<` for NSNumber (SwiftyJSON has one) is ambiguous. Foundation's stays.
        if n.name.text == "<", n.signature.parameterClause.parameters.map({ $0.type.trimmedDescription }) == ["NSNumber", "NSNumber"], n.parent?.parent?.parent?.is(SourceFileSyntax.self) == true {
            edits.append((range(n.name), "_simIsLess"))
        }
        copyForMetal(n)
        let r = n.signature.returnClause?.type.trimmedDescription ?? "Void"
        return fill(n, n.attributes, n.modifiers, "func \(n.name.trimmedDescription)\(n.signature.trimmedDescription)", r != "Void" && r != "()" ? "_simMissing(); return _simNothing()" : "")
    }
    /// Key-value observing: a stored property that is `dynamic` tells about each change. See PropertyWatching.swift in frameworks/.
    private func tellWatchers(_ n: VariableDeclSyntax) {
        guard n.bindingSpecifier.text == "var", n.modifiers.contains(where: { $0.name.text == "dynamic" }), n.parent?.parent?.parent?.parent?.is(ClassDeclSyntax.self) == true,
              !n.modifiers.contains(where: { ["static", "class", "override", "lazy"].contains($0.name.text) }), argument(of: n.attributes, "NSManaged") == nil else { return }
        for b in n.bindings {
            guard let id = b.pattern.as(IdentifierPatternSyntax.self)?.identifier.text.trimmingCharacters(in: ["`"]) else { continue }
            let given = argument(of: n.attributes, "objc") ?? "", name = given.isEmpty ? id : given
            // Key paths know the name in Swift, and strings the one in Objective-C.
            func call(_ old: String) -> String { Set([id, name]).sorted().map { "_simChanged(self, \"\($0)\", \(old))" }.joined(separator: "; ") }
            if b.accessorBlock == nil {
                let end = b.endPositionBeforeTrailingTrivia.utf8Offset
                edits.append((end..<end, " { didSet { \(call("oldValue")) } }"))
            } else if let observers = observers(b) {
                if let o = observers.first(where: { $0.accessorSpecifier.text == "didSet" }), let body = o.body {
                    let start = body.leftBrace.endPositionBeforeTrailingTrivia.utf8Offset  // after the app's own code
                    edits.append((start..<start, " defer { \(call(o.parameters?.name.text ?? "oldValue")) };"))
                } else {
                    let end = b.accessorBlock!.rightBrace.positionAfterSkippingLeadingTrivia.utf8Offset
                    edits.append((end..<end, " didSet { \(call("oldValue")) } "))
                }
            }
        }
    }
    /// Swift 6.3 crashes over a default argument that names a `@concurrent` function, as in `calculate: @escaping Calculate = Router.calculate`. Not with parentheses around it.
    override func visit(_ n: FunctionParameterSyntax) -> SyntaxVisitorContinueKind {
        if let value = n.defaultValue?.value.as(MemberAccessExprSyntax.self), let base = value.base?.as(DeclReferenceExprSyntax.self), base.baseName.text.first?.isUppercase == true || base.baseName.text == "Self",
           n.type.as(AttributedTypeSyntax.self)?.attributes.contains(where: { $0.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "escaping" }) == true {
            let at = range(value); edits.append((at.lowerBound..<at.lowerBound, "(")); edits.append((at.upperBound..<at.upperBound, ")"))
        }
        return .visitChildren
    }
    /// A stored property for a timer or another source of Dispatch. Apple's are Sendable, so also a `deinit` may cancel one; those of Swift for Linux are not.
    private func isDispatchSource(_ n: VariableDeclSyntax, _ b: PatternBindingSyntax) -> Bool {
        guard let type = b.typeAnnotation?.type.trimmedDescription, type.contains("DispatchSource"), !type.contains("["), !type.contains("->"), b.accessorBlock == nil, n.bindings.count == 1,
              n.attributes.isEmpty, n.parent?.is(MemberBlockItemSyntax.self) == true,
              !n.modifiers.contains(where: { ["nonisolated", "lazy", "weak", "override"].contains($0.name.text) }) else { return false }
        let owner = n.parent?.parent?.parent?.parent
        return owner?.as(ClassDeclSyntax.self)?.attributes.isEmpty ?? owner?.as(ActorDeclSyntax.self)?.attributes.isEmpty ?? false
    }
    /// What NotificationCenter gives an observer, kept to be taken back in `deinit`. Apple's headers don't say whether that may be shared between
    /// tasks, so Swift 6 lets a `deinit` read it there. Linux's Foundation is written in Swift, and there it is an error.
    private func isObserverToken(_ n: VariableDeclSyntax, _ b: PatternBindingSyntax) -> Bool {
        guard b.typeAnnotation?.type.trimmedDescription.contains("NSObjectProtocol") == true, b.accessorBlock == nil, n.bindings.count == 1, n.bindingSpecifier.text == "var",
              let name = b.pattern.as(IdentifierPatternSyntax.self)?.identifier.text, let members = n.parent?.parent?.as(MemberBlockItemListSyntax.self),
              !n.modifiers.contains(where: { ["nonisolated", "lazy", "weak", "override", "static", "class"].contains($0.name.text) }),
              let owner = members.parent?.parent?.as(ClassDeclSyntax.self) else { return false }
        let wrappers = n.attributes.map { $0.trimmedDescription }
        guard wrappers.isEmpty && !owner.attributes.contains(where: { $0.trimmedDescription.hasPrefix("@Observable") }) || wrappers == ["@ObservationIgnored"] else { return false }
        return members.contains { $0.decl.as(DeinitializerDeclSyntax.self)?.body?.tokens(viewMode: .sourceAccurate).contains { $0.text == name } == true }
    }
    /// Newer compilers let any code read a constant such as `static let key = "k"` of a type that belongs to the main actor. Swift 6.3 asks for `nonisolated`.
    private func isPlainConstant(_ n: VariableDeclSyntax) -> Bool {
        guard n.bindingSpecifier.text == "let", n.modifiers.contains(where: { $0.name.text == "static" }), !n.modifiers.contains(where: { $0.name.text == "nonisolated" }), n.attributes.isEmpty else { return false }
        return n.bindings.allSatisfy { b in
            guard let value = b.initializer?.value, b.typeAnnotation.map({ ["String", "Int", "Double", "Bool", "CGFloat", "TimeInterval"].contains($0.type.trimmedDescription) }) ?? true else { return false }
            if let text = value.as(StringLiteralExprSyntax.self) { return text.representedLiteralValue != nil }
            return value.is(IntegerLiteralExprSyntax.self) || value.is(FloatLiteralExprSyntax.self) || value.is(BooleanLiteralExprSyntax.self)
        }
    }
    override func visit(_ n: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        tellWatchers(n)
        if isPlainConstant(n) { let at = range(n.bindingSpecifier).lowerBound; edits.append((at..<at, "nonisolated ")) }
        guard let b = n.bindings.first, let id = b.pattern.as(IdentifierPatternSyntax.self)?.identifier else { return .visitChildren }
        if isDispatchSource(n, b) || isObserverToken(n, b) { let start = range(n.bindingSpecifier).lowerBound; edits.append((start..<start, "nonisolated(unsafe) ")) }
        // UIKit's own weak properties are computed ones here, and Swift wants an override to be as strong as the original.
        if isOverride(n.modifiers), b.accessorBlock != nil { for m in n.modifiers where m.name.text == "weak" { blank(m) } }
        // `let window = delegate?.window`, which the code after it takes as optional twice
        if let value = b.initializer?.value { keepOptionalTwice(value, id.text, ["??", "!!", "?!"], n) }
        switch b.accessorBlock?.accessors {
        case .getter(let body): eraseByVersion(b.typeAnnotation?.type, body)
        case .accessors(let list): eraseByVersion(b.typeAnnotation?.type, list.first { $0.accessorSpecifier.text == "get" }?.body?.statements)
        case nil: break
        }
        // An override in an extension that only watches the property. The class watches it and calls these.
        if isOverride(n.modifiers), extensionAround(n) != nil, let type = b.typeAnnotation?.type, let block = b.accessorBlock, let observers = observers(b) {
            var from = n.positionAfterSkippingLeadingTrivia.utf8Offset
            for o in observers {
                guard let body = o.body else { continue }
                let kind = o.accessorSpecifier.text, value = o.parameters?.name.text ?? (kind == "didSet" ? "oldValue" : "newValue")
                edits.append((from..<body.positionAfterSkippingLeadingTrivia.utf8Offset, "func \(overridden(path, id.text))_\(kind)(_ \(value): \(type.trimmedDescription)) "))
                from = body.endPositionBeforeTrailingTrivia.utf8Offset
                if o.id != observers.last?.id { edits.append((from..<from, "; ")) }
                walk(body)
            }
            blank(block.rightBrace)
            return .skipChildren
        }
        rename(id, n.modifiers, n, id.text)
        share(n, b, id)
        for each in n.bindings { note(each.pattern, each.typeAnnotation, each.initializer) }
        guard isOptional(n.modifiers), let type = b.typeAnnotation?.trimmedDescription else { return .visitChildren }
        let settable = b.accessorBlock?.trimmedDescription.contains("set") ?? false
        return fill(n, n.attributes, n.modifiers, "var \(id.text)\(type)", "get { _simMissing(); return _simNothing() }\(settable ? " set {}" : "")")
    }

    // Objective-C finds methods of AnyClass and AnyObject by their name
    var classes: Set<String> = [], objects: Set<String> = [], objectTables: Set<String> = [], metatypes: Set<String> = []
    /// The type of a function's parameter that is used inside it.
    private func parameter(_ name: String, of n: some SyntaxProtocol) -> String? {
        var p = n.parent
        while let q = p {
            if let f = q.as(FunctionDeclSyntax.self), let found = f.signature.parameterClause.parameters.first(where: { ($0.secondName ?? $0.firstName).text == name }) { return found.type.trimmedDescription }
            p = q.parent
        }
        return nil
    }
    override func visit(_ n: ForStmtSyntax) -> SyntaxVisitorContinueKind {
        // `for key in keys as [AnyObject]`
        if let name = n.pattern.as(IdentifierPatternSyntax.self), n.sequence.trimmedDescription.hasSuffix(" as [AnyObject]") { objects.insert(name.identifier.text) }
        return .visitChildren
    }
    /// Whether the function around it has nothing but objects of any class as parameters.
    private func comparesObjects(_ n: some SyntaxProtocol) -> Bool {
        var p = n.parent
        while let q = p, !q.is(FunctionDeclSyntax.self) { p = q.parent }
        guard let all = p?.as(FunctionDeclSyntax.self)?.signature.parameterClause.parameters, !all.isEmpty else { return false }
        return all.allSatisfy { ["AnyObject", "AnyObject?"].contains($0.type.trimmedDescription) }
    }
    /// Variables that hold a class of UIKit's or one derived from it, and lists of such.
    var viewTypes: [String: String] = [:]
    private func viewType(_ text: String, list: Bool = false) -> String? {
        var t = Substring(text)
        while t.hasSuffix("?") || t.hasSuffix("!") || t.hasSuffix(")") { t = t.dropLast() }
        if list { guard t.hasPrefix("["), t.hasSuffix("]") else { return nil }; t = t.dropFirst().dropLast() }
        guard t.hasSuffix(".Type") else { return nil }
        t = t.dropLast(5)
        if let space = t.lastIndex(of: " ") { t = t[t.index(after: space)...] }
        guard (t.hasPrefix("UI") || t == "CALayer") && !t.contains(".") || isOwnView(String(t)) else { return nil }
        return String(t)
    }
    /// A class of this module that derives from a view, a controller or a layer.
    private func isOwnView(_ t: String) -> Bool {
        guard let key = module[t]?.isClass == true ? t : module.keys.sorted().first(where: { $0.hasSuffix("." + t) && module[$0]!.isClass }), !module[key]!.isGeneric else { return false }
        let base = module[ancestors(key).last ?? key]!.parent
        return isFramework(base) && (base == "CALayer" || base.hasPrefix("UI") && (base.hasSuffix("View") || base.hasSuffix("ViewController") || base.hasSuffix("Cell") || ["UIControl", "UIButton", "UILabel", "UITextField"].contains(base)))
    }
    /// The class that a generic parameter here stands for, as in `func register<T: Cell>(_ type: T.Type)`. Nil if there is no such parameter.
    private func genericParameter(_ name: String, of n: some SyntaxProtocol) -> String? {
        var p = n.parent
        while let q = p {
            let clause = q.as(FunctionDeclSyntax.self)?.genericParameterClause ?? q.as(ClassDeclSyntax.self)?.genericParameterClause ?? q.as(StructDeclSyntax.self)?.genericParameterClause ?? q.as(EnumDeclSyntax.self)?.genericParameterClause
            if let found = clause?.parameters.first(where: { $0.name.text == name }) { return found.inheritedType?.trimmedDescription ?? "" }
            p = q.parent
        }
        return nil
    }
    /// The type of what a class in a parameter makes: a view's class, or a generic parameter that stands for one.
    private func viewParameter(_ text: String, of n: some SyntaxProtocol) -> String? {
        guard let t = parameter(text, of: n) else { return nil }
        if let found = viewType(t) { return found }
        let name = t.replacingOccurrences(of: ".Type", with: "")
        return t.hasSuffix(".Type") && genericParameter(name, of: n).flatMap({ viewType($0 + ".Type") }) != nil ? name : nil
    }
    private func note(_ p: PatternSyntax, _ type: TypeAnnotationSyntax?, _ value: InitializerClauseSyntax?) {
        let name = p.trimmedDescription, t = type?.type.trimmedDescription ?? ""
        if ["AnyClass", "AnyClass!", "AnyObject.Type"].contains(t) { classes.insert(name) }
        if value?.value.trimmedDescription.hasSuffix(" NSObject.Type") == true { metatypes.insert(name) }
        if let v = viewType(t) ?? value.flatMap({ $0.value.is(FunctionCallExprSyntax.self) || $0.value.is(ClosureExprSyntax.self) ? nil : viewType($0.value.trimmedDescription) }) { viewTypes[name] = v }
        if let v = viewType(t, list: true) { viewTypes[name + "["] = v }
        if t.contains("AnyObject]") || value?.value.trimmedDescription.contains("AnyObject]") == true,
           [t, value?.value.trimmedDescription ?? ""].contains(where: { $0.replacingOccurrences(of: " ", with: "").contains(#/(as[?!]|^)\[String:AnyObject\](\?|\(\))?$/#) }) { objectTables.insert(name) }
        if t == "AnyObject" || value?.value.trimmedDescription.hasSuffix(" AnyObject") == true { objects.insert(name) }
    }
    override func visit(_ n: OptionalBindingConditionSyntax) -> SyntaxVisitorContinueKind {
        // `guard let window = delegate?.window` leaves one of the two.
        if let id = n.pattern.as(IdentifierPatternSyntax.self)?.identifier, let value = n.initializer?.value { keepOptionalTwice(value, id.text, ["?.", "!."], n) }
        // Apple's DateFormatter may have none of these. The one for Linux always has them, and then there is nothing to unwrap.
        if n.typeAnnotation == nil, let value = n.initializer?.value, let member = value.as(MemberAccessExprSyntax.self), member.declName.baseName.text.contains(#/^(very)?(short)?(standalone)?(month|weekday|quarter|era)Symbols$/#.ignoresCase()) {
            let end = range(value).upperBound
            edits.append((end..<end, " as [String]?"))
        }
        note(n.pattern, n.typeAnnotation, n.initializer); return .visitChildren
    }
    /// Objective-C asks any object for its items: `table["error"]?["code"]`, where the table holds AnyObject.
    override func visit(_ n: SubscriptCallExprSyntax) -> SyntaxVisitorContinueKind {
        if asksUnknownObject(n) {
            let start = range(n).lowerBound
            edits.append((start..<start, "_simItem("))
            edits.append((range(n.leftSquare), ", ")); edits.append((range(n.rightSquare), ")"))
        }
        // A class is an object of its own only in Objective-C: `registered[identifier] = cellClass`
        if objectTables.contains(n.calledExpression.trimmedDescription), let list = n.parent?.as(ExprListSyntax.self), list.count == 3, list.first?.id == n.id,
           list.dropFirst().first?.is(AssignmentExprSyntax.self) == true, let value = list.last?.as(DeclReferenceExprSyntax.self),
           let type = parameter(value.trimmedDescription, of: n), type.contains(#/(\.Type\)?|^AnyClass)[?!]?$/#) {
            let end = range(value).upperBound
            edits.append((end..<end, type.hasSuffix("?") || type.hasSuffix("!") ? ".map { $0 as AnyObject }" : " as AnyObject"))
        }
        if let optional = n.calledExpression.as(OptionalChainingExprSyntax.self), let inner = optional.expression.as(SubscriptCallExprSyntax.self),
           objectTables.contains(inner.calledExpression.trimmedDescription), let key = n.arguments.first?.expression, n.arguments.count == 1 {
            let at = range(inner)
            edits.append((at.lowerBound..<at.lowerBound, "("))
            edits.append((at.upperBound..<at.upperBound, " as? \(key.is(IntegerLiteralExprSyntax.self) ? "[Any]" : "[String: Any]"))"))
        }
        return .visitChildren
    }
    private static let textMethods = ["range": "of", "components": "separatedBy", "replacingOccurrences": "of", "substring": "with", "trimmingCharacters": "in", "character": "at"]
    private func keepOptionalTwice(_ value: ExprSyntax, _ name: String, _ marks: [String], _ n: some SyntaxProtocol) {
        guard isDelegatesWindow(value), marks.contains(where: { n.root.description.contains(name + $0) }) else { return }
        let place = range(value); edits.append((place.lowerBound..<place.lowerBound, "Optional(")); edits.append((place.upperBound..<place.upperBound, ")"))
    }
    /// An app delegate's window is optional twice on Apple's platforms, once because the delegate may not have the property.
    private func isDelegatesWindow(_ e: ExprSyntax) -> Bool {
        guard let m = e.as(MemberAccessExprSyntax.self), m.declName.baseName.text == "window", let base = m.base?.trimmedDescription else { return false }
        return base.hasSuffix("delegate?") || base.hasSuffix("delegate!") || base.contains(#/(^[a-z]\w*Delegate|Delegate\))[?!]?$/#)  // also a window scene's
    }
    /// With two marks behind it, as in `container.window??.rootViewController`, the window can only be a delegate's.
    private func isWindow(_ e: ExprSyntax) -> Bool { e.as(MemberAccessExprSyntax.self).map { $0.base != nil && $0.declName.baseName.text == "window" } ?? false }
    /// An optional member of a protocol, such as a text input's keyboardAppearance, is an optional on Apple's platforms: `case .dark?:`
    override func visit(_ n: SwitchExprSyntax) -> SyntaxVisitorContinueKind {
        if let member = n.subject.as(MemberAccessExprSyntax.self), member.base != nil, Self.textTraits.contains(member.declName.baseName.text),
           n.cases.contains(where: { $0.as(SwitchCaseSyntax.self)?.label.as(SwitchCaseLabelSyntax.self)?.caseItems.contains { $0.pattern.trimmedDescription.hasSuffix("?") } == true }) {
            let place = range(n.subject); edits.append((place.lowerBound..<place.lowerBound, "_optional(")); edits.append((place.upperBound..<place.upperBound, ")"))
        }
        return .visitChildren
    }
    private static let textTraits: Set = ["autocapitalizationType", "autocorrectionType", "spellCheckingType", "smartQuotesType", "smartDashesType", "smartInsertDeleteType", "keyboardType", "keyboardAppearance", "returnKeyType", "textContentType"]
    override func visit(_ n: OptionalChainingExprSyntax) -> SyntaxVisitorContinueKind {
        if let inner = n.expression.as(OptionalChainingExprSyntax.self), isDelegatesWindow(inner.expression) || isWindow(inner.expression) { edits.append((range(n.questionMark), "")) }
        if let member = n.expression.as(MemberAccessExprSyntax.self), member.base != nil, member.declName.baseName.text == "textInputView" {
            let start = range(n.expression).lowerBound; edits.append((start..<start, "_optional(")); edits.append((range(n.questionMark), ")?"))
        }
        return .visitChildren
    }
    override func visit(_ n: ForceUnwrapExprSyntax) -> SyntaxVisitorContinueKind {
        if let inner = n.expression.as(ForceUnwrapExprSyntax.self), isDelegatesWindow(inner.expression) || isWindow(inner.expression) { edits.append((range(n.exclamationMark), "")) }
        return .visitChildren
    }
    override func visit(_ n: MemberTypeSyntax) -> SyntaxVisitorContinueKind {
        if n.baseType.trimmedDescription == "Foundation", lateFoundation.contains(n.name.text) { edits.append((range(n.baseType), "FoundationAdditions")) }
        return .visitChildren
    }
    override func visit(_ n: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
        // This mode of the run loop is UIKit's, and apps use it with SwiftUI alone
        if n.declName.baseName.text == "tracking", n.base?.trimmedDescription == "RunLoop.Mode" || n.parent?.as(LabeledExprSyntax.self)?.label?.text == "in" { usesUIKitNames = true }
        guard let base = n.base else { return .visitChildren }
        let name = n.declName.baseName.text, text = base.trimmedDescription
        if text == "Foundation", lateFoundation.contains(name) { edits.append((range(base), "FoundationAdditions")) }
        if text == "ObjectiveC", name == "autoreleasepool" { edits.append((range(base).lowerBound..<range(n.declName).lowerBound, "")) }
        // Apple's compiler finds a number's value on AnyObject. SwiftyGif reads a GIF's delays that way.
        if ["floatValue", "doubleValue", "intValue", "boolValue"].contains(name), text.hasPrefix("unsafeBitCast("), base.as(FunctionCallExprSyntax.self)?.arguments.last?.expression.trimmedDescription == "AnyObject.self" {
            edits.append((range(base).lowerBound..<range(base).lowerBound, "(")); edits.append((range(base).upperBound..<range(base).upperBound, " as! NSNumber)"))
        }
        if text == "super", let s = supers.last, s.1 == name { edits.append((range(n.declName.baseName), s.2)) }
        // `item.responds(to: selector)`, where the function takes an AnyObject
        if ["responds", "perform"].contains(name), let c = n.parent?.as(FunctionCallExprSyntax.self), c.calledExpression.id == n.id, !text.hasSuffix("?"), objects.contains(text) || parameter(text, of: n) == "AnyObject" {
            edits.append((range(base), "(\(text) as! NSObject)"))
        }
        if ["value", "setValue"].contains(name), let c = n.parent?.as(FunctionCallExprSyntax.self), c.arguments.contains(where: { $0.label?.text == "forKey" || $0.label?.text == "forKeyPath" }) {
            let object = text.hasSuffix("?") ? String(text.dropLast()) : text
            if objects.contains(object) || parameter(object, of: n) == "AnyObject" { edits.append((range(base), "(\(object) as\(text.hasSuffix("?") ? "?" : "!") NSObject)\(text.hasSuffix("?") ? "?" : "")")) }
        }
        // `guard object.responds(to: name)`, where the object came out of `as? AnyObject`
        if ["responds", "perform"].contains(name), base.is(DeclReferenceExprSyntax.self), objects.contains(text), let c = n.parent?.as(FunctionCallExprSyntax.self), c.calledExpression.id == n.id { edits.append((range(base), "(\(text) as! NSObject)")) }
        // `(a as AnyObject).isEqual(b)`
        if name == "isEqual", let c = base.as(TupleExprSyntax.self), c.elements.count == 1, c.elements.first!.trimmedDescription.hasSuffix(" as AnyObject") {
            let end = range(c.elements.first!).upperBound
            // `(a as AnyObject).isEqual?(b)` asks whether the object has the method.
            if let asked = n.parent?.as(OptionalChainingExprSyntax.self) {
                edits += [(end..<end, " as? NSObject"), (range(base).upperBound..<range(base).upperBound, "?"), (range(asked.questionMark), "")]
            } else { edits.append((end..<end, " as! NSObject")) }
        }
        // `case (let a?, let b?): a.isEqual(b)`, where the function's parameters are AnyObject
        if name == "isEqual", base.is(DeclReferenceExprSyntax.self), objects.contains(text) || comparesObjects(n) { edits.append((range(base), "(\(text) as! NSObject)")) }
        // `x.perform(a)?.takeUnretainedValue().perform(b)`
        if name == "perform", let taken = base.as(FunctionCallExprSyntax.self)?.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName, ["takeUnretainedValue", "takeRetainedValue"].contains(taken.text) {
            edits.append((range(taken), "_simT" + taken.text.dropFirst()))
        }
        if name == "init", metatypes.contains(text), n.parent?.as(FunctionCallExprSyntax.self)?.arguments.isEmpty == true {
            edits.append((range(n), "_simMake")); let call = n.parent!.cast(FunctionCallExprSyntax.self)
            if let open = call.leftParen { edits.append((range(open), "(" + text)) }
        }
        // `extension UIColor { static func paper() -> UIColor { self.init(white: 1, alpha: 1) } }`: the class is known, and Swift asks for that
        // where the initializer isn't a required one.
        if name == "init", text == "self", let call = n.parent?.as(FunctionCallExprSyntax.self), let first = call.arguments.first?.label?.text, selfMade(n) == nil || !["frame", "style", "identifier", "reuseIdentifier"].contains(first), let here = madeHere(n) { edits.append((range(base), here)) }
        // Swift would make an object of the variable's type here, not of the class that is in it. Objective-C asks the class.
        if name == "init", let call = n.parent?.as(FunctionCallExprSyntax.self), call.trailingClosure == nil, genericParameter(text, of: n) == nil,
           let type = text == "self" ? selfMade(n) : viewParameter(text, of: n) ?? viewTypes[text] ?? text.firstIndex(of: "[").flatMap({ text.hasSuffix("]") ? viewTypes[text[...$0].description] : nil }) ?? (text.hasPrefix("(") ? viewType(text) : nil) {
            if call.arguments.isEmpty {
                edits.append((range(n.declName).upperBound..<range(call).upperBound, ") as! \(type))"))
                edits.append((range(base).upperBound..<range(n.declName).upperBound, ""))
                edits.append((range(base).lowerBound..<range(base).lowerBound, "(_new("))
            } else if call.arguments.count == 1, call.arguments.first?.label?.text == "frame", type != "CALayer" {
                edits.append((range(base).upperBound..<range(call.arguments.first!.expression).lowerBound, ", frame: "))
                edits.append((range(base).lowerBound..<range(base).lowerBound, "_new("))
                edits.append((range(call).upperBound..<range(call).upperBound, " as! \(type)"))
            } else if [["frame", "collectionViewLayout"], ["frame", "style"], ["identifier", "source", "destination"], ["reuseIdentifier"], ["style", "reuseIdentifier"]].contains(call.arguments.map { $0.label?.text ?? "" }) {
                edits.append((range(base).upperBound..<range(call.arguments.first!).lowerBound, ", "))
                edits.append((range(base).lowerBound..<range(base).lowerBound, "(_new("))
                edits.append((range(call).upperBound..<range(call).upperBound, " as! \(type))"))
            }
        }
        if ["doubleValue", "floatValue", "intValue", "boolValue", "uintValue", "integerValue"].contains(name) {
            let object = text.hasSuffix("?") ? String(text.dropLast()) : text
            if objects.contains(object) { edits.append((range(base), "_simNumber(\(object))?")) }
            // `(userInfo[key] as AnyObject).doubleValue ?? 0.5`. On Apple's systems this is an optional that unwraps itself.
            if let c = base.as(TupleExprSyntax.self), c.elements.count == 1, c.elements.first!.trimmedDescription.hasSuffix(" as AnyObject") {
                let next = n.parent?.as(ExprListSyntax.self).flatMap { list in list.index(of: ExprSyntax(n)).flatMap { i in list.index(after: i) < list.endIndex ? list[list.index(after: i)].trimmedDescription : nil } }
                // `((…).boolValue)!`
                let unwrapped = n.parent?.parent?.parent?.as(TupleExprSyntax.self)?.parent?.is(ForceUnwrapExprSyntax.self) == true
                // `(…).doubleValue!`
                if let direct = n.parent?.as(ForceUnwrapExprSyntax.self) { blank(direct.exclamationMark) }
                // NSString's name for it, which Objective-C's numbers know too
                if name == "integerValue" { edits.append((range(n.declName), "intValue")) }
                let asked = next == "??" || unwrapped || staysOptional(n) || n.parent?.parent?.is(OptionalBindingConditionSyntax.self) == true
                edits.append((range(c).lowerBound..<range(c).lowerBound, "_simNumber")); edits.append((range(c).upperBound..<range(c).upperBound, asked ? "?" : "!"))
            }
            if let item = base.as(OptionalChainingExprSyntax.self)?.expression.as(SubscriptCallExprSyntax.self), objectTables.contains(item.calledExpression.trimmedDescription) {
                edits.append((range(base).lowerBound..<range(base).lowerBound, "_simNumber(")); edits.append((range(item).upperBound..<range(base).upperBound, ")?"))
            }
            if let c = base.as(OptionalChainingExprSyntax.self)?.expression.as(TupleExprSyntax.self), c.elements.count == 1, c.elements.first!.trimmedDescription.hasSuffix(" AnyObject") {
                let at = range(c).lowerBound; edits.append((at..<at, "_simNumber"))
            }
        }
        // `(table["data"]! as AnyObject).count`
        if ["count", "length"].contains(name), let c = base.as(TupleExprSyntax.self), c.elements.count == 1, c.elements.first!.trimmedDescription.hasSuffix(" as AnyObject") {
            let next = n.parent?.as(ExprListSyntax.self).flatMap { list in list.index(of: ExprSyntax(n)).flatMap { i in list.index(after: i) < list.endIndex ? list[list.index(after: i)].trimmedDescription : nil } }
            let optional = n.parent?.is(ForceUnwrapExprSyntax.self) == true || n.parent?.is(OptionalChainingExprSyntax.self) == true || next == "??" || staysOptional(n) || n.parent?.parent?.is(OptionalBindingConditionSyntax.self) == true
            edits.append((range(c).lowerBound..<range(c).lowerBound, "_simSized"))
            if !optional { edits.append((range(n).upperBound..<range(n).upperBound, "!")) }
        }
        // NSValue's: `userInfo[key].map { $0 as AnyObject }?.cgRectValue`
        if ["cgRectValue", "cgPointValue", "cgSizeValue"].contains(name) {
            let chained = base.as(OptionalChainingExprSyntax.self)?.expression ?? base, isOptional = base.is(OptionalChainingExprSyntax.self)
            let tuple = chained.as(TupleExprSyntax.self), closure = chained.as(FunctionCallExprSyntax.self)?.trailingClosure
            let item = chained.as(SubscriptCallExprSyntax.self).map { objectTables.contains($0.calledExpression.trimmedDescription) } ?? false
            if objects.contains(chained.trimmedDescription) || item || tuple?.elements.count == 1 && tuple!.elements.first!.trimmedDescription.hasSuffix(" AnyObject")
                || closure?.statements.last?.trimmedDescription.hasSuffix(" as AnyObject") == true {
                let all = range(base); edits.append((all.lowerBound..<all.lowerBound, "_simValue(")); edits.append((range(chained).upperBound..<all.upperBound, isOptional || staysOptional(n) ? ")?" : ")!"))
                if !isOptional, let direct = n.parent?.as(ForceUnwrapExprSyntax.self) { blank(direct.exclamationMark) }
            }
        }
        // `((touches as NSSet).anyObject()! as AnyObject).location(in: self)`, which Xcode wrote when it converted old Swift
        if ["location", "previousLocation"].contains(name), n.parent?.as(FunctionCallExprSyntax.self)?.arguments.first?.label?.text == "in",
           let c = base.as(TupleExprSyntax.self), c.elements.count == 1, c.elements.first!.trimmedDescription.hasSuffix(" as AnyObject") {
            let end = range(c.elements.first!).upperBound
            edits.append((end - "as AnyObject".utf8.count..<end, "as! UITouch"))
        }
        // A class describes itself: `layer.classForCoder.description()`
        if name == "description", text.hasSuffix(".classForCoder") || classes.contains(text), let call = n.parent?.as(FunctionCallExprSyntax.self), call.arguments.isEmpty {
            edits.append((range(base).lowerBound..<range(base).lowerBound, "NSStringFromClass("))
            edits.append((range(base).upperBound..<range(call).upperBound, ")"))
        }
        // `(title as AnyObject).draw(in: rect, withAttributes: look)`
        if ["draw", "size", "boundingRect"].contains(name), let c = base.as(TupleExprSyntax.self), c.elements.count == 1, c.elements.first!.trimmedDescription.hasSuffix(" as AnyObject"),
           n.parent?.as(FunctionCallExprSyntax.self)?.arguments.contains(where: { ["withAttributes", "attributes"].contains($0.label?.text) }) == true {
            let end = range(c.elements.first!).upperBound; edits.append((end - "AnyObject".utf8.count..<end, "NSString"))
        }
        // Any method can be called on an AnyObject. These are NSString's.
        if objects.contains(text), let call = n.parent?.as(FunctionCallExprSyntax.self), call.calledExpression.id == n.id,
           let label = Self.textMethods[name], label == call.arguments.first?.label?.text {
            edits.append((range(base), "(\(text) as! NSString)"))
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
    /// `let frame = (info[key] as AnyObject).cgRectValue`. What is found on AnyObject unwraps itself, but a variable without a type gets the optional.
    private func staysOptional(_ n: MemberAccessExprSyntax) -> Bool {
        n.parent?.is(InitializerClauseSyntax.self) == true && n.parent?.parent?.as(PatternBindingSyntax.self).map { $0.typeAnnotation == nil } == true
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
    private func converted(_ f: FunctionTypeSyntax) -> Bool {
        (f.parameters.map(\.type) + [f.returnClause.type]).contains { type in
            let text = type.trimmedDescription
            return text.contains("[") || ["String", "Data", "Date", "URL", "Any", "UserDefaults", "JSValue", "NSNumber", "NSString", "NSArray", "NSDictionary", "NSData", "NSDate", "NSURL", "NSError", "Error"].contains(text.filter { !"?!() ".contains($0) })
        }
    }
    // A function pointer to a method takes Objective-C's types, which C functions can't have here. The cast of an IMP gives a closure.
    override func visit(_ n: AttributedTypeSyntax) -> SyntaxVisitorContinueKind {
        if let f = n.baseType.as(FunctionTypeSyntax.self), f.parameters.count > 1, f.parameters.first!.trimmedDescription.contains("AnyObject"), f.parameters.trimmedDescription.contains("Selector") {
            for case .attribute(let a) in n.attributes where a.attributeName.trimmedDescription == "convention" { blank(a) }
        }
        // Blocks with Swift's own types need Objective-C's conversions. JavaScriptCore takes a closure as well.
        if let f = n.baseType.as(FunctionTypeSyntax.self), converted(f) {
            for case .attribute(let a) in n.attributes where a.trimmedDescription.filter({ !$0.isWhitespace }) == "@convention(block)" { blank(a) }
        }
        return .visitChildren
    }
    override func visit(_ n: StructDeclSyntax) -> SyntaxVisitorContinueKind { path.append(n.name.text); initialize(n); return .visitChildren }
    /// Since Swift 6.4 (SE-0502) the initializer that Swift writes for a struct leaves out private properties that have a value. With an earlier
    /// compiler one such property makes the whole initializer private, so the struct gets a second one, in an extension, without them.
    private func initialize(_ n: StructDeclSyntax) {
        var around: Syntax? = n.parent, attributes = "", isolated = Array(n.attributes)
        while let p = around {
            if p.is(CodeBlockSyntax.self) || p.is(ClosureExprSyntax.self) || p.is(AccessorBlockSyntax.self) { return }
            if let d = p.asProtocol(WithModifiersSyntax.self), d.modifiers.contains(where: { ["private", "fileprivate"].contains($0.name.text) }) { return }
            if let d = p.asProtocol(WithAttributesSyntax.self) { isolated += Array(d.attributes) }
            around = p.parent
        }
        guard !n.modifiers.contains(where: { ["private", "fileprivate"].contains($0.name.text) }) else { return }
        for case .attribute(let a) in isolated where a.attributeName.trimmedDescription == "available" { attributes += a.trimmedDescription + " " }
        let own: Set = ["private", "fileprivate"], starting: Set = ["Namespace", "FocusState", "AccessibilityFocusState", "EnvironmentObject", "GestureState"]
        var isHidden = false, hasFont = false, given: [String] = [], set: [String] = [], names: [String] = []
        for m in n.memberBlock.members {
            if m.decl.is(InitializerDeclSyntax.self) || m.decl.is(IfConfigDeclSyntax.self) { return }
            guard let v = m.decl.as(VariableDeclSyntax.self), !v.modifiers.contains(where: { ["static", "lazy"].contains($0.name.text) }) else { continue }
            let isPrivate = v.modifiers.contains { own.contains($0.name.text) && $0.detail == nil }
            let wrapper = v.attributes.lazy.compactMap { $0.as(AttributeSyntax.self) }.first { $0.attributeName.trimmedDescription.first?.isUppercase == true && !["ViewBuilder", "MainActor"].contains($0.attributeName.trimmedDescription) }
            let builder = v.attributes.lazy.compactMap { $0.as(AttributeSyntax.self) }.first { $0.attributeName.trimmedDescription.hasSuffix("Builder") }
            for (i, b) in v.bindings.enumerated() {
                if b.accessorBlock != nil, observers(b) == nil { continue }
                guard let id = b.pattern.as(IdentifierPatternSyntax.self)?.identifier.text else { return }
                // In `let a, b: Int` the type stands after the last one
                let type = (b.typeAnnotation ?? v.bindings.dropFirst(i).lazy.compactMap(\.typeAnnotation).first)?.type, isLet = v.bindingSpecifier.text == "let"
                let starts = b.initializer != nil || !isLet && type.map { $0.is(OptionalTypeSyntax.self) || $0.is(ImplicitlyUnwrappedOptionalTypeSyntax.self) } == true
                    || wrapper.map { $0.arguments != nil || starting.contains($0.attributeName.trimmedDescription) } == true
                if isPrivate { guard starts else { return }; if wrapper == nil, !isLet { isHidden = true }; continue }
                if isLet, b.initializer != nil { continue }
                guard let t = type?.trimmedDescription ?? b.initializer.flatMap({ Self.type(of: $0.value) }) else { if starts { continue }; return }
                names.append(id)
                var value = b.initializer.map { " = " + $0.value.trimmedDescription } ?? (starts ? " = nil" : "")
                // An extension of Outer.Inner doesn't see Inner by its short name
                for (i, name) in path.enumerated().dropFirst() {
                    value = value.replacing(try! Regex<(Substring, Substring)>("([^\\w.]|^)\(name)(?=[.(])")) { $0.output.1 + path[...i].joined(separator: ".") }
                }
                if let wrapper {
                    let kind = wrapper.attributeName.trimmedDescription
                    if kind == "Binding" { given.append("\(id): SwiftUI.Binding<\(t)>"); set.append("self._\(id) = \(id)") }
                    else if ["State", "Bindable", "ObservedObject", "Published"].contains(kind), wrapper.arguments == nil { given.append("\(id): \(t)\(value)"); set.append("self._\(id) = .init(wrappedValue: \(id))") }
                    else if starts { names.removeLast(); continue } else { return }
                    continue
                }
                // Swift passes a UIFont for a CTFont, since they are one class at Apple. This initializer takes either.
                if t == "CTFont", b.initializer == nil { hasFont = true; given.append("\(id): any _CTFontConvertible"); set.append("self.\(id) = \(id)._ctFont"); continue }
                let isFunction = type.map(Self.isFunction) == true
                if let builder, !isFunction { given.append("\(builder.trimmedDescription) \(id): () -> \(t)"); set.append("self.\(id) = \(id)()") }
                else { given.append("\(builder.map { $0.trimmedDescription + " " } ?? "")\(id): \(isFunction ? "@escaping " : "")\(t)\(value)"); set.append("self.\(id) = \(id)") }
            }
        }
        let key = path.joined(separator: ".")
        guard isHidden || hasFont, !names.isEmpty, module[key]?.names.contains(swiftName("init", names)) != true else { return }
        let shown = condition(n), text = "\(attributes)extension \(key) { @_disfavoredOverload init(\(given.joined(separator: ", "))) { \(set.joined(separator: "; ")) } }\n"
        defaults += shown.isEmpty ? text : "#if \(shown)\n\(text)#endif\n"
    }
    /// By its own name or by that of an alias, such as `Font.Cache` for `NSCache<Key, Font>`.
    private static func isCacheOrFormatter(_ name: String) -> Bool {
        let last = name.split(separator: ".").last.map(String.init) ?? name
        return ([last] + (aliases[last] ?? [])).contains { ["NSCache", "DateFormatter", "NumberFormatter"].contains(String($0.prefix { $0 != "<" })) }
    }
    private static func isFunction(_ t: TypeSyntax) -> Bool {
        if let a = t.as(AttributedTypeSyntax.self) { return isFunction(a.baseType) }
        if let one = t.as(TupleTypeSyntax.self), one.elements.count == 1 { return isFunction(one.elements.first!.type) }
        return t.is(FunctionTypeSyntax.self) || (t.as(IdentifierTypeSyntax.self).flatMap { aliases[$0.name.text] }?.contains { $0.contains("->") && !$0.hasSuffix("?") } ?? false)
    }
    /// The type of a value, where it can be read off.
    private static func type(of e: ExprSyntax) -> String? {
        if e.is(BooleanLiteralExprSyntax.self) { return "Bool" }
        if e.is(IntegerLiteralExprSyntax.self) { return "Int" }
        if e.is(FloatLiteralExprSyntax.self) { return "Double" }
        if e.is(StringLiteralExprSyntax.self) { return "String" }
        if let p = e.as(PrefixOperatorExprSyntax.self), p.operator.text == "-" { return type(of: p.expression) }
        guard let c = e.as(FunctionCallExprSyntax.self), c.trailingClosure == nil else { return nil }
        if let a = c.calledExpression.as(ArrayExprSyntax.self), a.elements.count == 1 { return a.trimmedDescription }
        if c.calledExpression.is(DictionaryExprSyntax.self) { return c.calledExpression.trimmedDescription }
        // A type's name, as in `Date()`, `Set<Int>()` or `Color.Resolved()`
        let name = c.calledExpression.trimmedDescription, last = c.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text ?? name
        return name.first?.isUppercase == true && last.first?.isUppercase == true && (!name.contains("<") || name.hasSuffix(">")) && !["Array", "Set", "Dictionary", "Optional"].contains(name) ? name : nil
    }
    override func visitPost(_ n: StructDeclSyntax) { path.removeLast() }
    override func visit(_ n: EnumDeclSyntax) -> SyntaxVisitorContinueKind { path.append(n.name.text); return .visitChildren }
    override func visitPost(_ n: EnumDeclSyntax) { path.removeLast() }
    override func visit(_ n: ActorDeclSyntax) -> SyntaxVisitorContinueKind { path.append(n.name.text); return .visitChildren }
    override func visitPost(_ n: ActorDeclSyntax) { path.removeLast() }
    override func visit(_ n: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind { share(n); path.append(n.extendedType.trimmedDescription); return .visitChildren }
    /// An Objective-C protocol conforms to itself, so `extension Array where Element: MKAnnotation` also serves [MKAnnotation]. Here it gets an extension of its own.
    private func share(_ n: ExtensionDeclSyntax) {
        guard let list = n.genericWhereClause?.requirements, list.count == 1, case .conformanceRequirement(let c) = list.first!.requirement, ["MKAnnotation", "MKOverlay"].contains(c.rightType.trimmedDescription) else { return }
        let text = n.trimmedDescription
        guard n.inheritanceClause == nil, !text.contains("@objc"), !text.contains("#selector") else { return }
        defaults += text.replacingOccurrences(of: c.trimmedDescription, with: "\(c.leftType.trimmedDescription) == any \(c.rightType.trimmedDescription)") + "\n"
    }
    override func visitPost(_ n: ExtensionDeclSyntax) { path.removeLast() }

    // UIKit is one module here, without Apple's parts such as UIKit.UIApplication
    override func visit(_ n: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
        let names = n.path.map(\.name.text)
        imports.insert(names[0])
        if names[0] == "SwiftUI" { access = (n.attributes.map(\.trimmedDescription).filter { $0 == "@_exported" } + n.modifiers.map(\.trimmedDescription)).map { $0 + " " }.joined() }
        if names[0] == "UIKit", names.count > 1, n.importKindSpecifier == nil { edits.append((range(n.path), "UIKit")) }
        return .visitChildren
    }
    /// Swift 6.3 gives up on conditions such as `{ abs(a - $0) < 4 && abs(b - $1) < 4 && abs(c - $2) < 4 }`, because it checks the closure
    /// together with the call around it. As a statement of its own the condition is quick. Only for calls of Swift's collections, whose closures answer with a Bool.
    override func visit(_ n: ClosureExprSyntax) -> SyntaxVisitorContinueKind {
        nameDeferredArguments(n)
        guard n.signature == nil, n.statements.count == 1, let sequence = n.statements.first?.item.as(SequenceExprSyntax.self), sequence.trimmedDescription.contains("$1") else { return .visitChildren }
        let signs = sequence.elements.compactMap { $0.as(BinaryOperatorExprSyntax.self)?.operator.text }
        guard signs.filter({ $0 == "&&" || $0 == "||" }).count > 1, !sequence.elements.contains(where: { $0.is(UnresolvedTernaryExprSyntax.self) || $0.is(AssignmentExprSyntax.self) }) else { return .visitChildren }
        let call = (n.parent?.as(LabeledExprSyntax.self)?.parent?.parent ?? n.parent)?.as(FunctionCallExprSyntax.self)
        guard let name = call?.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text, ["contains", "allSatisfy", "filter", "first", "firstIndex", "last", "lastIndex", "count", "removeAll", "drop", "prefix", "elementsEqual"].contains(name) else { return .visitChildren }
        edits.append((range(sequence).lowerBound..<range(sequence).lowerBound, "let _simFits: Bool = ")); edits.append((range(sequence).upperBound..<range(sequence).upperBound, "; return _simFits"))
        return .visitChildren
    }
    override func visit(_ n: MacroExpansionExprSyntax) -> SyntaxVisitorContinueKind {
        if n.macroName.text == "Preview" { blank(n); return .skipChildren }
        if n.macroName.text == "Predicate", let parts = combined(n) {
            edits.append((range(n), parts)); return .skipChildren
        }
        return macro(n.macroName.text, n.arguments, n)
    }
    /// `#Predicate { a.evaluate($0) && $0.isOpen }`: the macro of Swift for Linux doesn't take `evaluate`, so each part becomes a predicate of its own.
    private func combined(_ n: MacroExpansionExprSyntax) -> String? {
        guard let closure = n.trailingClosure, n.arguments.isEmpty, closure.statements.count == 1, let body = closure.statements.first?.item,
              n.genericArgumentClause.map({ $0.arguments.count == 1 }) ?? true else { return nil }
        let generic = n.genericArgumentClause?.trimmedDescription ?? "", head = closure.signature?.trimmedDescription ?? ""
        var argument = "$0"
        switch closure.signature?.parameterClause {
        case .simpleInput(let names): guard names.count == 1 else { return nil }; argument = names.first!.name.text
        case .parameterClause(let clause): guard clause.parameters.count == 1 else { return nil }; argument = clause.parameters.first!.firstName.text
        default: break
        }
        var found = false
        func leaf(_ e: ArraySlice<ExprSyntax>) -> String {
            if e.count == 1, let one = e.first {
                if let t = one.as(TupleExprSyntax.self), t.elements.count == 1, let inside = t.elements.first?.expression { return "(" + part(inside) + ")" }
                if let not = one.as(PrefixOperatorExprSyntax.self), not.operator.text == "!" { return "!" + part(not.expression) }
                if let call = one.as(FunctionCallExprSyntax.self), let m = call.calledExpression.as(MemberAccessExprSyntax.self), m.declName.baseName.text == "evaluate",
                   call.arguments.count == 1, call.arguments.first?.label == nil, call.arguments.first?.expression.trimmedDescription == argument, let base = m.base {
                    found = true; return "FoundationAdditions._PredicatePart\(generic)(\(base.trimmedDescription))"
                }
            }
            return "FoundationAdditions._PredicatePart\(generic)(#Predicate\(generic) { \(head) \(e.dropLast().map(\.description).joined())\(e.last?.trimmedDescription ?? "") })"
        }
        func part(_ e: ExprSyntax) -> String {
            guard let all = e.as(SequenceExprSyntax.self).map({ Array($0.elements) }) else { return leaf([e]) }
            // Inside `? :` the parts are not whole conditions
            guard !all.contains(where: { $0.is(UnresolvedTernaryExprSyntax.self) }) else { return leaf(all[...]) }
            var text = "", from = 0
            for (i, x) in all.enumerated() {
                guard let o = x.as(BinaryOperatorExprSyntax.self)?.operator.text, o == "&&" || o == "||" else { continue }
                text += leaf(all[from..<i]) + " \(o) "; from = i + 1
            }
            return text + leaf(all[from...])
        }
        let expression: ExprSyntax
        switch body {
        case .expr(let e): expression = e
        case .stmt(let s): guard let e = s.as(ReturnStmtSyntax.self)?.expression else { return nil }; expression = e
        default: return nil
        }
        let text = part(expression)
        guard found else { return nil }
        if !defaults.contains("import FoundationAdditions\n") { defaults += "import FoundationAdditions\n" }
        return "(" + text + ").predicate"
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
            // Objective-C can print an error, or anything else, with %@
            if let cast = e[i].as(UnresolvedAsExprSyntax.self), cast.questionOrExclamationMark == nil, ["CVarArg", "any CVarArg"].contains(e[i + 1].trimmedDescription) {
                let r = range(e[i - 1]); edits.append((r.lowerBound..<r.lowerBound, "_simArgument(")); edits.append((r.upperBound..<r.upperBound, ")")); continue
            }
            // The Core Foundation names of a file's properties
            if let cast = e[i].as(UnresolvedAsExprSyntax.self), cast.questionOrExclamationMark == nil, e[i + 1].trimmedDescription == "URLResourceKey", e[i - 1].trimmedDescription.hasPrefix("kCFURL") {
                edits.append((range(e[i - 1]).lowerBound..<range(e[i + 1]).upperBound, "URLResourceKey(rawValue: \"\\(\(e[i - 1].trimmedDescription)!)\")")); continue
            }
            // Image I/O's names as keys of Core Image
            if let cast = e[i].as(UnresolvedAsExprSyntax.self), cast.questionOrExclamationMark == nil, e[i + 1].trimmedDescription == "CIImageRepresentationOption", e[i - 1].trimmedDescription.hasPrefix("kCG") {
                edits.append((range(e[i - 1]).lowerBound..<range(e[i + 1]).upperBound, "CIImageRepresentationOption(rawValue: \"\\(\(e[i - 1].trimmedDescription))\")")); continue
            }
            if let made = fontCast(e, i, imports) { edits += made; continue }
            guard let cast = e[i].as(UnresolvedAsExprSyntax.self), cast.questionOrExclamationMark == nil, ["NSCopying", "any NSCopying"].contains(e[i + 1].trimmedDescription) else { continue }
            edits.append((range(e[i - 1]).upperBound..<range(e[i + 1]).upperBound, "._asNSCopying"))
        }
        return .visitChildren
    }
    /// On Apple's systems an AnyObject can be asked like a dictionary: `item["Title"] as? String`. Without types, this goes by the name's
    /// declaration: as an AnyObject, or as what a closure or loop is given in a file that has AnyObject. The function takes dictionaries too.
    private func asksUnknownObject(_ n: SubscriptCallExprSyntax) -> Bool {
        guard let name = n.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text, n.arguments.count == 1, let key = n.arguments.first, key.label == nil, key.expression.is(StringLiteralExprSyntax.self),
              n.trailingClosure == nil, n.nextToken(viewMode: .sourceAccurate)?.text == "as" else { return false }
        let file = n.root.description
        guard file.contains("AnyObject"), !file.contains("import CloudKit") else { return false }
        // What a loop takes from a list of dictionaries is one
        if let loop = file.range(of: "for \(name) in "), file[loop.upperBound...].prefix(while: { $0 != "\n" }).contains("[[String: ") { return false }
        return ["\(name): AnyObject", "{ \(name) in", "{ (\(name)) in", "for \(name) in "].contains(where: file.contains)
    }
    override func visit(_ n: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        // In Objective-C every initializer can be called on a metatype. Nearly nobody derives from these classes, so Self is the class.
        let called = n.calledExpression.trimmedDescription
        if called == "Self" || called == "Self.init", let kind = path.last, path.count == 1, ["UIColor", "UIBezierPath"].contains(kind),
           n.arguments.first?.label?.text != "named" {
            edits.append((range(n.calledExpression), "(\(kind)"))
            let end = n.endPositionBeforeTrailingTrivia.utf8Offset
            edits.append((end..<end, " as! Self)"))
        }
        // `NSClassFromString("NSApplication")?.value(forKeyPath: …)`: a class as an object
        if let m = n.calledExpression.as(MemberAccessExprSyntax.self), m.declName.baseName.text == "value", ["forKey", "forKeyPath"].contains(n.arguments.first?.label?.text ?? ""),
           let chain = m.base?.as(OptionalChainingExprSyntax.self), let call = chain.expression.as(FunctionCallExprSyntax.self), call.calledExpression.trimmedDescription == "NSClassFromString" {
            edits.append((range(call).lowerBound..<range(call).lowerBound, "_classAsObject(")); edits.append((range(call).upperBound..<range(call).upperBound, ")"))
        }
        // Any class has these in Objective-C, also one that is only known as AnyClass.
        if let m = n.calledExpression.as(MemberAccessExprSyntax.self), let base = m.base, base.trimmedDescription != "super", n.trailingClosure == nil {
            let labels = n.arguments.map { $0.label?.text ?? "" }
            let type = base.as(DeclReferenceExprSyntax.self)?.baseName.text.first?.isUppercase == true ? ".self" : ""
            if m.declName.baseName.text == "isSubclass", labels == ["of"], !module.values.contains(where: { $0.names.contains("isSubclass(of:)") }) { edits.append((range(base).lowerBound..<range(base).lowerBound, "simulatorIsSubclass(")); edits.append((range(base).upperBound..<n.arguments.position.utf8Offset, type + ", ")) }
            if m.declName.baseName.text == "superclass", labels.isEmpty, !base.is(OptionalChainingExprSyntax.self) {
                edits.append((range(base).lowerBound..<range(base).lowerBound, "simulatorSuperclass(")); edits.append((range(base).upperBound..<range(n).upperBound, type + ")"))
            }
        }
        // The same for Foundation's classes that apps extend by a constant of type Self
        if called == "Self", let kind = path.last, path.count == 1, n.arguments.isEmpty, n.trailingClosure == nil, Self.isCacheOrFormatter(kind) { edits.append((range(n), "(\(kind)() as! Self)")) }
        // A stand-in until the app starts a real one, and not valid, which apps ask. Linux's Timer doesn't have this initializer, and it can't be added from outside.
        if ["Timer", "Foundation.Timer"].contains(n.calledExpression.trimmedDescription), n.arguments.isEmpty, n.trailingClosure == nil { edits.append((range(n), "{ let t = Foundation.Timer(timeInterval: 0, repeats: false) { _ in }; t.invalidate(); return t }()")) }
        // Apps look for UIKit's inner views by the name of their class, which Swift doesn't know here
        if called == "type", imports.contains("UIKit"), n.arguments.count == 1, let label = n.arguments.first?.label, label.text == "of", let part = n.parent?.as(LabeledExprSyntax.self) {
            let taker = part.parent?.parent?.as(FunctionCallExprSyntax.self)?.calledExpression.trimmedDescription
            if part.parent?.parent?.is(ExpressionSegmentSyntax.self) == true || part.parent?.is(ExpressionSegmentSyntax.self) == true {
                // As a text, because a Logger takes only some types
                edits.append((range(n.calledExpression), "String(describing: _simType")); let end = n.endPositionBeforeTrailingTrivia.utf8Offset; edits.append((end..<end, ")"))
            } else if taker == "NSStringFromClass" || taker == "String" && ["describing", "reflecting"].contains(part.label?.text) {
                edits.append((range(n.calledExpression), "_simType"))
            }
        }
        if !["CoreData", "SpriteKit"].contains(moduleName), ["NSClassFromString", "Foundation.NSClassFromString"].contains(n.calledExpression.trimmedDescription) { edits.append((range(n.calledExpression), "_simClass")) }
        // Whoever watches a property has to know its name, which a key path keeps to itself on Linux.
        if let a = n.arguments.first, let k = a.expression.as(KeyPathExprSyntax.self), let called = n.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text ?? n.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text,
           a.label == nil ? called == "observe" : a.label!.text == "for" && ["publisher", "willChangeValue", "didChangeValue"].contains(called) {
            var names: [String] = [], isPlain = true
            for c in k.components {
                if let p = c.component.as(KeyPathPropertyComponentSyntax.self) { names.append(p.declName.baseName.text) } else if !c.component.is(KeyPathOptionalComponentSyntax.self) { isPlain = false }
            }
            if isPlain, !names.isEmpty {
                let r = range(k)
                edits.append((r.lowerBound..<r.lowerBound, "_simNamed(")); edits.append((r.upperBound..<r.upperBound, ", \"\(names.joined(separator: "."))\")"))
            }
        }
        // Swift 6.3 passes a function on the main actor to this one wrongly, and the app crashes. Closures without an actor work.
        if ["Observations", "Observation.Observations"].contains(called), n.arguments.count + (n.trailingClosure == nil ? 0 : 1) == 1, n.arguments.first?.label == nil {
            let closure = n.trailingClosure ?? n.arguments.first?.expression.as(ClosureExprSyntax.self)
            if closure.map({ $0.signature?.attributes.trimmedDescription.contains("@MainActor") == true }) ?? true { edits.append((range(n.calledExpression), "FoundationAdditions._simObserved")) }
        }
        // Foundation for Linux gives an optional here
        if n.arguments.count == 1, let label = n.arguments.first?.label, label.text == "rawValue", ["URLError.Code", "Foundation.URLError.Code"].contains(called) { edits.append((range(label), "_number")) }
        // Foundation for Linux keeps this to itself
        if let m = n.calledExpression.as(MemberAccessExprSyntax.self), m.base?.is(SuperExprSyntax.self) == true, m.declName.baseName.text == "getObjectValue" { edits.append((range(m), "_readAsSuper")) }
        // On Apple's systems AnyObject has the methods of every class
        if let m = n.calledExpression.as(MemberAccessExprSyntax.self), m.declName.baseName.text == "isEqual", let base = m.base, !base.is(OptionalChainingExprSyntax.self), !base.is(SuperExprSyntax.self),
           n.trailingClosure == nil, n.arguments.count == 1, let argument = n.arguments.first, argument.label?.text == "to", n.root.description.contains("AnyObject") {
            let start = range(base).lowerBound
            edits.append((start..<start, "_simEqual("))
            edits.append((range(base).upperBound..<range(argument.expression).lowerBound, ", "))
        }
        // Foundation for Linux answers with NSURL
        if let m = n.calledExpression.as(MemberAccessExprSyntax.self), m.declName.baseName.text == "urls", n.arguments.map({ $0.label?.text }) == ["forResourcesWithExtension", "subdirectory"] { edits.append((range(m.declName), "_urls")) }
        // Every class of Objective-C has a description
        if let m = n.calledExpression.as(MemberAccessExprSyntax.self), m.declName.baseName.text == "description", n.arguments.isEmpty, n.trailingClosure == nil,
           let t = m.base {
            if let call = t.as(FunctionCallExprSyntax.self), call.calledExpression.trimmedDescription == "type", call.arguments.count == 1, call.arguments.first?.label?.text == "of" {
                edits.append((range(n), "String(reflecting: \(t.trimmedDescription))"))
            } else if let name = t.as(DeclReferenceExprSyntax.self)?.baseName.text, name.first?.isUppercase == true, module[name]?.names.contains("description()") != true,
                      name != "Self" || !module.values.contains(where: { $0.names.contains("description()") }) {  // `Self` may be one that names itself.
                edits.append((range(n), "String(reflecting: \(name).self)"))
            }
        }
        if let edit = callOfOwnName(n, in: module[path.joined(separator: ".")]?.names ?? []) { edits.append(edit) }
        edits += webViewMade(n, withFrameOnly: false)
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
        // Any class of Objective-C can make its objects, in Swift only `required` allows it.
        if moduleName != "MapKit", let m = n.calledExpression.as(MemberAccessExprSyntax.self), m.declName.baseName.text == "init", let base = m.base?.trimmedDescription, base != "super", base != "self", base.first?.isUppercase == false,
           n.trailingClosure == nil, n.arguments.map({ $0.label?.text }) == ["annotation", "reuseIdentifier"] { edits.append((range(m).lowerBound..<range(n.arguments).lowerBound, "MapKit._simMake(\(base), ")) }
        if moduleName != "MapKit", let type = n.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text, n.trailingClosure == nil, n.arguments.map({ $0.label?.text }) == ["annotation", "reuseIdentifier"] {
            var p = n.parent
            while let q = p, !q.is(FunctionDeclSyntax.self) { p = q.parent }
            if p?.as(FunctionDeclSyntax.self)?.genericParameterClause?.parameters.contains(where: { $0.name.text == type }) == true { edits.append((range(n.calledExpression).lowerBound..<range(n.arguments).lowerBound, "MapKit._simMake(\(type).self, ")) }
        }
        // An error without anything, common in previews and examples. Linux's has no such initializer.
        if n.calledExpression.trimmedDescription == "NSError", n.arguments.isEmpty, n.trailingClosure == nil { edits.append((range(n), "NSError(domain: \"\", code: 0)")) }
        // The methods of URLSession's delegates are optional on Apple's platforms. On Linux they all exist.
        if let c = n.calledExpression.as(OptionalChainingExprSyntax.self), let m = c.expression.as(MemberAccessExprSyntax.self), ["urlSession", "urlSessionDidFinishEvents"].contains(m.declName.baseName.text), m.base != nil {
            edits.append((range(c.questionMark), ""))
        } else if let c = n.calledExpression.as(OptionalChainingExprSyntax.self), let m = c.expression.as(MemberAccessExprSyntax.self), m.base != nil, let name = optional(m.declName.baseName.text, n) {
            blank(c.questionMark)
            if optionals[name] == true { wrap(ExprSyntax(n), name) }
        } else if let c = n.calledExpression.as(ForceUnwrapExprSyntax.self), let m = c.expression.as(MemberAccessExprSyntax.self), m.base != nil, optional(m.declName.baseName.text, n) != nil {
            blank(c.exclamationMark)  // `delegate.collectionView!(view, layout: self, sizeForItemAt: path)`
        }
        return .visitChildren
    }
    /// Apple's SwiftUI brings UIKit along, so apps use its names without importing it.
    var imports: Set<String> = [], usesUIKitNames = false, usesSelector = false
    var access = ""  // public, package and so on, of the SwiftUI import
    override func visit(_ n: ReturnStmtSyntax) -> SyntaxVisitorContinueKind { edits += optionalPair(n); return .visitChildren }
    /// `{ defer { $0 = true }; return $0 }`: Swift before 6.4 doesn't see the arguments of a block inside `defer`, so they get names.
    func nameDeferredArguments(_ n: ClosureExprSyntax) {
        guard n.signature == nil, n.statements.contains(where: { $0.item.is(DeferStmtSyntax.self) }) else { return }
        final class Find: SyntaxVisitor {
            var found: [TokenSyntax] = [], isDeferred = false, inside = 0
            override func visit(_ n: ClosureExprSyntax) -> SyntaxVisitorContinueKind { .skipChildren }
            override func visit(_ n: DeferStmtSyntax) -> SyntaxVisitorContinueKind { inside += 1; return .visitChildren }
            override func visitPost(_ n: DeferStmtSyntax) { inside -= 1 }
            override func visit(_ t: TokenSyntax) -> SyntaxVisitorContinueKind {
                if case .dollarIdentifier = t.tokenKind { found.append(t); if inside > 0 { isDeferred = true } }
                return .visitChildren
            }
        }
        let find = Find(viewMode: .sourceAccurate); find.walk(n.statements)
        guard find.isDeferred, let last = find.found.compactMap({ Int($0.text.dropFirst()) }).max() else { return }
        let after = n.leftBrace.endPositionBeforeTrailingTrivia.utf8Offset
        edits.append((after..<after, " " + (0...last).map { "_argument\($0)" }.joined(separator: ", ") + " in"))
        for token in find.found { edits.append((range(token), "_argument" + token.text.dropFirst())) }
    }
    override func visit(_ t: TokenSyntax) -> SyntaxVisitorContinueKind {
        if case .identifier(let s) = t.tokenKind, let owners = packageTypes[s], !declared.contains(where: { $0 == s || $0.hasSuffix("." + s) }),
           t.parent?.is(IdentifierTypeSyntax.self) == true || t.parent?.is(DeclReferenceExprSyntax.self) == true && t.parent?.parent?.as(MemberAccessExprSyntax.self)?.declName.id != t.parent?.id,
           let owner = owners.first(where: { imports.contains($0) && !["Foundation", "SwiftUI", "UIKit", "Combine"].contains($0) }) { edits.append((range(t), owner + "." + s)) }
        if case .identifier("Selector") = t.tokenKind, !declared.contains("Selector"), t.parent?.is(IdentifierTypeSyntax.self) == true || t.parent?.is(DeclReferenceExprSyntax.self) == true { usesSelector = true }
        if case .identifier("ComponentsFormatStyle") = t.tokenKind, !declared.contains(where: { $0.hasSuffix("ComponentsFormatStyle") }) { edits.append((range(t), "_ComponentsFormatStyle")) }
        if case .identifier("NSSelectorFromString") = t.tokenKind { usesSelector = true }
        if t.text == "textStorage" || storages.contains(t.text), !imports.isDisjoint(with: ["UIKit", "SwiftUI"]), let e = handedOver(t) { let r = range(e); edits.append((r.lowerBound..<r.lowerBound, e.trimmedDescription.contains("?") ? "_simTextIfAny(" : "_simText(")); edits.append((r.upperBound..<r.upperBound, ")")) }
        if case .identifier(let s) = t.tokenKind, !usesUIKitNames, !declared.contains(s) {
            usesUIKitNames = uikitNames.contains(s) || s.hasPrefix("NS") && s.contains(#/^NS(Text(?!CheckingResult)|Layout|WritingDirection|(Mutable)?ParagraphStyle|Directional|Collection|DiffableDataSource|Shadow|StringDrawing|DataAsset)/#) || ["UI", "CA", "CI", "UN"].contains(s.prefix(2)) && s.count > 3 && s.dropFirst(2).first!.isUppercase && s.dropFirst(3).first!.isLowercase
        }
        return .visitChildren
    }
    /// `textStorage` or `view.textStorage` where it is returned, assigned or passed on. There it may have to be an attributed string.
    private func handedOver(_ t: TokenSyntax) -> ExprSyntax? {
        guard let name = t.parent?.as(DeclReferenceExprSyntax.self) else { return nil }
        var e = ExprSyntax(name)
        if let m = name.parent?.as(MemberAccessExprSyntax.self), m.declName.id == name.id { guard m.base != nil else { return nil }; e = ExprSyntax(m) }
        guard let p = e.parent else { return nil }
        if p.is(ReturnStmtSyntax.self) || p.is(CodeBlockItemSyntax.self) || p.as(InitializerClauseSyntax.self)?.parent?.as(PatternBindingSyntax.self)?.typeAnnotation != nil { return e }
        if p.is(LabeledExprSyntax.self), p.parent?.parent?.is(FunctionCallExprSyntax.self) == true { return e }
        if let all = p.as(ExprListSyntax.self), all.last?.id == e.id, all.dropLast().last?.is(AssignmentExprSyntax.self) == true { return e }
        return nil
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
        if let owner, let s = known(framework[owner] ?? protocols[owner]) { return s }
        if let s = module.sorted(by: { $0.key < $1.key }).lazy.compactMap({ find($0.value) }).first { return s }
        if let s = framework.sorted(by: { $0.key < $1.key }).lazy.compactMap({ known($0.value) }).first { return s }
        if let s = protocols.sorted(by: { $0.key < $1.key }).lazy.compactMap({ known($0.value) }).first { return s }
        return objcName(base, labels ?? [])
    }
}

// A generic class, or one inside a generic type, is many classes, and none can be named here. Each gives UIKit its table when UIKit first asks:
// the class gets a `_simTables()` in its body, which calls the tables in all files that extend it.
func isGeneric(_ name: String, _ all: [String: TypeInfo]) -> Bool {
    var parts = name.split(separator: ".")
    while !parts.isEmpty { if all[parts.joined(separator: ".")]?.isGeneric == true { return true }; parts.removeLast() }
    return false
}
/// Whether a class or one that it inherits from is generic.
func comesFromGeneric(_ name: String, _ all: [String: TypeInfo]) -> Bool {
    var at: String? = name, seen: Set<String> = []
    while let k = at, seen.insert(k).inserted {
        if isGeneric(k, all) || all[k]!.parent.contains("<") { return true }
        at = parentClass(k, all).key
    }
    return false
}
func range(_ n: some SyntaxProtocol) -> Range<Int> { n.positionAfterSkippingLeadingTrivia.utf8Offset..<n.endPositionBeforeTrailingTrivia.utf8Offset }
/// Swift passes a UIFont where a function takes a CTFont, since they are one class at Apple. So the app's own functions take either.
func bothFonts(_ name: String, _ s: FunctionSignatureSyntax, _ body: CodeBlockSyntax?) -> [(Range<Int>, String)] {
    guard let body, let first = body.statements.first, takesFont(s), !fontRequirements.contains(name) else { return [] }
    var start = "", edits: [(Range<Int>, String)] = []
    for p in s.parameterClause.parameters where p.type.trimmedDescription == "CTFont" {
        let own = (p.secondName ?? p.firstName).text
        guard own != "_" else { continue }
        edits.append((range(p.type), "any _CTFontConvertible"))
        start += "let \(own) = \(own)._ctFont; "
    }
    // With one expression, a function returns it without saying so
    let result = s.returnClause?.type.trimmedDescription ?? "Void"
    if body.statements.count == 1, name != "init", result != "Void", result != "()" {
        switch first.item {
        case .expr(let e): if !(e.is(IfExprSyntax.self) || e.is(SwitchExprSyntax.self)) || !e.tokens(viewMode: .sourceAccurate).contains(where: { $0.tokenKind == .keyword(.return) }) { start += "return " }
        case .stmt(let e): if e.is(ExpressionStmtSyntax.self), !e.tokens(viewMode: .sourceAccurate).contains(where: { $0.tokenKind == .keyword(.return) }) { start += "return " }
        default: break
        }
    }
    let at = first.positionAfterSkippingLeadingTrivia.utf8Offset
    return start.isEmpty ? [] : edits + [(at..<at, start)]
}
/// UIFont and CTFont are one class at Apple. The edits for a cast between them at `i`, if it is one.
func fontCast(_ e: [ExprSyntax], _ i: Int, _ imports: Set<String>) -> [(Range<Int>, String)]? {
    guard let cast = e[i].as(UnresolvedAsExprSyntax.self) else { return nil }
    let to = e[i + 1].trimmedDescription, names = [to] + (aliases[to] ?? []), isUIFont = names.contains("UIFont") || names.contains("UIKit.UIFont")
    guard let mark = cast.questionOrExclamationMark else {
        // `if case let font as UIFont = value` asks for the type, it casts nothing
        var above = Syntax(cast).parent
        while let p = above, p.is(ExprSyntax.self) || p.is(ExprListSyntax.self) || p.is(LabeledExprListSyntax.self) || p.is(LabeledExprSyntax.self) { above = p.parent }
        if above?.is(PatternSyntax.self) == true || e[i - 1].is(PatternExprSyntax.self) { return nil }
        guard let property = names.contains("CTFont") ? "._ctFont" : isUIFont ? "._uiFont" : nil else { return nil }
        return [(range(e[i - 1]).upperBound..<range(e[i + 1]).upperBound, property)]
    }
    // The attributes of a laid out piece of text hold a CTFont, and their keys are strings
    guard imports.contains("CoreText"), let read = isUIFont ? "_readFont" : names.contains("CTFont") ? "_readCTFont" : names.contains("[NSAttributedString.Key: Any]") ? "_readAttributes" : nil else { return nil }
    let from = range(e[i - 1])
    return [(from.lowerBound..<from.lowerBound, read + "("), (from.upperBound..<range(e[i + 1]).upperBound, ")" + (mark.text == "!" ? "!" : ""))]
}
/// `self.init(frame: f, configuration: c)` in a class member that the app adds to WKWebView, which isn't a class of Objective-C here:
/// WebKit makes an object of the class that is asked. `self.init(frame: f)` needs this only with the compiler that knows Objective-C.
func webViewMade(_ n: FunctionCallExprSyntax, withFrameOnly: Bool) -> [(Range<Int>, String)] {
    let labels = n.arguments.map { $0.label?.text }
    guard labels == ["frame", "configuration"] || withFrameOnly && labels == ["frame"], let open = n.leftParen, n.calledExpression.trimmedDescription == "self.init" else { return [] }
    var p = n.parent, isClassMember = false
    while let q = p {
        if q.is(InitializerDeclSyntax.self) || q.is(ClassDeclSyntax.self) { return [] }
        if let m = q.as(FunctionDeclSyntax.self)?.modifiers ?? q.as(VariableDeclSyntax.self)?.modifiers, m.contains(where: { ["class", "static"].contains($0.name.text) }) { isClassMember = true }
        if let e = q.as(ExtensionDeclSyntax.self) {
            return isClassMember && ["WKWebView", "WebKit.WKWebView"].contains(e.extendedType.trimmedDescription) ? [(range(n.calledExpression).lowerBound..<range(open).upperBound, "WKWebView._made(self, ")] : []
        }
        p = q.parent
    }
    return []
}
/// `let read = await Task.detached { read() }.value`: up to Swift 6.3 the call in the closure means the constant, not the function.
/// `members` are those of the type around it.
func callOfOwnName(_ n: FunctionCallExprSyntax, in members: Set<String>) -> (Range<Int>, String)? {
    guard let name = n.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text, members.contains(where: { $0.hasPrefix(name + "(") }) else { return nil }
    var p = n.parent, isInside = false, isNamed = false
    while let q = p, !q.is(FunctionDeclSyntax.self), !q.is(MemberBlockSyntax.self) {
        if q.is(ClosureExprSyntax.self) { isInside = true }
        if isInside, let b = q.as(PatternBindingSyntax.self), b.pattern.trimmedDescription == name { isNamed = true }
        p = q.parent
    }
    // A parameter of the function is nearer than a member of the type
    guard isNamed, let f = p?.as(FunctionDeclSyntax.self), !f.signature.parameterClause.parameters.contains(where: { ($0.secondName ?? $0.firstName).text == name }) else { return nil }
    let at = range(n).lowerBound
    return (at..<at, f.modifiers.contains { ["static", "class"].contains($0.name.text) } ? "Self." : "self.")
}
let modeBits: Set = ["S_IFMT", "S_IFIFO", "S_IFCHR", "S_IFDIR", "S_IFBLK", "S_IFREG", "S_IFLNK", "S_IFSOCK"]
/// `return (1, x)` from a function with `-> (Int, Double)?`, where `x` is a CGFloat: Swift before 6.4 makes it a Double in a pair, but not in
/// one that becomes an optional as well. `.some((1, x))` says the same in one step less.
func optionalPair(_ n: ReturnStmtSyntax) -> [(Range<Int>, String)] {
    guard let pair = n.expression?.as(TupleExprSyntax.self), pair.elements.count > 1 else { return [] }
    var type: TypeSyntax?, at = n.parent
    while let p = at {
        if p.is(ClosureExprSyntax.self) { return [] }
        if let f = p.as(FunctionDeclSyntax.self) { type = f.signature.returnClause?.type; break }
        if let b = p.as(PatternBindingSyntax.self) { type = b.typeAnnotation?.type; break }
        if p.is(DeclSyntax.self), !p.is(AccessorDeclSyntax.self) { return [] }
        at = p.parent
    }
    guard let whole = type?.as(OptionalTypeSyntax.self)?.wrappedType.as(TupleTypeSyntax.self), whole.elements.count == pair.elements.count,
          whole.elements.contains(where: { ["Double", "CGFloat"].contains($0.type.trimmedDescription) }) else { return [] }
    let r = range(pair)
    return [(r.lowerBound..<r.lowerBound, ".some("), (r.upperBound..<r.upperBound, ")")]
}
/// All that the compiler that knows Objective-C needs
/// Linux's headers have the numbers of protocols as Int, so a file that sees these and Apple's wouldn't compile.
func protocolNumber(_ n: DeclReferenceExprSyntax, _ imports: Set<String>) -> [(Range<Int>, String)] {
    let name = n.baseName.text
    guard name.hasPrefix("IPPROTO_"), ["IP", "ICMP", "TCP", "UDP", "IPV6", "ICMPV6", "RAW"].contains(String(name.dropFirst(8))), imports.contains("Darwin"),
          n.parent?.is(MemberAccessExprSyntax.self) != true else { return [] }
    return [(range(n), "Darwin." + name)]
}

final class FontCasts: SyntaxVisitor {
    let imports: Set<String>
    var edits: [(Range<Int>, String)] = []
    init(_ tree: SourceFileSyntax) {
        // Also in a file that stands in an `#if` as a whole
        func names(_ items: CodeBlockItemListSyntax) -> [String] {
            items.flatMap { one -> [String] in
                if let name = one.item.as(ImportDeclSyntax.self)?.path.first?.name.text { return [name] }
                return one.item.as(IfConfigDeclSyntax.self)?.clauses.flatMap { $0.elements?.as(CodeBlockItemListSyntax.self).map(names) ?? [] } ?? []
            }
        }
        imports = Set(names(tree.statements))
        super.init(viewMode: .sourceAccurate)
    }
    override func visit(_ n: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
        if ["mode_t", "off_t"].contains(n.baseName.text), imports.contains("Foundation"), n.parent?.is(MemberAccessExprSyntax.self) != true { edits.append((range(n), "Foundation.\(n.baseName.text)")) }
        edits += protocolNumber(n, imports)
        // The bits of a file's mode have the type of `mode_t`, see below.
        if n.parent?.is(MemberAccessExprSyntax.self) != true, imports.contains("Foundation"), modeBits.contains(n.baseName.text) { edits.append((range(n), "Foundation." + n.baseName.text)) }
// Reading it gives Linux's 32 bits next to modules that bring Dispatch along. An assignment stays as it is.
        if n.baseName.text == "st_mode", imports.contains("Foundation"), let m = n.parent?.as(MemberAccessExprSyntax.self), m.declName.id == n.id, m.base != nil, m.parent?.is(InOutExprSyntax.self) != true,
           !(m.parent?.as(ExprListSyntax.self).map { $0.first?.id == m.id && $0.dropFirst().first?.is(AssignmentExprSyntax.self) == true } ?? false) {
            let r = range(m)
            edits += [(r.lowerBound..<r.lowerBound, "Foundation.mode_t(truncatingIfNeeded: "), (r.upperBound..<r.upperBound, ")")]
        }
        return .visitChildren
    }
    override func visit(_ n: SequenceExprSyntax) -> SyntaxVisitorContinueKind {
        let e = Array(n.elements)
        for i in e.indices.dropFirst().dropLast() { edits += fontCast(e, i, imports) ?? [] }
        if e.count > 2, e[1].is(AssignmentExprSyntax.self), holdsCTFont(e[0]) { convert(range(e[2]).lowerBound..<range(e.last!).upperBound, e[2]) }
        return .visitChildren
    }
    /// Swift also takes a UIFont for a variable of the type CTFont.
    private func convert(_ value: Range<Int>, _ first: ExprSyntax) {
        if first.is(IfExprSyntax.self) || first.is(SwitchExprSyntax.self) || first.as(MemberAccessExprSyntax.self)?.base == nil && first.is(MemberAccessExprSyntax.self) || first.trimmedDescription.hasPrefix(".") { return }
        // A cast at the same place comes first, so that its own edits stay inside
        edits.insert((value.lowerBound..<value.lowerBound, "("), at: 0); edits.append((value.upperBound..<value.upperBound, ")._ctFont"))
    }
    /// Whether the nearest variable of that name says that it is a CTFont
    private func holdsCTFont(_ target: ExprSyntax) -> Bool {
        let member = target.as(MemberAccessExprSyntax.self), ofSelf = member?.base?.trimmedDescription == "self"
        guard let name = ofSelf ? member?.declName.baseName.text : target.as(DeclReferenceExprSyntax.self)?.baseName.text else { return false }
        func type(_ d: VariableDeclSyntax?) -> String? {
            d?.bindings.first { $0.pattern.trimmedDescription == name }.map { $0.typeAnnotation?.type.trimmedDescription ?? "" }
        }
        var p = target.parent
        while let q = p {
            if !ofSelf {
                if let t = q.as(CodeBlockItemListSyntax.self)?.lazy.compactMap({ type($0.item.as(VariableDeclSyntax.self)) }).first { return t == "CTFont" }
                let parameters = q.as(FunctionDeclSyntax.self)?.signature.parameterClause ?? q.as(InitializerDeclSyntax.self)?.signature.parameterClause
                if parameters?.parameters.contains(where: { ($0.secondName ?? $0.firstName).text == name }) == true { return false }
            }
            if let m = q.as(MemberBlockSyntax.self) { return m.members.lazy.compactMap { type($0.decl.as(VariableDeclSyntax.self)) }.first == "CTFont" }
            p = q.parent
        }
        return false
    }
    override func visit(_ n: PatternBindingSyntax) -> SyntaxVisitorContinueKind {
        if n.typeAnnotation?.type.trimmedDescription == "CTFont", let value = n.initializer?.value { convert(range(value), value) }
        return .visitChildren
    }
    override func visit(_ n: ReturnStmtSyntax) -> SyntaxVisitorContinueKind { edits += optionalPair(n); return .visitChildren }
    /// A struct that Swift gives an initializer, with a CTFont in it: a second initializer takes a UIFont too.
    override func visit(_ n: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        var given: [String] = [], set: [String] = [], hasFont = false
        for m in n.memberBlock.members {
            if m.decl.is(InitializerDeclSyntax.self) || m.decl.is(IfConfigDeclSyntax.self) { return .visitChildren }
            guard let v = m.decl.as(VariableDeclSyntax.self), !v.modifiers.contains(where: { ["static", "lazy"].contains($0.name.text) }) else { continue }
            for b in v.bindings where b.accessorBlock == nil {
                if v.bindingSpecifier.text == "let", b.initializer != nil { continue }
                guard v.attributes.isEmpty, !v.modifiers.contains(where: { ["private", "fileprivate"].contains($0.name.text) && $0.detail == nil }), v.bindings.count == 1,
                      let id = b.pattern.as(IdentifierPatternSyntax.self)?.identifier.text, let type = b.typeAnnotation?.type, !"\(type)".contains("->") else { return .visitChildren }
                let t = type.trimmedDescription, isFont = t == "CTFont" && b.initializer == nil
                hasFont = hasFont || isFont
                given.append("\(id): \(isFont ? "any _CTFontConvertible" : t)\(b.initializer.map { " = " + $0.value.trimmedDescription } ?? (v.bindingSpecifier.text == "var" && t.hasSuffix("?") ? " = nil" : ""))")
                set.append("self.\(id) = \(id)\(isFont ? "._ctFont" : "")")
            }
        }
        var path = [n.name.text], at = n.parent
        while let up = at {
            if up.is(FunctionDeclSyntax.self) || up.is(IfConfigDeclSyntax.self) || up.is(AccessorDeclSyntax.self) { return .visitChildren }
            if let outer = up.as(ExtensionDeclSyntax.self)?.extendedType.trimmedDescription ?? (up.asProtocol(DeclGroupSyntax.self) as? any NamedDeclSyntax)?.name.text { path.insert(outer, at: 0) }
            at = up.parent
        }
        if hasFont { added += "extension \(path.joined(separator: ".")) { @_disfavoredOverload init(\(given.joined(separator: ", "))) { \(set.joined(separator: "; ")) } }\n" }
        return .visitChildren
    }
    /// What goes after the end of the file
    var added = ""
    override func visit(_ n: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        if !isOverride(n.modifiers), argument(of: n.attributes, "objc") == nil { edits += bothFonts(n.name.text, n.signature, n.body) }
        return .visitChildren
    }
    /// The delegate of a watch's session is a protocol of Swift here, whose optional methods all exist.
    override func visit(_ n: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        var path: [String] = [], p = n.parent
        while let q = p {
            if let t = q.asProtocol(NamedDeclSyntax.self), q.isProtocol((any DeclGroupSyntax).self) { path.insert(t.name.text, at: 0) }
            if let t = q.as(ExtensionDeclSyntax.self) { path.insert(t.extendedType.trimmedDescription, at: 0) }
            p = q.parent
        }
        if let edit = callOfOwnName(n, in: all[path.joined(separator: ".")]?.names ?? []) { edits.append(edit) }
        edits += webViewMade(n, withFrameOnly: true)
        if imports.contains("WatchConnectivity"), let c = n.calledExpression.as(OptionalChainingExprSyntax.self), let m = c.expression.as(MemberAccessExprSyntax.self), m.base != nil,
           ["sessionWatchStateDidChange", "sessionReachabilityDidChange", "session"].contains(m.declName.baseName.text) { edits.append((c.questionMark.positionAfterSkippingLeadingTrivia.utf8Offset..<c.questionMark.endPositionBeforeTrailingTrivia.utf8Offset, "")) }
        return .visitChildren
    }
    /// A table of textures: a protocol of Metal counts as a class in Objective-C, but is one of Swift here.
    override func visit(_ n: GenericSpecializationExprSyntax) -> SyntaxVisitorContinueKind {
        if n.expression.trimmedDescription == "NSMapTable", let last = n.genericArgumentClause.arguments.last?.trimmedDescription, last.hasPrefix("MTL") || last.hasPrefix("any MTL") { edits.append((range(n.expression), "_MTLMapTable")) }
        return .visitChildren
    }
    override func visit(_ n: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
        if n.name.text == "NSMapTable", let last = n.genericArgumentClause?.arguments.last?.trimmedDescription, last.hasPrefix("MTL") || last.hasPrefix("any MTL") { edits.append((range(n.name), "_MTLMapTable")) }
        // Dispatch and others bring Linux's along, next to Darwin's from Foundation
        if ["mode_t", "off_t"].contains(n.name.text), imports.contains("Foundation") { edits.append((range(n.name), "Foundation.\(n.name.text)")) }
        return .visitChildren
    }
    /// `self.init(); self.init(radius: size)`: the compiler for Objective-C stops at a member that the second one reads, because `self` is about to be
    /// replaced. A constant before it holds the value.
    override func visit(_ n: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
        if !isOverride(n.modifiers) { edits += bothFonts("init", n.signature, n.body) }
        var isSecond = false
        for one in n.body?.statements ?? [] {
            guard let call = one.item.as(FunctionCallExprSyntax.self), call.calledExpression.trimmedDescription == "self.init" else { continue }
            if isSecond {
                var held = ""
                for (i, argument) in call.arguments.enumerated() {
                    let e = argument.expression, isMember = e.as(MemberAccessExprSyntax.self)?.base?.trimmedDescription == "self"
                    guard isMember || e.is(DeclReferenceExprSyntax.self) else { continue }
                    held += "let _sim\(i) = \(e.trimmedDescription); "
                    edits.append((e.positionAfterSkippingLeadingTrivia.utf8Offset..<e.endPositionBeforeTrailingTrivia.utf8Offset, "_sim\(i)"))
                }
                let at = call.positionAfterSkippingLeadingTrivia.utf8Offset
                if !held.isEmpty { edits.append((at..<at, held)) }
            }
            isSecond = true
        }
        return .visitChildren
    }
}
/// The source with the edits in it, each line and column that wasn't edited in its old place
func applying(_ edits: [(Range<Int>, String)], to bytes: [UInt8]) -> [UInt8] {
    var out: [UInt8] = [], at = 0
    for (range, text) in edits.sorted(by: { ($0.0.lowerBound, $0.0.isEmpty ? 0 : 1) < ($1.0.lowerBound, $1.0.isEmpty ? 0 : 1) }) where range.lowerBound >= at {
        out += bytes[at..<range.lowerBound]
        let old = bytes[range], lines = old.filter { $0 == 10 }.count
        out += Array(text.utf8)
        // Padding keeps the rest of the line in its column
        if lines == 0 { out += [UInt8](repeating: 32, count: max(0, old.count - text.utf8.count)) } else { out += [UInt8](repeating: 10, count: lines) }
        at = range.upperBound
    }
    return out + bytes[at...]
}
/// Unchanged files keep their date
func save(_ text: String, _ name: String) throws {
    let path = URL(fileURLWithPath: output).appendingPathComponent(name)
    try FileManager.default.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
    if (try? String(contentsOf: path, encoding: .utf8)) != text { try text.write(to: path, atomically: true, encoding: .utf8) }
}
enum Tables { case none, first, override }
func parentClass(_ name: String, _ all: [String: TypeInfo]) -> (base: String, key: String?) {
    let base = String(all[name]!.parent.prefix { $0 != "<" }.filter { $0 != " " })
    return (base, base.isEmpty ? nil : all.keys.sorted().first { ($0 == base || $0.hasSuffix("." + base)) && all[$0]!.isClass })
}
/// A class that inherits only from the module's own classes and protocols. UIKit never asks for its methods, unless some have @objc.
func isPlain(_ name: String, _ all: [String: TypeInfo]) -> Bool {
    var name = name, seen: Set = [name]
    while true {
        let (base, key) = parentClass(name, all)
        guard let key else { return base.isEmpty || valueProtocols.contains(base) || ownNames.contains(base) && aliases[base] == nil }
        guard seen.insert(key).inserted else { return false }
        name = key
    }
}
func tables(_ name: String, _ all: [String: TypeInfo]) -> Tables {
    guard let t = all[name], t.needsTable, !t.staysPrivate, isGeneric(name, all) else { return .none }
    if isPlain(name, all) {
        guard !t.actions.isEmpty else { return .none }
        var above = parentClass(name, all).key
        while let key = above { if tables(key, all) != .none { return .override }; above = parentClass(key, all).key }
        return .first
    }
    var parent = t.parent, seen: Set = [name]
    while !parent.isEmpty {
        let base = String(parent.prefix { $0 != "<" })
        guard let key = all.keys.sorted().first(where: { ($0 == base || $0.hasSuffix("." + base)) && all[$0]!.isClass }) else {
            return parent.contains("<") && !isFramework(base) ? .none : .first  // another module's class may have a table already
        }
        guard seen.insert(key).inserted else { return .none }
        if isGeneric(key, all) { return tables(key, all) == .none ? .none : .override }
        parent = all[key]!.parent
    }
    return .first
}
func inheritsLayer(_ name: String, _ all: [String: TypeInfo]) -> Bool { inherits(name, all) { $0.hasPrefix("CA") } }
func inherits(_ name: String, _ all: [String: TypeInfo], from wanted: (String) -> Bool) -> Bool {
    var parent = all[name]?.parent ?? "", seen: Set<String> = [name]
    while !parent.isEmpty, !wanted(parent) {
        guard let key = all.keys.sorted().first(where: { ($0 == parent || $0.hasSuffix("." + parent)) && all[$0]!.isClass }), seen.insert(key).inserted else { return false }
        parent = all[key]!.parent
    }
    return !parent.isEmpty && wanted(parent)
}
func identifier(_ file: String) -> String { file.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) && $0.isASCII ? String($0) : "_" }.joined() }
func tableName(_ type: String, _ id: String) -> String { "_simTable_\(identifier(type))_\(id)" }
func copyName(_ f: String) -> String { (f.hasPrefix("/") ? String(f.dropFirst()) : f).replacingOccurrences(of: "../", with: "_/") }

/// The lines that tell UIKit about the classes and extensions in one file.
func table(_ types: [String: TypeInfo], _ all: [String: TypeInfo], file: String, extends: (String) -> Bool) -> String {
    var out = "", calls: [String] = []
    let id = identifier(file)
    for (name, t) in types.sorted(by: { $0.key < $1.key }) {
        let whole = all[name]
        let isClass = whole?.isClass ?? false
        // An override of a method that the app itself adds: that one asks for it, so UIKit needn't know
        let own = Set(all.filter { isFramework($0.key) }.flatMap(\.value.added))
        var t = t
        if !t.replacedInExtension.isDisjoint(with: own) { t.extended.removeAll { line in own.contains { line.contains("\"\($0)\") {") } } }
        if !t.extended.isEmpty, whole?.isClass != true, extends(name) {
            let f = "_simExtend_\(id)_\(calls.count)"
            let part = "extension \(name) { nonisolated fileprivate static func \(f)() {\n\(t.extended.joined())} }"
            out += t.condition.isEmpty ? part + "\n" : "#if \(t.condition)\n\(part)\n#endif\n"
            calls.append(t.condition.isEmpty ? "\(name).\(f)()\n" : "#if \(t.condition)\n\(name).\(f)()\n#endif\n")
        }
        let generic = isGeneric(name, all), kind = tables(name, all)
        if generic, kind == .none || !t.isClass && (t.actions.isEmpty && t.outlets.isEmpty || !t.condition.isEmpty) { continue }
        guard isClass && (whole!.inherits || !t.actions.isEmpty) || (!isClass && (whole?.names == t.names || extends(name)) && !(t.actions.isEmpty && t.outlets.isEmpty) && whole?.isClass != true) else { continue }
        let f = generic ? tableName(name, id) : "_simObjC_\(id)_\(calls.count)", type = generic ? "Self" : name
        func when(_ condition: String, _ line: String) -> String { condition.isEmpty ? line + "\n" : "#if \(condition)\n\(line)\n#endif\n" }
        // One statement for each method: the compiler takes too long over a long list of closures
        // A class can add optional methods of a protocol that its base class adopts. Apple's Swift gives them to Objective-C, unless a class on
        // the way is generic. Swift here settles them with the base class, so its default looks in this table.
        let parent = whole?.parent ?? "", late = isClass && !parent.isEmpty && !isFramework(parent) && !comesFromGeneric(name, all) ? (t.isClass ? whole!.late : []).filter(mayAnswer) : []
        var actions = (t.actions.filter { !$0.isStatic } + late).map { a -> String in
            // A property that holds a closure may share the method's name, and the call would go to it
            // A late method may share its name with one that the class inherits from UIKit, such as display(_:).
            let clear = a.selector.hasPrefix("?") || whole?.overloaded.contains(swiftName(a.name, a.labels)) == true || overloads[swiftName(a.name, a.labels)] != nil || whole?.names.contains(a.name) == true
            let args = a.labels.enumerated().map { ($1 == "_" ? "" : $1 + ": ") + "a(\($0))" + (clear && !a.types[$0].isEmpty ? " as " + a.types[$0] : "") }.joined(separator: ", ")
            return when(a.condition == t.condition ? "" : a.condition, "m[\"\(a.selector)\"] = { o, a in \(a.returnsValue ? "return " : a.canThrow ? "_ = " : "")\(a.canThrow ? "try? " : "")o.`\(a.name)`(\(args))\(a.returnsValue ? "" : "; return nil") }")
        }
        // Core Animation reads and writes the properties of an app's own layers by name while it animates them
        let values = isClass && inheritsLayer(name, all) ? t.values : []
        actions += values.map { "m[\"\($0)\"] = { o, a in return o.\($0) }\n" }
        actions += t.outlets.map { "m[\"set\(capitalized($0)):\"] = { o, a in o.\($0) = a(0); return nil }\n" }
        // UIKit asks a class for these names, so one that means something else stays out.
        let names = t.names.subtracting(t.late.filter { optionals[swiftName($0.name, $0.labels)] != nil && !mayAnswer($0) }.map { swiftName($0.name, $0.labels) })
        let members = actions.isEmpty ? "[:]" : "m", make = actions.isEmpty ? "" : "\nvar m: [String: @MainActor @Sendable (\(type), UIKit::_SIMArguments) -> Any?] = [:]\n\(actions.joined())"
        out += when(t.condition, "extension \(name) { nonisolated \(generic ? "" : "fileprivate ")static func \(f)() { \(make)UIKit::_simMembers(\(type).self, [\(names.sorted().map { "\"\($0)\"" }.joined(separator: ", "))], \(members)) } }")
        if t.hasOwnInit, !generic, isClass {
            out += when(t.condition, "extension \(name) { nonisolated fileprivate static func \(f)_new() { UIKit::_simInit(\(name).self) { \(name)() } } }")
            calls.append(when(t.condition, "\(name).\(f)_new()"))
        }
        if !generic { calls.append(when(t.condition, "\(name).\(f)()")) } else if t.isClass, kind == .first { out += when(t.condition, "extension \(name): UIKit::_SIMGeneric {}") }
    }
    let uikit = internalImports && out.contains(": UIKit::_SIMGeneric {}") ? "\npublic import UIKit\n" : "\nimport UIKit\n"
    guard !calls.isEmpty else { return out.isEmpty ? "" : uikit + out }
    return uikit + out + "@used @section(\".init_array\") private let _simLoad_\(id): @convention(c) () -> Void = { UIKit::_simRegister {\n\(calls.joined())} }\n"
}

var files: [String] = [], output = ".", map = "", moduleName = "", framework: [String: [String: String]] = [:]
/// The optional methods of the app's own protocols
var ownOptionals: Set<String> = []
/// Whether a method can be one of an optional method's. One that takes a type of the app only shares its name with a method of UIKit's protocols.
func mayAnswer(_ f: Function) -> Bool {
    let name = swiftName(f.name, f.labels)
    guard optionals[name] != nil else { return false }
    return ownOptionals.contains(name) || !f.types.contains { t in
        let type = t.filter { !"?!() ".contains($0) }.components(separatedBy: ".").last!
        return declared.contains(type) && aliases[type] == nil
    }
}
/// The module is compiled with InternalImportsByDefault. A public class can only conform to a protocol of a public import then.
var internalImports = false
/// The Objective-C names of the methods in UIKit's protocols
nonisolated(unsafe) var protocols: [String: [String: String]] = [:]
/// For the compiler that knows Objective-C: only casts between UIFont and CTFont
var onlyCasts = false
/// Whether what names no actor belongs to the main one, as in new Xcode projects
nonisolated(unsafe) var mainActor = false
var arguments = CommandLine.arguments.dropFirst().makeIterator()
while let a = arguments.next() {
    switch a {
    case "--output": output = arguments.next()!
    case "--module": moduleName = arguments.next()!
    case "--internal-imports": internalImports = true
    case "--only-casts": onlyCasts = true
    case "--main-actor": mainActor = true
    case "--map": map = arguments.next()!
    case "--sources": files += try String(contentsOfFile: arguments.next()!, encoding: .utf8).split(separator: "\n").map(String.init)
    case "--selectors": framework = try JSONDecoder().decode([String: [String: String]].self, from: Data(contentsOf: URL(fileURLWithPath: arguments.next()!)))
    default: files.append(a)
    }
}
// Written by scripts/generate.py: the optional methods of UIKit's delegates
for name in framework.keys where name.hasPrefix("@") { protocols[String(name.dropFirst())] = framework.removeValue(forKey: name) }
for (name, value) in framework.removeValue(forKey: "?") ?? [:] { optionals[name] = value == "value" }
for (name, at) in framework.removeValue(forKey: "?overloads") ?? [:] { overloads[name] = Int(at) }
// MapKit is written in Swift, so these are not in that file.
for (name, givesValue) in ["viewFor": true, "rendererFor": true, "clusterAnnotationForMemberAnnotations": true, "selectionAccessoryFor": true, "didAdd": false, "regionWillChangeAnimated": false, "regionDidChangeAnimated": false,
                           "didSelect": false, "didDeselect": false, "annotationView:calloutAccessoryControlTapped": false, "annotationView:didChange:fromOldState": false, "didUpdate": false, "didFailToLocateUserWithError": false, "didChange:animated": false] {
    optionals["mapView(_:\(name):)"] = givesValue
}
for name in ["mapViewDidChangeVisibleRegion(_:)", "mapViewWillStartLoadingMap(_:)", "mapViewDidFinishLoadingMap(_:)", "mapViewDidFailLoadingMap(_:withError:)", "mapViewDidFinishRenderingMap(_:fullyRendered:)", "mapViewWillStartLocatingUser(_:)", "mapViewDidStopLocatingUser(_:)", "mapViewWillStartRenderingMap(_:)"] { optionals[name] = false }
files = files.filter { $0.hasSuffix(".swift") }
var copies: [String: String] = [:]
var all: [String: TypeInfo] = [:]
var declared: Set<String> = []
var parsed: [(String, [UInt8], SourceFileSyntax, [String: TypeInfo])] = []
/// Does the same with each item, on all cores, and returns the results in order.
func spread<T, R>(_ items: [T], _ work: (T) throws -> R) throws -> [R] {
    var results = [Result<R, Error>?](repeating: nil, count: items.count)
    results.withUnsafeMutableBufferPointer { slots in
        nonisolated(unsafe) let slots = slots, items = items, work = work
        DispatchQueue.concurrentPerform(iterations: items.count) { i in slots[i] = Result { try work(items[i]) } }
    }
    return try results.map { try $0!.get() }
}
for (f, text, tree, c) in try spread(files, { f in
    let text = try String(contentsOfFile: f, encoding: .utf8), tree = Parser.parse(source: text)
    let c = Collector(viewMode: .sourceAccurate)
    c.walk(tree)
    return (f, text, tree, c)
}) {
    if foundationNames.contains(where: { text.contains("." + $0) }) { PackageTypes(viewMode: .sourceAccurate).walk(tree) }
    parsed.append((f, Array(text.utf8), tree, c.types))
    declared.formUnion(c.declared)
    optionals.merge(c.optionals) { $1 }
    ownOptionals.formUnion(c.optionals.keys)
    aliases.merge(c.aliases) { $0 + $1 }
    fontRequirements.formUnion(c.fonts)
    let imports = c.types.contains { $0.value.isClass || !$0.value.opened.isEmpty } ? FontCasts(tree).imports : []
    for (name, t) in c.types {
        var m = all[name] ?? TypeInfo()
        if t.isClass { m.imports = imports }
        m.opened += t.opened.map { ($0.name, $0.line, $0.condition, imports) }
        m.isClass = m.isClass || t.isClass; m.isGeneric = m.isGeneric || t.isGeneric; m.isPrivate = m.isPrivate || t.isPrivate; m.inherits = m.inherits || t.inherits
        m.overloaded.formUnion(t.overloaded); m.overloaded.formUnion(m.names.intersection(t.names).filter { $0.hasSuffix(":)") })
        m.names.formUnion(t.names); m.hasInit = m.hasInit || t.hasInit; m.actions += t.actions; m.late += t.late; m.outlets += t.outlets; m.values += t.values; m.overrides += t.overrides; m.added.formUnion(t.added); m.replaced.formUnion(t.replaced); m.replacedInExtension.formUnion(t.replacedInExtension); if t.isClass { m.parent = t.parent }; m.extended += t.extended; m.replaced.formUnion(t.replaced)
        all[name] = m
    }
}
(frameworkNames, ownNames) = (Set(framework.keys), declared)
if onlyCasts {
    for case let (f, copy)? in try spread(parsed, { (f, bytes, tree, _) -> (String, String)? in
        let v = FontCasts(tree)
        v.walk(tree)
        // What stands in for the casts is UIKit's, and a file of a larger module may import only Core Text.
        if !v.edits.isEmpty, !v.imports.contains("UIKit"),
           let core = tree.statements.lazy.compactMap({ $0.item.as(ImportDeclSyntax.self) }).first(where: { $0.path.first?.name.text == "CoreText" }) {
            v.edits.append((range(core).upperBound..<range(core).upperBound, "; import UIKit"))
        }
        if v.edits.isEmpty && v.added.isEmpty && !map.isEmpty { return nil }
        try save(String(decoding: applying(v.edits, to: bytes), as: UTF8.self) + (v.added.isEmpty ? "" : "\n" + v.added), copyName(f))
        return (f, output + "/" + copyName(f))
    }) { copies[f] = copy }
    if !map.isEmpty { try JSONEncoder().encode(copies).write(to: URL(fileURLWithPath: map)) }
    exit(0)
}
// A class of another module can only override what stands in the class itself.
for (name, t) in all where t.isClass && !t.isGeneric && !isFramework(name) {
    let fit = t.opened.filter { $0.imports.isSubset(of: t.imports) && !t.overloaded.contains($0.name) }
    guard !fit.isEmpty else { continue }
    all[name]!.lifted = Set(fit.map(\.name)); all[name]!.added.subtract(all[name]!.lifted)
    all[name]!.overrides += fit.map { ($0.name, $0.line, $0.condition) }
}
// An override in an extension normally moves into the class. It can't when it overrides what another extension adds.
for (name, t) in all where t.isClass && !t.overrides.isEmpty {
    var moved: Set<String> = []
    for o in t.overrides {
        let owners = all.filter { $0.value.added.contains(o.name) }.map(\.key)
        var above: Set<String> = [], at = t.parent
        while !at.isEmpty, above.insert(at).inserted { at = all[at]?.parent ?? "" }
        if owners.contains(where: { isFramework($0) || above.contains($0) }) { moved.insert(o.name) }
    }
    all[name]!.replaced.formUnion(moved); all[name]!.overrides.removeAll { moved.contains($0.name) }
}
/// Whether a class derives from NSObject itself and overrides `awakeFromNib`, which Linux Foundation doesn't have.
func wakes(_ name: String) -> Bool {
    guard all[name]?.isClass == true, all[name]!.replaced.contains("awakeFromNib()") else { return false }
    var at = name, seen: Set<String> = []
    while let next = all[at]?.parent, !next.isEmpty, seen.insert(at).inserted { if isFramework(at) { return false }; at = next }
    return at == "NSObject" || at == "Foundation.NSObject"
}
for i in parsed.indices {
    for name in parsed[i].3.keys where parsed[i].3[name]!.replaced.contains("awakeFromNib()") && wakes(name) {
        let f = Function(name: "awakeFromNib", selector: "awakeFromNib", labels: [], returnsValue: false, isStatic: false)
        parsed[i].3[name]!.actions.append(f); all[name]!.actions.append(f)
    }
}
/// Whether a class of the app comes from one of UIKit's in the end, also where only the file of its base class imports UIKit.
func isFromUIKit(_ name: String) -> Bool {
    var at = name, seen: Set<String> = []
    while let next = all[at]?.parent, !next.isEmpty, seen.insert(at).inserted { at = next }
    return at != name && at.hasPrefix("UI") && isFramework(at)
}
let moduleHasUIKit = parsed.contains { String(decoding: $0.1, as: UTF8.self).contains(#/(?m)^[^\/\n]*\bimport UIKit\b/#) }
let written = try spread(parsed) { (f, bytes, tree, types) -> (String, String)? in
    let r = Rewriter(all, declared, framework)
    r.usesErrorKeys = String(decoding: bytes, as: UTF8.self).contains("NSError.UserInfoKey")
    r.storages = Set(String(decoding: bytes, as: UTF8.self).matches(of: #/\b(\w+)\s*:\s*NSTextStorage\b/#).map { String($0.1) })
    r.walk(tree)
    let original = String(decoding: bytes, as: UTF8.self)
    // Selector is in Foundation at Apple
    let wantsUIKit = r.usesUIKitNames && !r.imports.isDisjoint(with: ["SwiftUI", "StoreKit"]) || r.usesSelector && !r.imports.isDisjoint(with: ["Foundation", "ObjectiveC", "SwiftUI", "StoreKit"])
    // These bring UIKit with them, so their delegates can be written without importing it
    let bringUIKit: Set = ["AuthenticationServices", "AVFoundation", "AVKit", "MediaPlayer", "MessageUI", "MetalKit", "Photos", "PhotosUI", "QuartzCore", "QuickLook", "SafariServices", "WebKit"]
    // Swift also finds UIKit's delegate protocols when only another file of the module imports UIKit
    let takesCalls = moduleHasUIKit && original.contains(#/(?m)^[^\/\n]*\b(?:class|extension)\b[^{\n]*:[^{]*?\bUI[A-Z]\w*(?:Delegate\w*|DataSource\w*|Updating|Responder)\b/#.wordBoundaryKind(.simple))
    let usesUIKit = original.contains("import UIKit") || takesCalls || wantsUIKit || !r.imports.isDisjoint(with: bringUIKit) || types.contains { !$0.value.actions.isEmpty || !$0.value.extended.isEmpty && isFramework($0.key) || $0.value.isClass && (isFromUIKit($0.key) || inherits($0.key, all) { ["CIFilter", "CoreImage.CIFilter"].contains($0) }) }  // Core Image asks for a filter's values by name
    if usesUIKit {
        for (name, t) in types.sorted(by: { $0.key < $1.key }) where t.isClass {
            // See _SIMResponder. A subclass of it could not call its `super.init()`
            if t.parent == "UIResponder", !declared.contains("UIResponder"), all[name]?.hasInit != true, !all.values.contains(where: { $0.parent == name || $0.parent.hasSuffix("." + name) }) { r.edits.append((t.parentRange, "UIKit::_SIMResponder")) }
            let kind = tables(name, all)
            guard kind != .none else { continue }
            let own = parsed.filter { $0.0 == f || $0.3[name].map { !$0.isClass && !$0.actions.isEmpty && $0.condition.isEmpty } ?? false }
            let calls = own.map { tableName(name, identifier(copyName($0.0))) + "()" }.joined(separator: "; ")
            r.edits.append((t.body..<t.body, " nonisolated public \(kind == .override ? "override " : "")class func _simTables() { \(calls) };"))
        }
    }
    if !r.defaults.isEmpty { r.edits.append((bytes.count..<bytes.count, "\n" + r.defaults)) }
    let out = applying(r.edits, to: bytes)
    let name = copyName(f)
    var text = String(decoding: out, as: UTF8.self)
    // Foundation for Linux refuses this in async functions, where iOS allows it. The file's own version goes first.
    if text.contains("Timer.scheduledTimer("), text.contains("withTimeInterval:"), !declared.contains("Timer") {
        text += """

        \(r.imports.contains("Foundation") ? "" : r.access + "import Foundation")
        fileprivate extension Foundation.Timer {
            @preconcurrency @discardableResult static func scheduledTimer(withTimeInterval interval: Foundation.TimeInterval, repeats: Bool, block: @escaping @Sendable (Foundation.Timer) -> Void) -> Foundation.Timer {
                let t = Foundation.Timer(timeInterval: interval, repeats: repeats, block: block)
                Foundation.RunLoop.current.add(t, forMode: .default)
                return t
            }
        }

        """
    }
    let importsIt = wantsUIKit && !r.imports.contains("UIKit") ? "\n\(r.access)import UIKit\n" : ""
    var more = usesUIKit ? table(types, all, file: name) { isFramework($0) } : ""
    if !more.isEmpty, !importsIt.isEmpty { more = more.replacingOccurrences(of: "\nimport UIKit\n", with: importsIt) }
    let brought = more.isEmpty ? importsIt : ""
    let result = text + more + brought
    if Array(result.utf8) == bytes && !map.isEmpty { return nil }
    try save(result, name)
    return (f, output + "/" + name)
}
for case let (f, copy)? in written { copies[f] = copy }
if !map.isEmpty { try JSONEncoder().encode(copies).write(to: URL(fileURLWithPath: map)) }
