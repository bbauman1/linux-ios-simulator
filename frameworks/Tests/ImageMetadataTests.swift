import CoreGraphics
import Foundation
import ImageIO

@main struct ImageMetadataTests {
    static func picture(_ width: Int = 8, _ height: Int = 6) -> CGImage {
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        context.setFillColor(red: 1, green: 0.5, blue: 0, alpha: 1); context.fill(CGRect(x: 0, y: 0, width: width, height: height)); return context.makeImage()!
    }
    static func written(_ type: String, _ fill: (CGImageDestination) -> Void) -> Data {
        let data = NSMutableData(), to = CGImageDestinationCreateWithData(data, type as NSString, 1, nil)!
        fill(to); check(CGImageDestinationFinalize(to), "\(type) is written"); return data as Data
    }
    static func properties(_ data: Data) -> [String: Any] { CGImageSourceCopyPropertiesAtIndex(CGImageSourceCreateWithData(data as NSData, nil)!, 0, nil) as! [String: Any] }
    static func metadata(_ data: Data) -> CGImageMetadata? { CGImageSourceCopyMetadataAtIndex(CGImageSourceCreateWithData(data as NSData, nil)!, 0, nil) }
    static func words(_ all: CGImageMetadata?, _ path: String) -> String? { all.flatMap { CGImageMetadataCopyStringValueWithPath($0, nil, path as NSString) } as String? }

    static func main() throws {
        // Paths
        let made = CGImageMetadataCreateMutable()
        check(CGImageMetadataSetValueWithPath(made, nil, "dc:creator[0]", "Ann" as NSString), "a list is made on the way"); check(CGImageMetadataSetValueWithPath(made, nil, "dc:creator[1]", "Ben" as NSString), "and grows")
        check(!CGImageMetadataSetValueWithPath(made, nil, "dc:creator[5]", "Eve" as NSString), "but has no holes")
        check(CGImageMetadataSetValueWithPath(made, nil, "dc:title", "Sun & <Moon>" as NSString), "a title"); check(CGImageMetadataSetValueWithPath(made, nil, "dc:title[de]", "Sonne" as NSString), "in German")
        check(CGImageMetadataSetValueWithPath(made, nil, "dc:subject", ["sky", "night"] as NSArray), "keywords"); check(CGImageMetadataSetValueWithPath(made, nil, "exif:Flash.exif:Fired", "True" as NSString), "a structure")
        check(CGImageMetadataSetValueWithPath(made, nil, "xmp:Rating", NSNumber(value: 4)), "a number")
        check(!CGImageMetadataSetValueWithPath(made, nil, "mine:Word", "x" as NSString), "an unknown prefix"); check(!CGImageMetadataSetValueWithPath(made, nil, "Word", "x" as NSString), "no prefix")
        check(CGImageMetadataRegisterNamespaceForPrefix(made, "http://example.com/mine/", "mine", nil), "registered"); check(CGImageMetadataRegisterNamespaceForPrefix(made, "http://example.com/mine/", "mine", nil), "twice is fine")
        check(!CGImageMetadataRegisterNamespaceForPrefix(made, "http://example.com/other/", "mine", nil), "a prefix stands for one namespace"); check(CGImageMetadataSetValueWithPath(made, nil, "mine:Word", "x" as NSString), "now it is known")
        same(words(made, "dc:creator[1]"), "Ben", "by number"); same(words(made, "dc:title"), "Sun & <Moon>", "the default language"); same(words(made, "dc:title[de]"), "Sonne", "one language"); same(words(made, "dc:title[x-default]?xml:lang"), "x-default", "a qualifier")
        same(words(made, "exif:Flash.Fired"), "True", "the prefix is inherited"); same(words(made, "xmp:Rating"), "4", "numbers are words"); check(CGImageMetadataCopyTagWithPath(made, nil, "dc:creator[7]") == nil, "nothing there")
        let creator = CGImageMetadataCopyTagWithPath(made, nil, "dc:creator")!; same(CGImageMetadataTagGetType(creator), .arrayOrdered, "its type"); same(CGImageMetadataTagCopyPrefix(creator) as String?, "dc", "prefix"); same(CGImageMetadataTagCopyNamespace(creator) as String?, kCGImageMetadataNamespaceDublinCore as String, "namespace")
        same((CGImageMetadataTagCopyValue(creator) as? [CGImageMetadataTag])?.count, 2, "tags inside"); same(CGImageMetadataCopyStringValueWithPath(made, creator, "[0]") as String?, "Ann", "a path from a parent")
        var paths: [String] = []; CGImageMetadataEnumerateTagsUsingBlock(made, nil, nil) { path, _ in paths.append(path as String); return true }
        same(paths, ["dc:creator", "dc:title", "dc:subject", "exif:Flash", "xmp:Rating", "mine:Word"], "tags at the top"); paths = []
        CGImageMetadataEnumerateTagsUsingBlock(made, nil, [kCGImageMetadataEnumerateRecursively: true] as NSDictionary) { path, _ in paths.append(path as String); return paths.count < 6 }
        same(paths, ["dc:creator", "dc:creator[0]", "dc:creator[1]", "dc:title", "dc:title[x-default]", "dc:title[de]"], "all tags, until told to stop")
        // XMP, there and back
        let packet = CGImageMetadataCreateXMPData(made, nil)! as Data, back = CGImageMetadataCreateFromXMPData(packet as NSData)!
        same(back.description, made.description, "the same after writing and reading"); same(words(back, "dc:title[de]"), "Sonne", "languages survive"); same(CGImageMetadataTagGetType(CGImageMetadataCopyTagWithPath(back, nil, "dc:subject")!), .arrayUnordered, "kinds of lists too")
        check(CGImageMetadataCreateFromXMPData(Data("<a/>".utf8) as NSData) == nil, "not XMP")
        let short = "<x:xmpmeta xmlns:x='adobe:ns:meta/'><rdf:RDF xmlns:rdf='http://www.w3.org/1999/02/22-rdf-syntax-ns#'><rdf:Description rdf:about='' xmlns:G='http://ns.example.com/g/' G:Version='3' xmlns:xmp='http://ns.adobe.com/xap/1.0/' xmp:CreatorTool='Tool'><G:Box><rdf:Description G:W='4' G:H='5'/></G:Box></rdf:Description></rdf:RDF></x:xmpmeta>"
        let brief = CGImageMetadataCreateFromXMPData(Data(short.utf8) as NSData)!; same(words(brief, "G:Version"), "3", "tags as attributes"); same(words(brief, "G:Box.G:H"), "5", "and in structures"); same(words(brief, "xmp:CreatorTool"), "Tool", "of several namespaces")
        // Copies are apart
        let copy = CGImageMetadataCreateMutableCopy(made)!; check(CGImageMetadataRemoveTagWithPath(copy, nil, "dc:creator[0]"), "removed"); same(words(copy, "dc:creator[0]"), "Ben", "the rest moves up"); same(words(made, "dc:creator[0]"), "Ann", "the first is as it was"); check(!CGImageMetadataRemoveTagWithPath(copy, nil, "dc:nothing"), "nothing to remove")
        let tag = CGImageMetadataTagCreate("http://example.com/new/", "new", "Thing", .string, "hello" as NSString)!; check(CGImageMetadataSetTagWithPath(copy, nil, "new:Thing", tag), "a tag of its own"); same(words(copy, "new:Thing"), "hello", "brings its namespace")

        // Properties, there and back
        let facts: [String: Any] = ["Orientation": 6, "DPIWidth": 300, "DPIHeight": 300, "{TIFF}": ["Make": "Maker", "Model": "Camera Ä", "DateTime": "2026:12:30 10:00:00"],
            "{Exif}": ["ExposureTime": 0.008, "FNumber": 1.8, "ISOSpeedRatings": [64], "ExposureBiasValue": -0.5, "DateTimeOriginal": "2026:12:30 09:59:59", "LensModel": "Lens 6mm", "ExifVersion": [2, 3, 2], "UserComment": "Grüße", "PixelXDimension": 99, "PixelYDimension": 99, "LensSpecification": [1.5, 6, 1.8, 2.4]],
            "{GPS}": ["Latitude": 40.74844, "LatitudeRef": "N", "Longitude": 73.98566, "LongitudeRef": "W", "Altitude": 12.5, "AltitudeRef": 0, "TimeStamp": "14:59:59", "DateStamp": "2026:12:30"],
            "{IPTC}": ["Keywords": ["tower", "city"], "Caption/Abstract": "A tower", "City": "New York", "StarRating": 5]]
        for type in ["public.jpeg", "public.png"] {
            let data = written(type) { CGImageDestinationAddImage($0, picture(), facts as NSDictionary) }, all = properties(data)
            let tiff = all["{TIFF}"] as? [String: Any] ?? [:], exif = all["{Exif}"] as? [String: Any] ?? [:], gps = all["{GPS}"] as? [String: Any] ?? [:], press = all["{IPTC}"] as? [String: Any] ?? [:]
            func number(_ value: Any?) -> Double { (value as? NSNumber)?.doubleValue ?? value as? Double ?? (value as? Int).map(Double.init) ?? (value as? UInt32).map(Double.init) ?? -99 }
            same(number(all["Orientation"]), 6, "\(type): orientation"); same(number(tiff["Orientation"]), 6, "again under TIFF"); same(number(all["DPIWidth"]).rounded(), 300, "dots per inch"); same(tiff["Make"] as? String, "Maker", "make"); same(tiff["Model"] as? String, "Camera Ä", "model")
            check(abs(number(exif["ExposureTime"]) - 0.008) < 1e-9, "exposure"); check(abs(number(exif["FNumber"]) - 1.8) < 1e-9, "aperture"); same(exif["ISOSpeedRatings"] as? [Int], [64], "ISO is a list"); same(number(exif["ExposureBiasValue"]), -0.5, "below zero")
            same(exif["ExifVersion"] as? [Int], [2, 3, 2], "version"); same(exif["UserComment"] as? String, "Grüße", "a comment outside ASCII"); same(number(exif["PixelXDimension"]), 8, "the real size"); same((exif["LensSpecification"] as? [Double])?.count, 4, "four numbers"); same(exif["LensModel"] as? String, "Lens 6mm", "lens")
            check(abs(number(gps["Latitude"]) - 40.74844) < 2e-6, "latitude \(number(gps["Latitude"]))"); same(gps["LongitudeRef"] as? String, "W", "west"); same(number(gps["Altitude"]), 12.5, "altitude"); same(gps["TimeStamp"] as? String, "14:59:59", "time")
            same(press["Keywords"] as? [String], ["tower", "city"], "keywords"); same(press["Caption/Abstract"] as? String, "A tower", "caption"); same(press["City"] as? String, "New York", "city"); same(number(press["StarRating"]), 5, "stars")
            // The same as tags
            let tags = metadata(data); same(words(tags, "tiff:Orientation"), "6", "orientation tag"); same(words(tags, "exif:FNumber"), "9/5", "fractions"); same(words(tags, "exif:GPSLongitude")?.hasSuffix("W"), true, "side of the world"); same(words(tags, "dc:subject[1]"), "city", "keyword tag")
            same(CGImageMetadataCopyTagMatchingImageProperty(tags!, kCGImagePropertyTIFFDictionary, kCGImagePropertyTIFFMake).map { CGImageMetadataTagCopyValue($0) as? String }, "Maker", "by the name of a property")
            // Adding from the source keeps them, and NSNull takes away
            let source = CGImageSourceCreateWithData(data as NSData, nil)!
            let kept = properties(written(type) { CGImageDestinationAddImageFromSource($0, source, 0, nil) }); same((kept["{GPS}"] as? [String: Any])?["LatitudeRef"] as? String, "N", "kept"); same((kept["{IPTC}"] as? [String: Any])?["City"] as? String, "New York", "also what is only XMP")
            let private_ = written(type) { CGImageDestinationAddImageFromSource($0, source, 0, ["{GPS}": NSNull(), "{TIFF}": ["Make": NSNull(), "Model": "New"] as NSDictionary] as NSDictionary) }, less = properties(private_)
            check(less["{GPS}"] == nil, "no location"); same((less["{TIFF}"] as? [String: Any])?["Model"] as? String, "New", "changed"); check((less["{TIFF}"] as? [String: Any])?["Make"] == nil, "one taken away"); same(number(less["Orientation"]), 6, "the rest stays")
            check(words(metadata(private_), "exif:GPSLatitude") == nil, "no location among the tags either")
            // Copying without drawing again
            func copied(_ options: [CFString: Any]) -> Data { let out = NSMutableData(), to = CGImageDestinationCreateWithData(out, type as NSString, 1, nil)!; check(CGImageDestinationCopyImageSource(to, source, options as NSDictionary, nil), "copied"); return out as Data }
            let clear = CGImageMetadataCreateMutable(); CGImageMetadataEnumerateTagsUsingBlock(tags!, nil, nil) { path, _ in path as String == "tiff:Orientation" || CGImageMetadataSetValueWithPath(clear, nil, path, NSNull()) }
            let bare = properties(copied([kCGImageDestinationMergeMetadata: true, kCGImageDestinationMetadata: clear])); same(number(bare["Orientation"]), 6, "what was not cleared"); same((bare["{TIFF}"] as? [String: Any])?.count, 1, "all else is gone"); check(bare["{Exif}"] == nil && bare["{GPS}"] == nil && bare["{IPTC}"] == nil, "everywhere: \(bare)")
            let title = CGImageMetadataCreateMutable(); CGImageMetadataSetValueWithPath(title, nil, "dc:title", "Only this" as NSString); CGImageMetadataSetValueWithPath(title, nil, "exif:GPSLatitude", "51,30.0N" as NSString)
            let only = copied([kCGImageDestinationMetadata: title]), one = properties(only); same(words(metadata(only), "dc:title"), "Only this", "replaced"); check(one["{Exif}"] == nil, "without merging, the old ones go"); same(number((one["{GPS}"] as? [String: Any])?["Latitude"]), 51.5, "a tag becomes a property")
            let turned = copied([kCGImageDestinationOrientation: 3, kCGImageMetadataShouldExcludeGPS: true]); same(number(properties(turned)["Orientation"]), 3, "turned"); check(properties(turned)["{GPS}"] == nil, "GPS left out"); same((properties(turned)["{TIFF}"] as? [String: Any])?["Make"] as? String, "Maker", "others kept")
            let pixels = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithData(turned as NSData, nil)!, 0, nil); same(pixels?.width, 8, "still a picture")
            if let folder = ProcessInfo.processInfo.environment["OUT"] { try data.write(to: URL(fileURLWithPath: folder + "/ours." + (type == "public.png" ? "png" : "jpg"))) }
        }
        let png = properties(written("public.png") { CGImageDestinationAddImage($0, picture(), ["{PNG}": ["Title": "A title", "Description": "Schön", "Software": "This"]] as NSDictionary) }); same((png["{PNG}"] as? [String: Any])?["Title"] as? String, "A title", "PNG words"); same((png["{PNG}"] as? [String: Any])?["Description"] as? String, "Schön", "outside ASCII")
        check(properties(written("public.png") { CGImageDestinationAddImage($0, picture(), nil) })["Orientation"] == nil, "nothing is made up")
        // A picture that another program wrote
        if let path = ProcessInfo.processInfo.environment["THEIRS"] {
            for name in ["theirs.jpg", "theirs.png", "theirs.webp"] {
                let all = properties(try Data(contentsOf: URL(fileURLWithPath: path + "/" + name))); print(name, all.filter { $0.key.hasPrefix("{") }.sorted { $0.key < $1.key })
            }
        }
        finish("Image metadata")
    }
}
