import CoreGraphics
import CoreHaptics
import CoreText
import Foundation
import FoundationAdditions
import simd
import SwiftData

@Model final class Fruit { var name: String; init(_ name: String) { self.name = name } }

@main struct Main {
    static func main() throws {
        let rect = CGRectMake(1, 2, 30, 40)
        same(CGRectGetMaxX(rect), 31, "CGRectGetMaxX"); same(CGRectGetMinY(rect), 2, "CGRectGetMinY"); same(CGRectGetMidY(rect), 22, "CGRectGetMidY")
        same(CGRectUnion(rect, CGRectMake(-1, 0, 1, 1)), CGRect(x: -1, y: 0, width: 32, height: 42), "CGRectUnion"); check(CGRectContainsPoint(rect, CGPointMake(5, 5)) && !CGRectContainsPoint(rect, CGPointZero), "CGRectContainsPoint")
        let move = CGAffineTransformScale(CGAffineTransformMakeTranslation(10, 20), 2, 4)
        same(CGPointApplyAffineTransform(CGPointMake(1, 1), move), CGPoint(x: 12, y: 24), "transforms"); check(CGAffineTransformIsIdentity(CGAffineTransformConcat(move, CGAffineTransformInvert(move))), "inverse")
        let path = CGMutablePath(); path.move(to: .zero); path.addLine(to: CGPoint(x: 3, y: 4))
        var count = 0
        let add: CGPathApplierFunction = { info, element in info!.assumingMemoryBound(to: Int.self).pointee += element.pointee.type == .addLineToPoint ? 10 : 1 }
        withUnsafeMutablePointer(to: &count) { path.apply(info: $0, function: add) }
        same(count, 11, "apply(info:function:)")

        // A font with names of its own and one from the standard list
        let url = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")
        if let data = try? Data(contentsOf: url), let provider = CGDataProvider(data: data as NSData), let font = CGFont(provider) {
            let a = font.getGlyphWithGlyphName(name: "A" as NSString)
            var letter: UniChar = 65, glyph: CGGlyph = 0
            _ = CTFontGetGlyphsForCharacters(CTFontCreateWithGraphicsFont(font, 12, nil, nil), &letter, &glyph, 1)
            check(a != 0 && a == glyph, "a glyph by name"); same(font.name(for: a) as String?, "A", "a glyph's name"); same(font.getGlyphWithGlyphName(name: "nobody" as NSString), 0, "no such name")
            same(font.name(for: font.getGlyphWithGlyphName(name: "germandbls" as NSString)) as String?, "germandbls", "a longer name")
        } else { print("  no font to try the names of glyphs with") }

        let wave = sin(SIMD16<Float>(repeating: .pi / 2)); check(wave.min() > 0.999, "sin of 16 numbers"); same(pow(SIMD2<Double>(2, 3), SIMD2(3, 2)), SIMD2(8, 9), "pow"); same(Foundation.sin(0.0), 0, "one number")
        var turn = simd_quatd(ix: 1, iy: 2, iz: 3, r: 4); turn *= 2; same(turn.vector, SIMD4(2, 4, 6, 8), "quaternion times a number")
        same(Measurement(value: 45.678, unit: UnitAngle.degrees).formatted(.measurement(width: .narrow, numberFormatStyle: .number.precision(.fractionLength(1)).locale(Locale(identifier: "en_US")))), "45.7°", "an angle")

        let sort = SortDescriptor(\Fruit.name, comparator: .localizedStandard)
        let context = ModelContext(try ModelContainer(for: Fruit.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        for name in ["item 10", "item 9", "item 1"] { context.insert(Fruit(name)) }
        same(try context.fetch(FetchDescriptor<Fruit>(sortBy: [sort])).map(\.name), ["item 1", "item 9", "item 10"], "a query sorted as people do")

        let event = CHHapticEvent(audioResourceID: 1, parameters: [], relativeTime: 0, duration: 1); same(event.type, .audioCustom, "a sound in a pattern")
        let ahap = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).ahap"); defer { try? FileManager.default.removeItem(at: ahap) }
        try Data(#"{"Version": 1, "Pattern": [{"Event": {"Time": 0, "EventType": "HapticTransient"}}, {"Event": {"Time": 0.5, "EventType": "HapticContinuous", "EventDuration": 0.25}}]}"#.utf8).write(to: ahap)
        same(try CHHapticPattern(contentsOf: ahap).duration, 0.75, "a haptic pattern from a file")
        same(NSSwapHostIntToLittle(5), 5, "byte order"); same(NSSwapHostIntToBig(1), 0x01000000, "byte order")
        let problem = NSException(name: .init("Trouble"), reason: "none", userInfo: ["a": 1]); same(problem.reason, "none", "an exception"); same(problem.name.rawValue, "Trouble", "its name")
        let round = CGPath(ellipseIn: CGRect(x: 0, y: 0, width: 100, height: 100), transform: nil), flat = round.flattened(threshold: 0.5)
        var lines = 0, curves = 0; flat.applyWithBlock { if $0.pointee.type == .addLineToPoint { lines += 1 } else if [.addCurveToPoint, .addQuadCurveToPoint].contains($0.pointee.type) { curves += 1 } }
        check(curves == 0 && (12...60).contains(lines) && abs(flat.boundingBoxOfPath.width - 100) < 0.5, "a circle of lines"); check(flat.contains(CGPoint(x: 15.5, y: 15.5)) && !flat.contains(CGPoint(x: 13, y: 13)), "a circle's edge")
        check(round.normalized().contains(CGPoint(x: 50, y: 50)), "a normalized path")
        finish("Older names")
    }
}
