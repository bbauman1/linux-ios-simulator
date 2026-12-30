import Foundation

/// Draws an Icon Composer file (`AppIcon.icon`) as one flat picture. Xcode adds glass edges, blur and shadows, which this leaves out.
enum ComposedIcon {
    private static let side = 1024.0

    /// The icon in its light look as an SVG file, or nil when it can't be read.
    static func svg(_ folder: String) -> String? {
        guard let data = FileManager.default.contents(atPath: folder.appending(path: "icon.json")),
              let icon = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        var definitions = "", body = "", count = 0
        let background = colors(value("fill", icon))
        if background.count > 1 {
            definitions += "<linearGradient id=\"back\" x1=\"0\" y1=\"0\" x2=\"0\" y2=\"1\">"
            for (index, color) in background.enumerated() {
                definitions += "<stop offset=\"\(Double(index) / Double(background.count - 1))\" stop-color=\"\(color.css)\" stop-opacity=\"\(color.alpha)\"/>"
            }
            definitions += "</linearGradient>"
        }
        let first = background.first ?? Color(css: "white", alpha: 1)
        body += "<rect width=\"1024\" height=\"1024\" fill=\"\(background.count > 1 ? "url(#back)" : first.css)\"/>"
        // The first group and the first layer are on top.
        for group in (icon["groups"] as? [[String: Any]] ?? []).reversed() where value("hidden", group) as? Bool != true {
            body += "<g style=\"\(style(group))\" transform=\"\(transform(group))\">"
            for layer in (group["layers"] as? [[String: Any]] ?? []).reversed() where value("hidden", layer) as? Bool != true {
                guard let name = value("image-name", layer) as? String,
                      let picture = FileManager.default.contents(atPath: folder.appending(path: "Assets/" + name)),
                      let size = size(picture, isSVG: name.pathExtension.lowercased() == "svg") else { continue }
                var filter = ""
                if let color = colors(value("fill", layer)).first {
                    count += 1
                    definitions += "<filter id=\"fill\(count)\"><feFlood flood-color=\"\(color.css)\" flood-opacity=\"\(color.alpha)\"/><feComposite in2=\"SourceAlpha\" operator=\"in\"/></filter>"
                    filter = " filter=\"url(#fill\(count))\""
                }
                let type = name.pathExtension.lowercased() == "svg" ? "svg+xml" : name.pathExtension.lowercased() == "png" ? "png" : "jpeg"
                body += "<g style=\"\(style(layer))\" transform=\"\(transform(layer))\"><image\(filter) x=\"\((side - size.0) / 2)\" y=\"\((side - size.1) / 2)\""
                    + " width=\"\(size.0)\" height=\"\(size.1)\" xlink:href=\"data:image/\(type);base64,\(picture.base64EncodedString())\"/></g>"
            }
            body += "</g>"
        }
        return "<svg xmlns=\"http://www.w3.org/2000/svg\" xmlns:xlink=\"http://www.w3.org/1999/xlink\" width=\"1024\" height=\"1024\"><defs>\(definitions)</defs>\(body)</svg>"
    }

    /// A value, which can be given for all looks or for each of them.
    private static func value(_ key: String, _ item: [String: Any]) -> Any? {
        (item[key + "-specializations"] as? [[String: Any]])?.first { $0["appearance"] == nil && $0["idiom"] == nil }?["value"] ?? item[key]
    }

    private static func style(_ item: [String: Any]) -> String {
        let blend = value("blend-mode", item) as? String ?? "normal", opacity = (value("opacity", item) as? NSNumber)?.doubleValue ?? 1
        let known = ["multiply", "screen", "overlay", "darken", "lighten", "color-dodge", "color-burn", "soft-light", "hard-light", "difference", "exclusion"]
        return "opacity:\(opacity)" + (known.contains(blend) ? ";mix-blend-mode:\(blend)" : "")
    }

    private static func transform(_ item: [String: Any]) -> String {
        let position = value("position", item) as? [String: Any]
        let scale = (position?["scale"] as? NSNumber)?.doubleValue ?? 1
        let move = (position?["translation-in-points"] as? [NSNumber])?.map(\.doubleValue) ?? []
        let (x, y) = move.count == 2 ? (move[0], move[1]) : (0, 0)
        return "translate(\(side / 2 + x) \(side / 2 + y)) scale(\(scale)) translate(\(-side / 2) \(-side / 2))"
    }

    private struct Color { var css: String; var alpha: Double }

    private static func colors(_ fill: Any?) -> [Color] {
        if let name = fill as? String {
            return name == "system-light" ? [Color(css: "white", alpha: 1), Color(css: "#e6e6ea", alpha: 1)]
                : name == "system-dark" ? [Color(css: "#313131", alpha: 1), Color(css: "#141414", alpha: 1)] : []
        }
        guard let fill = fill as? [String: Any] else { return [] }
        if let list = fill["linear-gradient"] as? [String] { return list.compactMap(color) }
        if let text = fill["solid"] as? String { return [color(text)].compactMap { $0 } }
        if let text = fill["automatic-gradient"] as? String, let bottom = color(text), let top = color(text, lighter: 0.25) { return [top, bottom] }
        return []
    }

    /// `srgb:1.0,0.5,0.2,1.0`. Gray has two numbers.
    private static func color(_ text: String) -> Color? { color(text, lighter: 0) }
    private static func color(_ text: String, lighter: Double) -> Color? {
        var numbers = (text.split(separator: ":").last ?? "").split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
        if numbers.count == 2 { numbers = [numbers[0], numbers[0], numbers[0], numbers[1]] }
        guard numbers.count == 4 else { return nil }
        let parts = numbers[..<3].map { value in String(Int((min(max(value + (1 - value) * lighter, 0), 1) * 255).rounded())) }
        return Color(css: "rgb(\(parts.joined(separator: ",")))", alpha: numbers[3])
    }

    private static func size(_ data: Data, isSVG: Bool) -> (Double, Double)? {
        if isSVG {
            let text = String(decoding: data.prefix(4000), as: UTF8.self)
            guard let tag = text.firstMatch(of: #/<svg[^>]*>/#)?.output else { return nil }
            if let width = tag.firstMatch(of: #/\swidth="([\d.]+)(?:px)?"/#), let height = tag.firstMatch(of: #/\sheight="([\d.]+)(?:px)?"/#),
               let w = Double(width.1), let h = Double(height.1) { return (w, h) }
            let box = tag.firstMatch(of: #/viewBox="([^"]*)"/#)?.1.split(whereSeparator: { " ,".contains($0) }).compactMap { Double($0) } ?? []
            return box.count == 4 ? (box[2], box[3]) : nil
        }
        let bytes = [UInt8](data.prefix(24))
        guard bytes.count == 24, bytes[1...3].elementsEqual("PNG".utf8) else { return (side, side) }
        func number(_ at: Int) -> Double { Double(bytes[at..<(at + 4)].reduce(0) { $0 << 8 | Int($1) }) }
        return (number(16), number(20))
    }
}
