import Foundation

/// Compiles storyboards and XIBs. The output is described in contracts/compiled-nibs.md.
public final class NibCompiler {
    public private(set) var warnings: [Diagnostic] = []
    private let path: String
    /// Stands in for classes whose module is "the target".
    private let moduleName: String
    private var seen: Set<String> = []
    private var fallbackColors: [String: NibValue] = [:]

    private init(path: String, moduleName: String) {
        self.path = path
        self.moduleName = moduleName
    }

    /// Xcode 8 wrote some frames as distances from the edges of the view around them. Turns them into plain ones.
    private static func replaceInsets(in element: XMLTree, width: Double, height: Double) {
        if let i = element.children.firstIndex(where: { $0.name == "frame" && $0.attributes["key"] == "frameInset" }) {
            let inset = element.children[i].attributes.compactMapValues(Double.init), w = inset["width"], h = inset["height"]
            let x = inset["minX"] ?? inset["maxX"].map { width - $0 - (w ?? 0) } ?? 0, y = inset["minY"] ?? inset["maxY"].map { height - $0 - (h ?? 0) } ?? 0
            element.children[i] = XMLTree(name: "rect", attributes: ["key": "frame", "x": "\(x)", "y": "\(y)",
                "width": "\(w ?? width - x - (inset["maxX"] ?? 0))", "height": "\(h ?? height - y - (inset["maxY"] ?? 0))"])
        }
        let own = element.children.first { $0.name == "rect" && $0.attributes["key"] == "frame" }?.attributes
        for child in element.children { replaceInsets(in: child, width: own?["width"].flatMap(Double.init) ?? width, height: own?["height"].flatMap(Double.init) ?? height) }
    }

    /// The compiled document, or nil if it is not for iOS.
    public static func compile(_ path: String, moduleName: String) throws -> (output: NibValue?, warnings: [Diagnostic]) {
        var found = XMLTree.read(path)
        let old = found.flatMap(OldXib.read)
        if let old { found = old.document }
        guard let document = found, document.name == "document" else {
            throw SimBuildError("\(path): error: not a storyboard or XIB that this can read")
        }
        replaceInsets(in: document, width: 0, height: 0)
        let compiler = NibCompiler(path: path, moduleName: moduleName)
        guard document.attributes["targetRuntime"]?.hasPrefix("iOS") == true else {
            compiler.warn("skipped, because it is not for iOS")
            return (nil, compiler.warnings)
        }
        old?.warnings.forEach(compiler.warn)
        let isStoryboard = document.child("scenes") != nil || document.attributes["type"]?.contains("Storyboard") == true
        return (isStoryboard ? compiler.storyboard(document) : compiler.nib(document), compiler.warnings)
    }

    private func warn(_ message: String) {
        if seen.insert(message).inserted { warnings.append(Diagnostic(severity: .warning, message: message, path: path)) }
    }

    // MARK: Documents

    private func storyboard(_ document: XMLTree) -> NibValue {
        readColors(document)
        var scenes: [NibValue] = []
        var identifiers: [String: NibValue] = [:]
        for scene in document.child("scenes")?.children ?? [] {
            var contents = topLevel(scene.child("objects"))
            // The controller comes first; the rest are objects that sit beside it in the scene.
            guard let controller = scene.child("objects")?.children.first(where: { $0.attributes["sceneMemberID"] == "viewController" }),
                  let id = controller.attributes["id"] else { continue }
            contents["controller"] = .string(id)
            if let name = controller.attributes["storyboardIdentifier"] { identifiers[name] = .string(id) }
            scenes.append(.object(contents))
        }
        var result: [String: NibValue] = ["version": .int(1), "scenes": .array(scenes), "identifiers": .object(identifiers)]
        if let initial = document.attributes["initialViewController"] { result["initial"] = .string(initial) }
        return .object(result)
    }

    private func nib(_ document: XMLTree) -> NibValue {
        readColors(document)
        var result = topLevel(document.child("objects"))
        result["version"] = .int(1)
        return .object(result)
    }

    private func readColors(_ document: XMLTree) {
        for resource in document.child("resources")?.children ?? [] {
            guard let name = resource.attributes["name"], let color = resource.child("color") else { continue }
            fallbackColors[resource.name + "/" + name] = self.color(color)
        }
    }

    private func topLevel(_ objects: XMLTree?) -> [String: NibValue] {
        var placeholders: [String: NibValue] = [:]
        var result: [NibValue] = []
        for element in objects?.children ?? [] {
            if element.name == "exit" {
                placeholders[element.attributes["id"] ?? ""] = .object(["kind": .string("exit")])
                continue
            }
            guard element.name == "placeholder" else {
                result.append(object(element))
                continue
            }
            var value = connections(element)
            switch element.attributes["placeholderIdentifier"] {
            case "IBFilesOwner": value["kind"] = .string("owner")
            case "IBFirstResponder": value["kind"] = .string("firstResponder")
            case let name:
                value["kind"] = .string("external")
                if let name { value["identifier"] = .string(name) }
            }
            placeholders[element.attributes["id"] ?? ""] = .object(value)
        }
        return ["objects": .array(result), "placeholders": .object(placeholders)]
    }

    // MARK: Objects

    private func object(_ element: XMLTree, existing: String? = nil) -> NibValue {
        var kind = element.name
        if NibSchema.elements[kind] == nil {
            kind = element.child("rect") != nil ? "view" : "customObject"
            warn("<\(element.name)> is not supported; using \(NibSchema.elements[kind]!.className)")
        }
        let isView = NibSchema.isKind(kind, of: "view")
        var result = connections(element)
        var properties: [String: NibValue] = [:]
        var create: [String: NibValue] = [:]
        result["class"] = .string(NibSchema.elements[kind]!.className)
        let id = element.attributes["id"]
        if let id { result["id"] = .string(id) }
        if let name = element.attributes["customClass"] {
            result["customClass"] = .string(name)
            let module = element.attributes["customModuleProvider"] == "target" ? moduleName : element.attributes["customModule"]
            if let module, !module.isEmpty { result["customModule"] = .string(module) }
        }
        if let existing { result["existing"] = .string(existing) }

        apply(element, kind: kind, id: id, properties: &properties, create: &create)
        if isView { view(element, kind: kind, properties: &properties, result: &result) }

        for child in element.children {
            let key = child.attributes["key"]
            switch child.name {
            case "rect", "autoresizingMask", "constraints", "connections", "variation", "viewLayoutGuide", "userDefinedRuntimeAttributes",
                 "accessibility": break // Read elsewhere.
            case "freeformSimulatedSizeMetrics", "simulatedNavigationBarMetrics", "simulatedToolbarMetrics", "simulatedTabBarMetrics",
                 "simulatedStatusBarMetrics", "simulatedOrientationMetrics", "simulatedScreenMetrics", "canvasLocation": break
            case "size" where ["freeformSize", "intrinsicContentSize"].contains(key): break
            case "point" where key == "canvasLocation": break
            case "nil": break // The default.
            case "subviews":
                result[kind == "stackView" ? "arrangedSubviews" : "subviews"] = .array(child.children.map { subview in
                    // Cells with a standard style make these views themselves.
                    object(subview, existing: subview.attributes["id"].flatMap { builtInViews[$0] })
                })
            case "layoutGuides":
                var guides: [String: NibValue] = [:]
                for guide in child.children {
                    guard let type = guide.attributes["type"], let id = guide.attributes["id"] else { continue }
                    guides[type + "LayoutGuide"] = .string(id)
                }
                result["guides"] = .object(guides)
            case "prototypes", "cells":
                result["prototypes"] = .array(child.children.map { object($0) })
            case "sections":
                result["sections"] = .array(child.children.map(section))
            case "segments":
                result["segments"] = .array(child.children.map { segment in
                    var value: [String: NibValue] = [:]
                    if let title = segment.attributes["title"] { value["title"] = .string(title) }
                    if let image = image(segment, "image") { value["image"] = image }
                    if segment.attributes["enabled"] == "NO" { value["enabled"] = .bool(false) }
                    return .object(value)
                })
            case "state":
                let state = NibSchema.states[key ?? "normal"] ?? 0
                result["states", default: .array([])].append(buttonState(child, state: state, id: id))
            case "items", "viewControllers", "toolbarItems", "leftBarButtonItems", "rightBarButtonItems":
                properties[child.name] = .array(child.children.map { .object(["object": object($0)]) })
            case "gestureRecognizers", "keyCommands", "animations", "designables", "inferredMetricsTieBreakers": break
            case "textInputTraits":
                for (name, value) in child.attributes { set(name, value, rule: NibSchema.textInputTraits[name], element: child, id: nil,
                                                            properties: &properties, create: &create) }
            case "extendedEdge": properties["edgesForExtendedLayout"] = flags(child, NibSchema.edges)
            case "dataDetectorType": properties["dataDetectorTypes"] = flags(child, NibSchema.dataDetectors)
            case "blurEffect", "vibrancyEffect":
                // Vibrancy holds the blur that it belongs to.
                var blur = child
                if child.name == "vibrancyEffect" {
                    create["vibrancyEffectStyle"] = .int(child.attributes["style"].flatMap { NibSchema.vibrancyStyles[$0] } ?? 0)
                    blur = child.children.first { $0.name == "blurEffect" } ?? child
                }
                let name = blur.attributes["style"] ?? "regular"
                if NibSchema.blurStyles[name] == nil { warn("blur style \(name) is not supported") }
                create["blurEffectStyle"] = .int(NibSchema.blurStyles[name] ?? 4)
            default:
                guard let key else {
                    warn("<\(child.name)> in <\(element.name)> is not supported")
                    continue
                }
                if key == "customSize" { continue }  // How large Interface Builder draws a cell
                if let value = value(child, key: key, id: id) {
                    properties[key == "fontDescription" ? "font" : key] = value
                } else if NibSchema.elements[child.name] != nil {
                    // UIKit makes these itself and only lets you change them.
                    let isFixed = ["contentView", "navigationItem", "navigationBar", "toolbar", "tabBar"].contains(key)
                    if key == "sectionHeaderView" || key == "sectionFooterView" {
                        result[key] = object(child)
                    } else {
                        var made = object(child)
                        // Xcode writes 1000 x 1000 for the bar of a tab bar controller. The controller places its bars itself.
                        if ["navigationBar", "toolbar", "tabBar"].contains(key), case .object(var node) = made, case .object(var own)? = node["properties"] {
                            own["frame"] = nil; node["properties"] = .object(own); made = .object(node)
                        }
                        properties[key] = .object([isFixed ? "configure" : "object": made])
                    }
                } else {
                    warn("<\(child.name) key=\"\(key)\"> in <\(element.name)> is not supported")
                }
            }
        }
        if properties["attributedText"] != nil { ["font", "textColor", "text"].forEach { properties[$0] = nil } }
        if kind == "button", let font = properties.removeValue(forKey: "font") { properties["titleLabel.font"] = font }
        if kind == "collectionViewFlowLayout", element.attributes["automaticEstimatedItemSize"] == "YES" {
            properties["estimatedItemSize"] = .string("automatic")
        }
        if kind == "activityIndicatorView", properties["hidesWhenStopped"] == nil { properties["hidesWhenStopped"] = .bool(false) }
        // A controller in a XIB whose view is in another one
        if let name = element.attributes["nibName"], NibSchema.isKind(kind, of: "viewController") { create["nibName"] = .string(name) }
        if let spacing = element.attributes["pageSpacing"].flatMap(Double.init) { create["pageSpacing"] = .number(spacing) }
        if let name = element.attributes["reuseIdentifier"] { result["reuseIdentifier"] = .string(name) }
        if kind == "tableViewCell", let height = element.attributes["rowHeight"].flatMap(Double.init), height > 0 {
            result["rowHeight"] = .number(height)
        }
        for key in ["storyboardName", "referencedIdentifier", "bundleIdentifier"] where kind == "viewControllerPlaceholder" {
            if let value = element.attributes[key] { result[key] = .string(value) }
        }
        if let storyboardIdentifier = element.attributes["storyboardIdentifier"] {
            result["storyboardIdentifier"] = .string(storyboardIdentifier)
        }
        accessibility(element.child("accessibility"), id: id, into: &properties)
        let custom = (element.child("userDefinedRuntimeAttributes")?.children ?? []).compactMap(runtimeAttribute)
        if !custom.isEmpty { result["runtimeAttributes"] = .array(custom) }
        if !properties.isEmpty { result["properties"] = .object(properties) }
        if !create.isEmpty { result["create"] = .object(create) }
        return .object(result)
    }

    /// Ids of views in a table cell that the cell's style provides.
    private var builtInViews: [String: String] = [:]

    private func apply(_ element: XMLTree, kind: String, id: String?, properties: inout [String: NibValue], create: inout [String: NibValue]) {
        if kind == "tableViewCell" {
            for name in ["textLabel", "detailTextLabel", "imageView"] {
                if let id = element.attributes[name] { builtInViews[id] = name }
            }
        }
        for (name, value) in element.attributes {
            // A view without constraints of its own, which Xcode pins where it stands
            if name == "translatesAutoresizingMaskIntoConstraints", element.attributes["fixedFrame"] == "YES" || element.children.contains(where: { $0.attributes["key"] == "autoresizingMask" }) { continue }
            set(name, value, rule: NibSchema.rule(name, of: kind), element: element, id: id, properties: &properties, create: &create)
        }
    }

    private func set(_ name: String, _ value: String, rule: NibSchema.Rule?, element: XMLTree, id: String?,
                     properties: inout [String: NibValue], create: inout [String: NibValue]) {
        func raw(_ values: [String: Int]) -> NibValue? {
            if let raw = values[value] ?? values[value.lowercased()] { return .int(raw) }
            warn("\(name)=\"\(value)\" on <\(element.name)> is not supported")
            return nil
        }
        switch rule {
        case nil: warn("\(name) on <\(element.name)> is not supported")
        case .ignore, .handled: break
        case .bool(let key): properties[key] = .bool(value == "YES")
        case .number(let key): properties[key] = Double(value).map(NibValue.number)
        case .string(let key): properties[key] = .string(value)
        case .localized(let key): properties[key] = localized(value, id, name)
        case .image(let key): properties[key] = image(element, name)
        case .choice(let key, let values): properties[key] = raw(values)
        case .create(let key, let values): create[key] = raw(values)
        }
    }

    private func view(_ element: XMLTree, kind: String, properties: inout [String: NibValue], result: inout [String: NibValue]) {
        if let frame = element.child("rect") { properties["frame"] = numbers("rect", frame, ["x", "y", "width", "height"]) }
        if let mask = element.child("autoresizingMask") {
            properties["autoresizingMask"] = flags(mask, NibSchema.autoresizing)
        } else if element.attributes["translatesAutoresizingMaskIntoConstraints"] != "NO" {
            properties["autoresizingMask"] = .int(0)
        }
        var priorities: [String: NibValue] = [:]
        for (name, key) in [("horizontalHuggingPriority", "horizontalHugging"), ("verticalHuggingPriority", "verticalHugging"),
                            ("horizontalCompressionResistancePriority", "horizontalResistance"),
                            ("verticalCompressionResistancePriority", "verticalResistance")] {
            if let value = element.attributes[name].flatMap(Double.init) { priorities[key] = .number(value) }
        }
        if !priorities.isEmpty { result["priorities"] = .object(priorities) }
        if element.attributes["spacingType"] == "standard" { properties["spacing"] = .string("system") }

        var guides: [String: NibValue] = [:]
        for guide in element.children where guide.name == "viewLayoutGuide" {
            guard let key = guide.attributes["key"], let id = guide.attributes["id"] else { continue }
            guides[key == "safeArea" ? "safeAreaLayoutGuide" : key] = .string(id)
        }
        if !guides.isEmpty { result["guides"] = .object(guides) }

        let owner = element.attributes["id"] ?? ""
        let constraints = (element.child("constraints")?.children ?? []).compactMap { constraint($0, owner: owner) }
        if !constraints.isEmpty { result["constraints"] = .array(constraints) }
        let variations = element.children.filter { $0.name == "variation" }.compactMap { variation($0, of: element, kind: kind) }
        if !variations.isEmpty { result["variations"] = .array(variations) }
    }

    private func constraint(_ element: XMLTree, owner: String) -> NibValue? {
        // Only there to keep Interface Builder happy.
        if element.attributes["placeholder"] == "YES" { return nil }
        func anchor(_ side: String) -> NibValue? {
            guard let name = element.attributes[side + "Attribute"] else { return nil }
            guard let attribute = NibSchema.layoutAttributes[name] else {
                warn("constraint attribute \(name) is not supported")
                return nil
            }
            return .object(["item": .string(element.attributes[side + "Item"] ?? owner), "attribute": .int(attribute)])
        }
        guard let first = anchor("first") else { return nil }
        var result: [String: NibValue] = ["first": first]
        if let second = anchor("second") { result["second"] = second }
        if let id = element.attributes["id"] { result["id"] = .string(id) }
        if let name = element.attributes["identifier"] { result["identifier"] = .string(name) }
        switch element.attributes["relation"] {
        case "lessThanOrEqual": result["relation"] = .int(-1)
        case "greaterThanOrEqual": result["relation"] = .int(1)
        default: break
        }
        if let text = element.attributes["multiplier"] {
            let parts = text.split { $0 == ":" || $0 == "/" }.compactMap { Double($0) }
            if let ratio = parts.count == 2 && parts[1] != 0 ? parts[0] / parts[1] : parts.first { result["multiplier"] = .number(ratio) }
        }
        for name in ["constant", "priority"] {
            if let value = element.attributes[name].flatMap(Double.init) { result[name] = .number(value) }
        }
        let variations = element.children.filter { $0.name == "variation" }.compactMap { child -> NibValue? in
            guard var value = traits(child) else { return nil }
            for name in ["constant", "priority"] {
                if let number = child.attributes[name].flatMap(Double.init) { value[name] = .number(number) }
            }
            return .object(value)
        }
        if !variations.isEmpty { result["variations"] = .array(variations) }
        return .object(result)
    }

    /// `heightClass=regular-widthClass=compact`. Empty for the variation that applies when no other does.
    private func traits(_ element: XMLTree) -> [String: NibValue]? {
        var result: [String: NibValue] = [:]
        let key = element.attributes["key"] ?? "default"
        if key == "default" { return result }
        for part in key.split(separator: "-") {
            let pair = part.split(separator: "=").map(String.init)
            guard pair.count == 2, ["widthClass", "heightClass"].contains(pair[0]) else {
                warn("variation \(key) is not supported")
                return nil
            }
            result[pair[0]] = .string(pair[1])
        }
        return result
    }

    private func variation(_ element: XMLTree, of owner: XMLTree, kind: String) -> NibValue? {
        guard var result = traits(element) else { return nil }
        for mask in element.children where mask.name == "mask" {
            guard let key = mask.attributes["key"] else { continue }
            for (name, prefix) in [("exclude", "remove"), ("include", "add")] {
                let ids = mask.children.filter { $0.name == name }.compactMap { $0.attributes["reference"] }
                if !ids.isEmpty { result[prefix + (key == "subviews" ? "Subviews" : "Constraints")] = .array(ids.map(NibValue.string)) }
            }
        }
        var properties: [String: NibValue] = [:]
        var create: [String: NibValue] = [:]
        apply(element, kind: kind, id: nil, properties: &properties, create: &create)
        for child in element.children {
            guard let key = child.attributes["key"], child.name != "mask" else { continue }
            guard let value = value(child, key: key, id: nil) else {
                warn("<\(child.name)> in a variation is not supported")
                continue
            }
            let name = key == "fontDescription" ? "font" : key
            properties[kind == "button" && name == "font" ? "titleLabel.font" : name] = value
        }
        if !properties.isEmpty { result["properties"] = .object(properties) }
        return .object(result)
    }

    private func section(_ element: XMLTree) -> NibValue {
        var result: [String: NibValue] = ["cells": .array((element.child("cells")?.children ?? []).map { object($0) })]
        for name in ["headerTitle", "footerTitle"] {
            if let text = element.attributes[name] { result[name] = localized(text, element.attributes["id"], name) }
        }
        for child in element.children where child.name == "string" {
            if let key = child.attributes["key"] { result[key] = localized(string(child), element.attributes["id"], key) }
        }
        return .object(result)
    }

    private func buttonState(_ element: XMLTree, state: Int, id: String?) -> NibValue {
        var result: [String: NibValue] = ["state": .int(state)]
        let name = element.attributes["key"] ?? "normal"
        for (key, text) in element.attributes {
            switch key {
            case "title": result["title"] = localized(text, id, name + "Title")
            case "image", "backgroundImage": result[key] = image(element, key)
            case "key", "catalog": break
            default: warn("\(key) on <state> is not supported")
            }
        }
        for child in element.children where child.name != "nil" {
            guard let key = child.attributes["key"] else { continue }
            switch (child.name, key) {
            case ("string", "title"): result[key] = localized(string(child), id, name + "Title")
            case ("preferredSymbolConfiguration", _): result["symbolConfiguration"] = symbolConfiguration(child)
            default:
                if let value = value(child, key: key, id: nil) { result[key] = value } else { warn("<\(child.name)> in <state> is not supported") }
            }
        }
        return .object(result)
    }

    // MARK: Connections

    private func connections(_ element: XMLTree) -> [String: NibValue] {
        var lists: [String: [NibValue]] = [:]
        for item in element.child("connections")?.children ?? [] {
            let from = item.attributes
            var value: [String: NibValue] = [:]
            func copy(_ names: String...) { for name in names { if let text = from[name] { value[name] = .string(text) } } }
            switch item.name {
            case "outlet":
                copy("property", "destination")
                lists["outlets", default: []].append(.object(value))
            case "outletCollection":
                copy("property", "destination")
                if from["appends"] == "YES" { value["appends"] = .bool(true) }
                lists["outletCollections", default: []].append(.object(value))
            case "action":
                copy("selector", "destination")
                if let event = from["eventType"] {
                    if NibSchema.events[event] == nil { warn("control event \(event) is not supported") }
                    value["events"] = NibSchema.events[event].map(NibValue.int)
                }
                lists["actions", default: []].append(.object(value))
            case "segue":
                copy("id", "destination", "kind", "identifier", "relationship", "destinationCreationSelector", "customClass", "customModule",
                     "unwindAction")
                if from["customModuleProvider"] == "target" { value["customModule"] = .string(moduleName) }
                if let anchor = from["popoverAnchorView"] ?? from["popoverAnchorBarButtonItem"] { value["popoverAnchor"] = .string(anchor) }
                if let style = from["modalPresentationStyle"] { value["modalPresentationStyle"] = NibSchema.presentationStyles[style].map(NibValue.int) }
                if let style = from["modalTransitionStyle"] { value["modalTransitionStyle"] = NibSchema.transitionStyles[style].map(NibValue.int) }
                if from["animates"] == "NO" { value["animates"] = .bool(false) }
                if let arrows = item.child("popoverArrowDirection") { value["popoverArrowDirection"] = flags(arrows, NibSchema.popoverArrows) }
                lists["segues", default: []].append(.object(value))
            default: warn("<\(item.name)> connection is not supported")
            }
        }
        return lists.mapValues(NibValue.array)
    }

    // MARK: Values

    /// A value written as a child element. Nil if the element is an object.
    private func value(_ element: XMLTree, key: String, id: String?) -> NibValue? {
        switch element.name {
        case "color": return color(element)
        case "nil": return .null
        case "string", "mutableString":
            return id == nil ? .string(string(element)) : localized(string(element), id, key)
        case "real": return element.attributes["value"].flatMap(Double.init).map(NibValue.number)
        case "integer": return element.attributes["value"].flatMap(Double.init).map(NibValue.number)
        case "bool", "boolean": return .bool(element.attributes["value"] == "YES")
        case "rect": return numbers("rect", element, ["x", "y", "width", "height"])
        case "size", "value": return numbers("size", element, ["width", "height"])
        case "point": return numbers("point", element, ["x", "y"])
        case "inset": return numbers("insets", element, ["minY", "minX", "maxY", "maxX"])
        case "edgeInsets": return numbers("insets", element, ["top", "left", "bottom", "right"])
        case "directionalEdgeInsets": return numbers("directionalInsets", element, ["top", "leading", "bottom", "trailing"])
        case "fontDescription", "font": return font(element)
        case "attributedString": return attributed(element)
        case "date":
            return .object(["date": .number(element.attributes["timeIntervalSinceReferenceDate"].flatMap(Double.init) ?? 0)])
        case "locale": return element.attributes["localeIdentifier"].map { .object(["locale": .string($0)]) }
        case "timeZone": return element.attributes["name"].map { .object(["timeZone": .string($0)]) }
        case "textAttributes":
            var result: [String: NibValue] = [:]
            for child in element.children {
                switch child.attributes["key"] {
                case "textColor": result["foregroundColor"] = color(child)
                case "fontDescription": result["font"] = font(child)
                default: break
                }
            }
            return .object(["textAttributes": .object(result)])
        case "navigationBarAppearance", "toolbarAppearance", "tabBarAppearance": return .object(["object": object(element)])
        case "imageReference": return image(element, "image")
        case "preferredSymbolConfiguration": return symbolConfiguration(element)
        case "listContentConfiguration":
            var result: [String: NibValue] = [:]
            for name in ["text", "secondaryText"] { result[name] = element.attributes[name].map { localized($0, id, name) } }
            result["image"] = image(element, "image")
            return .object(["listContentConfiguration": .object(result)])
        case "buttonConfiguration": return buttonConfiguration(element, id: id)
        default: return nil
        }
    }

    private func numbers(_ tag: String, _ element: XMLTree, _ names: [String]) -> NibValue {
        .object([tag: .array(names.map { .number(element.attributes[$0].flatMap(Double.init) ?? 0) })])
    }

    private func flags(_ element: XMLTree, _ values: [String: Int]) -> NibValue {
        var result = 0
        for (name, value) in element.attributes where value == "YES" {
            if let flag = values[name] { result |= flag } else { warn("\(name) on <\(element.name)> is not supported") }
        }
        return .int(result)
    }

    private func string(_ element: XMLTree) -> String {
        let text = element.text
        if element.attributes["base64-UTF8"] == "YES" {
            var encoded = text.filter { !$0.isWhitespace }
            while encoded.count % 4 != 0 { encoded += "=" }
            if let data = Data(base64Encoded: encoded) { return String(decoding: data, as: UTF8.self) }
            warn("a base64 string could not be read")
        }
        return text
    }

    /// The key is the one Interface Builder uses in the `.strings` files of other languages.
    private func localized(_ text: String, _ id: String?, _ name: String) -> NibValue {
        guard let id else { return .string(text) }
        return .object(["string": .string(text), "key": .string(id + "." + name)])
    }

    private func image(_ element: XMLTree, _ attribute: String) -> NibValue? {
        guard let name = element.attributes[attribute] else { return nil }
        var result: [String: NibValue] = ["image": .string(name)]
        if element.attributes["catalog"] == "system" { result["system"] = .bool(true) }
        if let scale = element.attributes["symbolScale"] { result["scale"] = .string(scale) }
        return .object(result)
    }

    private func color(_ element: XMLTree) -> NibValue? {
        let from = element.attributes
        for (attribute, resource) in [("systemColor", "systemColor"), ("cocoaTouchSystemColor", "systemColor")] {
            guard let name = from[attribute] else { continue }
            var result: [String: NibValue] = ["systemColor": .string(name)]
            result["fallback"] = fallbackColors[resource + "/" + name] ?? components(from)
            return .object(result)
        }
        if let name = from["name"] {
            var result: [String: NibValue] = ["namedColor": .string(name)]
            result["fallback"] = fallbackColors["namedColor/" + name]
            return .object(result)
        }
        if let result = components(from) { return result }
        warn("a color could not be read")
        return nil
    }

    private func components(_ from: [String: String]) -> NibValue? {
        func number(_ name: String) -> Double? { from[name].flatMap(Double.init) }
        let alpha = number("alpha") ?? 1
        let values: [Double]
        if let white = number("white") {
            values = [white, white, white, alpha]
        } else if let red = number("red"), let green = number("green"), let blue = number("blue") {
            values = [red, green, blue, alpha]
        } else {
            return nil
        }
        var result: [String: NibValue] = ["color": .array(values.map(NibValue.number))]
        if from["customColorSpace"] == "displayP3" { result["space"] = .string("display-p3") }
        return .object(result)
    }

    private func font(_ element: XMLTree) -> NibValue {
        let from = element.attributes
        var result: [String: NibValue] = [:]
        if let size = (from["pointSize"] ?? from["size"]).flatMap(Double.init) { result["size"] = .number(size) }
        if let style = from["style"] {
            result["textStyle"] = .string(style)
        } else if let name = from["name"] {
            result["name"] = .string(name)
            if let family = from["family"] { result["family"] = .string(family) }
        } else {
            let type = from["type"] ?? from["metaFont"] ?? "system"
            var weight = type.lowercased().contains("bold") ? 0.4 : 0
            if let name = from["weight"] {
                if let known = NibSchema.fontWeights[name] { weight = known } else { warn("font weight \(name) is not supported") }
            }
            result["weight"] = .number(weight)
            if type.lowercased().contains("italic") { result["italic"] = .bool(true) }
        }
        return .object(["font": .object(result)])
    }

    private func attributed(_ element: XMLTree) -> NibValue {
        .object(["attributedString": .array(element.children.filter { $0.name == "fragment" }.map { fragment in
            var result: [String: NibValue] = ["string": .string(fragment.attributes["content"] ?? fragment.child("string").map(string)
                ?? fragment.child("mutableString").map(string) ?? "")]
            for attribute in fragment.child("attributes")?.children ?? [] {
                guard let key = attribute.attributes["key"] else { continue }
                if attribute.name == "paragraphStyle" {
                    result[key] = paragraph(attribute)
                } else if let value = value(attribute, key: key, id: nil) {
                    result[key] = value
                } else {
                    warn("text attribute \(key) is not supported")
                }
            }
            return .object(result)
        })])
    }

    private func paragraph(_ element: XMLTree) -> NibValue {
        var result: [String: NibValue] = [:]
        for (name, text) in element.attributes {
            switch name {
            case "key": break
            case "alignment": result[name] = NibSchema.textAlignments[text].map(NibValue.int)
            case "lineBreakMode": result[name] = NibSchema.lineBreakModes[text.lowercased()].map(NibValue.int)
            case "baseWritingDirection": result[name] = .int(["leftToRight": 0, "rightToLeft": 1][text] ?? -1)
            case "allowsDefaultTighteningForTruncation": result[name] = .bool(text == "YES")
            default:
                if let number = Double(text) { result[name] = .number(number) } else { warn("paragraph style \(name) is not supported") }
            }
        }
        return .object(["paragraphStyle": .object(result)])
    }

    private func symbolConfiguration(_ element: XMLTree) -> NibValue {
        var result: [String: NibValue] = [:]
        for name in ["scale", "weight", "configurationType"] { if let text = element.attributes[name] { result[name] = .string(text) } }
        if let size = element.attributes["pointSize"].flatMap(Double.init) { result["size"] = .number(size) }
        if let font = element.child("fontDescription") { result["font"] = self.font(font)["font"] }
        return .object(["symbolConfiguration": .object(result)])
    }

    private func buttonConfiguration(_ element: XMLTree, id: String?) -> NibValue {
        var result: [String: NibValue] = [:]
        for (name, text) in element.attributes {
            switch name {
            case "key": break
            case "style": result[name] = .string(text)
            case "title", "subtitle": result[name] = localized(text, id, "configuration." + name)
            case "image": result[name] = image(element, name)
            case "catalog": break
            case "imagePlacement", "cornerStyle", "buttonSize", "titleAlignment": result[name] = .string(text)
            case "imagePadding", "titlePadding": result[name] = Double(text).map(NibValue.number)
            case "showsActivityIndicator": result[name] = .bool(text == "YES")
            default: warn("\(name) on <buttonConfiguration> is not supported")
            }
        }
        for child in element.children {
            guard let key = child.attributes["key"] else { continue }
            if let value = value(child, key: key, id: nil) {
                result[["fontDescription", "titleFontDescription"].contains(key) ? "font" : key] = value
            } else {
                warn("<\(child.name)> in <buttonConfiguration> is not supported")
            }
        }
        return .object(["buttonConfiguration": .object(result)])
    }

    private func accessibility(_ element: XMLTree?, id: String?, into properties: inout [String: NibValue]) {
        guard let element else { return }
        for (name, text) in element.attributes {
            switch name {
            case "key": break
            case "label", "hint", "value":
                properties["accessibility" + name.capitalized] = localized(text, id, "accessibility" + name.capitalized)
            case "identifier": properties["accessibilityIdentifier"] = .string(text)
            default: warn("accessibility \(name) is not supported")
            }
        }
        for child in element.children {
            switch (child.name, child.attributes["key"]) {
            case ("accessibilityTraits", _): properties["accessibilityTraits"] = flags(child, NibSchema.accessibilityTraits)
            case ("bool", "isElement"): properties["isAccessibilityElement"] = .bool(child.attributes["value"] == "YES")
            case ("string", let key?): properties["accessibility" + key.capitalized] = localized(string(child), id, "accessibility" + key.capitalized)
            default: warn("accessibility <\(child.name)> is not supported")
            }
        }
    }

    private func runtimeAttribute(_ element: XMLTree) -> NibValue? {
        guard let keyPath = element.attributes["keyPath"] else { return nil }
        let text = element.attributes["value"]
        var value: NibValue?
        switch element.attributes["type"] {
        case "boolean": value = .bool(text == "YES")
        case "string", "localizedString": value = .string(text ?? element.child("string").map(string) ?? "")
        case "image": value = image(element, "value")
        case "nil": value = .null
        default: value = element.children.first.flatMap { self.value($0, key: "value", id: nil) }
        }
        guard let value else {
            warn("runtime attribute \(keyPath) of type \(element.attributes["type"] ?? "?") is not supported")
            return nil
        }
        return .object(["keyPath": .string(keyPath), "value": value])
    }
}

private extension XMLTree {
    /// Only a direct child, unlike `first`.
    func child(_ name: String) -> XMLTree? { children.first { $0.name == name } }
}

private extension NibValue {
    mutating func append(_ value: NibValue) {
        if case .array(let values) = self { self = .array(values + [value]) }
    }
}
