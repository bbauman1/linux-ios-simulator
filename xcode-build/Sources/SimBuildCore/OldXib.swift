import Foundation

/// Turns a XIB as Interface Builder wrote them before Xcode 5, an archive of its own objects, into the document it writes today.
struct OldXib {
    private(set) var warnings: [String] = []
    private var byID: [String: XMLTree] = [:]
    /// Interface Builder's number for an object, which stays the same in newer files and in `.strings` files.
    private var numbers: [String: String] = [:]
    private var flat: [String: String] = [:]
    private var connections: [String: [XMLTree]] = [:]
    private var autolayout = false

    static func read(_ archive: XMLTree) -> (document: XMLTree, warnings: [String])? {
        guard archive.name == "archive", archive.attributes["type"]?.contains("InterfaceBuilder3") == true,
              let data = archive.children.first(where: { $0.name == "data" }) else { return nil }
        guard archive.attributes["type"]?.contains("CocoaTouch") == true else {
            return (XMLTree(name: "document", attributes: ["targetRuntime": "MacOSX.Cocoa"]), [])
        }
        var reader = OldXib()
        let document = reader.document(data)
        return (document, reader.warnings)
    }

    // MARK: The archive

    private func resolve(_ node: XMLTree?) -> XMLTree? {
        guard let node, node.name == "reference" else { return node?.name == "nil" ? nil : node }
        return node.attributes["ref"].flatMap { byID[$0] }
    }
    private func child(_ node: XMLTree?, _ key: String) -> XMLTree? { resolve(node?.children.first { $0.attributes["key"] == key }) }
    private func text(_ node: XMLTree?, _ key: String) -> String? { child(node, key).map(text) }
    private func text(_ node: XMLTree) -> String {
        if let value = node.attributes["value"] { return value }
        guard node.attributes["type"] == "base64-UTF8" else { return node.text }
        var encoded = node.text.filter { !$0.isWhitespace }
        while encoded.count % 4 != 0 { encoded += "=" }
        return Data(base64Encoded: encoded).map { String(decoding: $0, as: UTF8.self) } ?? node.text
    }
    private func list(_ node: XMLTree?, _ key: String) -> [XMLTree] { list(child(node, key)) }
    private func list(_ node: XMLTree?) -> [XMLTree] {
        (node?.children ?? []).filter { $0.attributes["key"] != "EncodedWithXMLCoder" }.compactMap(resolve)
    }
    /// A dictionary is written in one of three ways.
    private func dictionary(_ node: XMLTree?) -> [(String, XMLTree)] {
        guard let node else { return [] }
        let keys = list(node, "dict.sortedKeys"), values = child(node, "dict.values")
        if !keys.isEmpty { return Array(zip(keys.map(text), list(values))) }
        if node.children.contains(where: { $0.attributes["key"] == "NS.key.0" }) {
            return node.children.compactMap { key in
                guard let n = key.attributes["key"], n.hasPrefix("NS.key."), let value = child(node, "NS.object." + n.dropFirst(7)) else { return nil }
                return (text(key), value)
            }
        }
        return node.children.compactMap { value in value.attributes["key"].flatMap { key in resolve(value).map { (key, $0) } } }
    }

    private mutating func index(_ node: XMLTree) {
        if let id = node.attributes["id"], node.name != "reference" { byID[id] = node }
        for child in node.children { index(child) }
    }
    private mutating func warn(_ text: String) { if !warnings.contains(text) { warnings.append(text) } }

    private mutating func document(_ data: XMLTree) -> XMLTree {
        index(data)
        autolayout = text(data, "IBDocument.UseAutolayout") == "YES"
        let container = child(data, "IBDocument.Objects")
        for record in list(child(container, "objectRecords"), "orderedObjects") {
            guard let id = text(record, "objectID") ?? text(record, "id"), let archived = child(record, "object")?.attributes["id"] else { continue }
            numbers[archived] = id
        }
        for (key, value) in dictionary(child(container, "flattenedProperties")) where key.hasSuffix(".CustomClassName") { flat[key] = text(value) }
        for record in list(container, "connectionRecords") { connection(child(record, "connection"), id: text(record, "connectionID") ?? text(record, "id")) }

        let objects = XMLTree(name: "objects", attributes: [:])
        for root in list(data, "IBDocument.RootObjects") {
            if root.attributes["class"] == "IBProxyObject" {
                var attributes = ["placeholderIdentifier": text(root, "IBProxiedObjectIdentifier") ?? ""]
                attributes["id"] = id(root)
                let placeholder = XMLTree(name: "placeholder", attributes: attributes)
                addConnections(root, to: placeholder)
                objects.children.append(placeholder)
            } else if let object = object(root) {
                objects.children.append(object)
            }
        }
        let result = XMLTree(name: "document", attributes: ["type": "com.apple.InterfaceBuilder3.CocoaTouch.XIB", "targetRuntime": "iOS.CocoaTouch"])
        result.children = [objects]
        return result
    }

    private func id(_ node: XMLTree) -> String? { node.attributes["id"].map { numbers[$0] ?? "old-" + $0 } }

    private mutating func connection(_ node: XMLTree?, id: String?) {
        guard let node, let source = child(node, "source")?.attributes["id"], let destination = child(node, "destination").flatMap(self.id),
              let label = text(node, "label") else { return }
        var attributes = ["destination": destination]
        attributes["id"] = id
        let name: String
        switch node.attributes["class"] {
        case "IBCocoaTouchOutletConnection": name = "outlet"; attributes["property"] = label
        case "IBCocoaTouchOutletCollectionConnection": name = "outletCollection"; attributes["property"] = label
        case "IBCocoaTouchEventConnection", "IBActionConnection":
            name = "action"; attributes["selector"] = label
            // The number of the event's bit, counted from 1
            if let bit = text(node, "IBEventType").flatMap(Int.init), bit > 0, bit < 32 { attributes["eventType"] = NibSchema.events.first { $0.value == 1 << (bit - 1) }?.key }
        default: return warn("a connection of the kind \(node.attributes["class"] ?? "?") is not supported")
        }
        connections[source, default: []].append(XMLTree(name: name, attributes: attributes))
    }
    private func addConnections(_ node: XMLTree, to element: XMLTree) {
        guard let own = node.attributes["id"].flatMap({ connections[$0] }) else { return }
        let all = XMLTree(name: "connections", attributes: [:])
        all.children = own
        element.children.append(all)
    }

    // MARK: Objects

    private static let kinds = ["IBMKMapView": "mapView", "IBUILongPressGestureRecognizer": "pongPressGestureRecognizer", "IBUIWebView": "view",
                                "IBGLKView": "view", "IBUIProxyObject": "customObject"]
    /// Older names whose attribute or key isn't the same without the prefix.
    private static let names = ["enabledStates": "", "systemItemIdentifier": "systemItem", "hidesSteadyStateAnimating": "hidesWhenStopped",
                                "autoshrinkMode": "", "minimumValue": "minValue", "maximumValue": "maxValue"]
    /// What has no effect when the app runs, and references to what an object is in.
    private static func isForEditor(_ name: String) -> Bool {
        name.hasPrefix("simulated") || name.hasPrefix("accessibility") || ["font", "toolbar", "navigationBar", "navigationItem", "parentViewController", "horizontal", "targetRuntime", "interfaceOrientation",
            "tableView", "tabBar", "viewController", "wantsFullScreenLayout", "showsSelectionImmediatelyOnTouchBegin"].contains(name)
    }

    private mutating func object(_ node: XMLTree, key: String? = nil) -> XMLTree? {
        guard let type = node.attributes["class"] else { return nil }
        var kind = Self.kinds[type] ?? (type.hasPrefix("IBUI") ? Self.lowered(String(type.dropFirst(4))) : type)
        if NibSchema.elements[kind] == nil {
            let replacement = child(node, "NSvFlags") != nil ? "view" : "customObject"
            warn("\(type) is not supported; using \(NibSchema.elements[replacement]!.className)")
            kind = replacement
        }
        var attributes: [String: String] = [:]
        attributes["key"] = key
        attributes["id"] = id(node)
        attributes["customClass"] = id(node).flatMap { flat[$0 + ".CustomClassName"] }
        if type == "IBUIWebView", attributes["customClass"] == nil { attributes["customClass"] = "UIWebView" }
        var children: [XMLTree] = [], states: [String: (attributes: [String: String], children: [XMLTree])] = [:]
        if NibSchema.isKind(kind, of: "view") { geometry(node, &attributes, &children) }

        for entry in node.children {
            guard let full = entry.attributes["key"], full.hasPrefix("IB"), let value = resolve(entry) else { continue }
            var name = Self.lowered(String(full.dropFirst(full.hasPrefix("IBUI") ? 4 : 2)))
            name = Self.names[name] ?? name
            if name.isEmpty || name == "font" && child(node, "IBUIFontDescription") == nil && addFont(value, to: &children) { continue }
            if kind == "button", let (state, part) = Self.state(name) {
                let attribute = part.isEmpty ? nil : Self.lowered(part)
                var own = states[state] ?? (["key": state], [])
                switch attribute {
                case "title": own.attributes["title"] = text(value)
                case "image", "backgroundImage": own.attributes[attribute!] = text(value, "NSResourceName")
                case "titleColor", "titleShadowColor": if let color = color(value, key: attribute!) { own.children.append(color) }
                default: break
                }
                states[state] = own
                continue
            }
            if Self.isForEditor(name) { continue }
            switch (name, value.attributes["class"]) {
            case ("fontDescription", _): _ = addFont(value, to: &children)
            case ("textInputTraits", _): children.append(traits(value))
            case ("nibName", _) where NibSchema.isKind(kind, of: "viewController"): attributes["nibName"] = text(value)
            case ("segmentTitles", _): children.append(segments(value))
            case ("numberOfSegments", _), ("segmentWidths", _), ("segmentContentOffsets", _), ("segmentEnabledStates", _), ("segmentImages", _): break
            case ("segmentControlStyle", _): break
            case ("viewControllers", _):
                let all = XMLTree(name: "viewControllers", attributes: [:])
                all.children = list(value).compactMap { object($0) }
                children.append(all)
            case ("leftBarButtonItem", _), ("rightBarButtonItem", _), ("backBarButtonItem", _), ("titleView", _), ("view", _), ("contentView", _), ("tabBarItem", _),
                 ("rootViewController", _), ("tableHeaderView", _), ("tableFooterView", _), ("accessoryView", _), ("backgroundView", _), ("customView", _):
                if let made = object(value, key: name) { children.append(made) }
            case ("items", _):
                let all = XMLTree(name: "items", attributes: [:])
                all.children = list(value).compactMap { object($0) }
                children.append(all)
            case (_, "NSColor"): if let color = color(value, key: name) { children.append(color) }
            case (_, "NSCustomResource"): attributes[name] = text(value, "NSResourceName")
            case (_, .some(let other)) where other.hasPrefix("IBUI") && NibSchema.elements[Self.lowered(String(other.dropFirst(4)))] != nil:
                if let made = object(value, key: name) { children.append(made) }
            default: plain(name, value, of: kind, &attributes, &children)
            }
        }
        // The item of a view controller, which is otherwise a reference back
        if NibSchema.isKind(kind, of: "viewController"), let item = child(node, "IBUINavigationItem"), let made = object(item, key: "navigationItem") { children.append(made) }
        if kind == "navigationController", let bar = child(node, "IBUINavigationBar"), let made = object(bar, key: "navigationBar") { children.append(made) }
        if kind == "tabBarController", let bar = child(node, "IBUITabBar"), let made = object(bar, key: "tabBar") { children.append(made) }
        // Left out when they have their usual value. Newer files always have them.
        if kind == "slider" { for (name, usual) in [("value", "0.5"), ("minValue", "0.0"), ("maxValue", "1")] where attributes[name] == nil { attributes[name] = usual } }

        // The views that have a name of their own are among the subviews too.
        let named = Set(["IBUIContentView", "IBUITableHeaderView", "IBUITableFooterView", "IBUIAccessoryView", "IBUIBackgroundView"].compactMap { child(node, $0)?.attributes["id"] })
        let subviews = list(node, "NSSubviews").filter { $0.attributes["id"].map(named.contains) != true }.compactMap { object($0) }
        if !subviews.isEmpty {
            let all = XMLTree(name: "subviews", attributes: [:])
            all.children = subviews
            children.append(all)
        }
        for (_, state) in states.sorted(by: { $0.key < $1.key }) {
            let element = XMLTree(name: "state", attributes: state.attributes)
            element.children = state.children
            children.append(element)
        }
        let result = XMLTree(name: kind, attributes: attributes)
        result.children = children
        addConnections(node, to: result)
        return result
    }

    private static func lowered(_ text: String) -> String { text.prefix(1).lowercased() + text.dropFirst() }

    private static func state(_ name: String) -> (String, String)? {
        for state in ["normal", "highlighted", "disabled", "selected"] where name.hasPrefix(state) {
            let part = String(name.dropFirst(state.count))
            if ["Title", "TitleColor", "TitleShadowColor", "Image", "BackgroundImage"].contains(part) { return (state, part) }
        }
        return nil
    }

    private mutating func plain(_ name: String, _ value: XMLTree, of kind: String, _ attributes: inout [String: String], _ children: inout [XMLTree]) {
        let text = text(value)
        switch NibSchema.rule(name, of: kind) {
        case .ignore, .handled: break
        case .bool: attributes[name] = ["YES", "1", "true"].contains(text) ? "YES" : "NO"
        case .number, .string, .localized, .image: attributes[name] = text
        case .choice(_, let values), .create(_, let values):
            if values[text] != nil { attributes[name] = text; return }
            guard let number = Int(text) else { return warn("\(name) of \(text) on \(kind) is not supported") }
            // Styles that are gone have a number beyond the last one.
            if let known = values.filter({ $0.value == number }).keys.min() { attributes[name] = known } else { warn("\(name) \(number) on \(kind) is not supported") }
        case nil:
            let numbers = Self.numbers(text)
            if numbers.count == 2, ["shadowOffset", "contentSize", "itemSize"].contains(name) {
                children.append(XMLTree(name: "size", attributes: ["key": name, "width": "\(numbers[0])", "height": "\(numbers[1])"]))
            } else if numbers.count == 4, name.hasSuffix("nset") || name.hasSuffix("nsets") {
                // A rectangle that holds the top and left edge, then the bottom and right one
                children.append(XMLTree(name: "inset", attributes: ["key": name, "minX": "\(numbers[0])", "minY": "\(numbers[1])", "maxX": "\(numbers[2])", "maxY": "\(numbers[3])"]))
            } else {
                warn("\(name) on \(kind) is not supported")
            }
        }
    }

    /// The numbers in `{{20, 20}, {160, 37}}` and the like
    private static func numbers(_ text: String) -> [Double] {
        text.hasPrefix("{") ? text.split { "{}, \n\t".contains($0) }.compactMap { Double($0) } : []
    }

    // MARK: Views

    private mutating func geometry(_ node: XMLTree, _ attributes: inout [String: String], _ children: inout [XMLTree]) {
        var frame = text(node, "NSFrame").map(Self.numbers) ?? []
        if frame.count != 4 { frame = [0, 0] + (text(node, "NSFrameSize").map(Self.numbers) ?? [0, 0]) }
        if frame.count == 4 {
            children.append(XMLTree(name: "rect", attributes: ["key": "frame", "x": "\(frame[0])", "y": "\(frame[1])", "width": "\(frame[2])", "height": "\(frame[3])"]))
        }
        let flags = UInt32(truncatingIfNeeded: text(node, "NSvFlags").flatMap { Int($0) } ?? 0x112)
        if flags & 0x8000_0000 != 0 { attributes["hidden"] = "YES" }
        var mask = ["key": "autoresizingMask"]
        for (name, bit) in NibSchema.autoresizing where flags & UInt32(bit) != 0 { mask[name] = "YES" }
        if autolayout { attributes["translatesAutoresizingMaskIntoConstraints"] = "NO" }
        children.append(XMLTree(name: "autoresizingMask", attributes: mask))

        let constraints = (list(node, "NSViewConstraints")).compactMap { constraint($0) }
        if !constraints.isEmpty {
            let all = XMLTree(name: "constraints", attributes: [:])
            all.children = constraints
            children.append(all)
        }
        // {250, 250} and {750, 750}: across, then down
        for (key, names) in [("NSHuggingPriority", ["horizontalHuggingPriority", "verticalHuggingPriority"]),
                             ("NSAntiCompressionPriority", ["horizontalCompressionResistancePriority", "verticalCompressionResistancePriority"])] {
            guard let pair = text(node, key).map(Self.numbers), pair.count == 2 else { continue }
            for (name, value) in zip(names, pair) { attributes[name] = "\(value)" }
        }
    }

    private func constraint(_ node: XMLTree) -> XMLTree? {
        func attribute(_ key: String) -> String? {
            guard let number = text(node, key).flatMap(Int.init) else { return nil }
            return NibSchema.layoutAttributes.filter { $0.value == number }.keys.min()
        }
        guard let first = attribute("firstAttribute") else { return nil }
        var result = ["firstAttribute": first]
        result["id"] = id(node)
        result["firstItem"] = child(node, "firstItem").flatMap(id)
        if let second = child(node, "secondItem"), let name = attribute("secondAttribute") { result["secondItem"] = id(second); result["secondAttribute"] = name }
        switch text(node, "relation") {
        case "-1": result["relation"] = "lessThanOrEqual"
        case "1": result["relation"] = "greaterThanOrEqual"
        default: break
        }
        func number(_ key: String) -> String? {
            guard let value = child(node, key) else { return nil }
            return text(value, "value") ?? (value.attributes["class"] == nil ? text(value) : nil)
        }
        result["multiplier"] = number("multiplier")
        result["constant"] = number("constant")
        result["priority"] = number("priority")
        return XMLTree(name: "constraint", attributes: result)
    }

    // MARK: Values

    private func color(_ node: XMLTree, key: String) -> XMLTree? {
        var attributes = ["key": key]
        func values(_ name: String) -> [String]? {
            guard let value = child(node, name) else { return nil }
            var encoded = value.text.filter { !$0.isWhitespace }
            while encoded.count % 4 != 0 { encoded += "=" }
            return Data(base64Encoded: encoded).map { String(decoding: $0, as: UTF8.self).split { $0 == " " || $0 == "\0" }.map(String.init) }
        }
        if let white = values("NSWhite"), let first = white.first {
            attributes["white"] = first
            attributes["alpha"] = white.count > 1 ? white[1] : "1"
        } else if let rgb = values("NSRGB"), rgb.count >= 3 {
            (attributes["red"], attributes["green"], attributes["blue"]) = (rgb[0], rgb[1], rgb[2])
            attributes["alpha"] = rgb.count > 3 ? rgb[3] : "1"
        } else if let inner = child(node, "NSColor") {
            // One with a name, and how it looked
            return color(inner, key: key)
        } else {
            return nil
        }
        return XMLTree(name: "color", attributes: attributes)
    }

    /// Either a description, or in the oldest files the font itself
    private func addFont(_ node: XMLTree, to children: inout [XMLTree]) -> Bool {
        var attributes = ["key": "fontDescription"]
        if let size = text(node, "pointSize") ?? text(node, "NSSize") { attributes["pointSize"] = size }
        if let type = text(node, "type") {
            attributes["type"] = ["2": "boldSystem", "3": "italicSystem"][type] ?? "system"
        }
        let name = text(node, "name") ?? text(node, "NSName")
        if let name, text(node, "type") == nil || text(node, "type") == "0" {
            // The system's own font was Helvetica.
            switch name {
            case "Helvetica": attributes["type"] = "system"
            case "Helvetica-Bold": attributes["type"] = "boldSystem"
            case "Helvetica-Oblique": attributes["type"] = "italicSystem"
            default:
                attributes["name"] = name
                attributes["family"] = text(node, "family")
            }
        }
        children.append(XMLTree(name: "fontDescription", attributes: attributes))
        return true
    }

    private mutating func traits(_ node: XMLTree) -> XMLTree {
        var attributes = ["key": "textInputTraits"]
        for entry in node.children {
            guard let full = entry.attributes["key"], full.hasPrefix("IBUI") else { continue }
            let name = Self.lowered(String(full.dropFirst(4)))
            switch NibSchema.textInputTraits[name] {
            case .bool: attributes[name] = text(entry) == "YES" ? "YES" : "NO"
            case .choice(_, let values): attributes[name] = Int(text(entry)).flatMap { number in values.filter { $0.value == number }.keys.min() }
            case nil: if !["returnKeyAutomaticallyEnabled"].contains(name) { warn("\(name) on text input is not supported") }
            default: break
            }
        }
        return XMLTree(name: "textInputTraits", attributes: attributes)
    }

    private func segments(_ titles: XMLTree) -> XMLTree {
        let result = XMLTree(name: "segments", attributes: [:])
        result.children = list(titles).map { XMLTree(name: "segment", attributes: ["title": $0.name == "string" ? text($0) : ""]) }
        return result
    }
}
