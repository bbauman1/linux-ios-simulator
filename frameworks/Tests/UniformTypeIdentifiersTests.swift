import Foundation
import UniformTypeIdentifiers

@main struct Main {
    static func main() throws {
        same(UTType(filenameExtension: "png"), .png, "png"); same(UTType(filenameExtension: "JPG"), .jpeg, "JPG")
        same(UTType(mimeType: "application/json"), .json, "MIME type")
        same(UTType.jpeg.preferredFilenameExtension, "jpeg", "extension"); same(UTType.png.preferredMIMEType, "image/png", "MIME type")
        check(UTType.png.conforms(to: .image) && UTType.png.conforms(to: .data) && UTType.png.conforms(to: .item), "png conforms")
        check(!UTType.image.conforms(to: .png) && UTType.swiftSource.conforms(to: .text) && !UTType.url.conforms(to: .text), "conformance")
        check(UTType.png.conforms(to: .png) && !UTType.png.isSubtype(of: .png), "itself")
        same(UTType("public.png"), .png, "identifier"); same(UTType("com.example.nothing"), nil, "unknown identifier")
        let odd = UTType(filenameExtension: "zzz9")!
        check(odd.isDynamic && odd.conforms(to: .data) && odd.preferredFilenameExtension == "zzz9", "dynamic type")
        same(UTType(odd.identifier), odd, "dynamic type from its identifier")
        let mine = UTType(exportedAs: "com.example.note", conformingTo: .json)
        check(mine.conforms(to: .text) && UTType("com.example.note") == mine, "exported type")
        same("a".appendingPathExtension(for: .png), "a.png", "string"); same("a.jpg".appendingPathExtension(for: .jpeg), "a.jpg", "string with extension")
        same(URL(fileURLWithPath: "/a").appendingPathComponent("b", conformingTo: .pdf).path, "/a/b.pdf", "URL")
        same(try JSONDecoder().decode([UTType].self, from: JSONEncoder().encode([UTType.gif])), [.gif], "Codable")
        let note = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("note.txt"); try Data("a".utf8).write(to: note)
        same(try note.resourceValues(forKeys: [.contentTypeKey]).contentType, .plainText, "a file's type"); same(try note.deletingLastPathComponent().resourceValues(forKeys: [.contentTypeKey, .fileSizeKey]).contentType, .folder, "a folder's type")
        same(try note.resourceValues(forKeys: [.fileSizeKey]).contentType, nil, "only if asked for")
        finish("UniformTypeIdentifiers")
    }
}
