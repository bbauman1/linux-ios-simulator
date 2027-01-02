import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

/// A small element tree, for schemes, workspaces and Interface Builder files.
final class XMLTree {
    let name: String
    let attributes: [String: String]
    var children: [XMLTree] = []
    var text = ""

    init(name: String, attributes: [String: String]) {
        self.name = name
        self.attributes = attributes
    }

    static func read(_ path: String) -> XMLTree? {
        FileManager.default.contents(atPath: path).map(withoutPictures).flatMap(parse)
    }

    /// Interface Builder keeps copies of pictures in its files. The reader refuses texts of more than 10 MB, and nothing here needs them.
    static func withoutPictures(_ data: Data) -> Data {
        guard data.count > 9_000_000 else { return data }
        var result = Data(), rest = data[...]
        while let start = rest.range(of: Data("<mutableData".utf8)), let end = rest[start.upperBound...].range(of: Data("</mutableData>".utf8)) {
            result += rest[..<start.lowerBound]
            rest = rest[end.upperBound...]
        }
        return result + rest
    }

    static func parse(_ data: Data) -> XMLTree? {
        let builder = Builder()
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = builder
        return parser.parse() ? builder.root : nil
    }

    func first(_ name: String) -> XMLTree? {
        for child in children {
            if child.name == name { return child }
            if let found = child.first(name) { return found }
        }
        return nil
    }

    func all(_ name: String) -> [XMLTree] {
        children.flatMap { ($0.name == name ? [$0] : []) + $0.all(name) }
    }

    private final class Builder: NSObject, XMLParserDelegate {
        var root: XMLTree?
        var stack: [XMLTree] = []

        func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                    qualifiedName: String?, attributes: [String: String]) {
            let node = XMLTree(name: elementName, attributes: attributes)
            stack.last?.children.append(node)
            if root == nil { root = node }
            stack.append(node)
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            stack.last?.text += string
        }

        func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName: String?) {
            stack.removeLast()
        }
    }
}
