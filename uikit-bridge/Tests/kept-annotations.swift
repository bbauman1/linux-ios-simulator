import PDFKit
import UIKit

// A mark on a PDF page, kept in an archive and read back
@main struct Main {
    @MainActor static func main() throws {
        let mark = PDFAnnotation(bounds: CGRect(x: 10, y: 20, width: 30, height: 40), forType: .ink, withProperties: nil)
        mark.color = .red; mark.contents = "Look"
        let path = UIBezierPath(); path.move(to: .zero); path.addLine(to: CGPoint(x: 5, y: 6)); mark.add(path)
        let data = try NSKeyedArchiver.archivedData(withRootObject: mark, requiringSecureCoding: false)
        let back = try NSKeyedUnarchiver.unarchivedObject(ofClass: PDFAnnotation.self, from: data)!
        precondition(back.bounds == mark.bounds && back.type == "Ink" && back.contents == "Look" && back.paths?.count == 1)
        precondition(back.paths![0].bounds == CGRect(x: 0, y: 0, width: 5, height: 6))
        precondition(PDFAnnotation().bounds == .zero)
        precondition(__sinpi(1) == 0 && __sinpi(-0.5) == -1 && __cospi(0.5) == 0 && __cospi(3) == -1 && abs(__sinpi(1.0 / 6) - 0.5) < 1e-15)
        print("kept annotations: all passed")
    }
}
