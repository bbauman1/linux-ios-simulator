import UIKit

/// The page comes from the launch argument `-page <name>`, so every page is one launch away.
func makeCanvasPage() -> UIViewController {
    switch UserDefaults.standard.string(forKey: "page") ?? "shapes" {
    case "paths": return PathsPage()
    case "gradients": return GradientsPage()
    case "transforms": return TransformsPage()
    case "images": return ImagesPage()
    case "text": return TextPage()
    default: return ShapesPage()
    }
}

enum Palette {
    static let blue = UIColor(red: 0.24, green: 0.39, blue: 0.87, alpha: 1)
    static let red = UIColor(red: 0.90, green: 0.28, blue: 0.30, alpha: 1)
    static let green = UIColor(red: 0.19, green: 0.64, blue: 0.42, alpha: 1)
    static let yellow = UIColor(red: 1.00, green: 0.70, blue: 0.14, alpha: 1)
}

/// Places 100 x 100 cells on a fixed three-column grid.
class GridPage: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        for (index, cell) in makeCells().enumerated() {
            cell.bounds = CGRect(x: 0, y: 0, width: 100, height: 100)
            cell.center = CGPoint(x: 70 + (index % 3) * 120, y: 140 + (index / 3) * 120)
            cell.isAccessibilityElement = true
            cell.accessibilityIdentifier = "cell\(index)"
            cell.accessibilityLabel = "Cell \(index)"
            view.addSubview(cell)
        }
    }

    func makeCells() -> [UIView] { [] }

    func box(_ color: UIColor?, _ configure: (UIView) -> Void = { _ in }) -> UIView {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        view.backgroundColor = color
        configure(view)
        return view
    }
}

final class ShapesPage: GridPage {
    override func makeCells() -> [UIView] {
        [
            box(Palette.blue),
            box(Palette.blue) { $0.layer.cornerRadius = 20 },
            box(Palette.blue) { $0.layer.cornerRadius = 30; $0.layer.cornerCurve = .continuous },
            box(Palette.blue) { $0.layer.cornerRadius = 50 },
            box(.white) { $0.layer.borderWidth = 4; $0.layer.borderColor = Palette.red.cgColor },
            box(Palette.yellow) {
                $0.layer.cornerRadius = 20
                $0.layer.borderWidth = 1
                $0.layer.borderColor = UIColor.black.cgColor
            },
            box(.white) {
                $0.layer.shadowColor = UIColor.black.cgColor
                $0.layer.shadowOpacity = 0.3
                $0.layer.shadowRadius = 8
                $0.layer.shadowOffset = CGSize(width: 0, height: 4)
            },
            box(Palette.green) { $0.alpha = 0.5 },
            box(Palette.green.withAlphaComponent(0.5)),
            box(Palette.red) {
                $0.layer.cornerRadius = 30
                $0.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMaxYCorner]
            },
            // The child is larger than its parent and is clipped to the rounded corners.
            box(Palette.yellow) {
                $0.layer.cornerRadius = 30
                $0.clipsToBounds = true
                let child = UIView(frame: CGRect(x: 50, y: 50, width: 100, height: 100))
                child.backgroundColor = Palette.blue
                $0.addSubview(child)
            },
            box(Palette.yellow) {
                let child = UIView(frame: CGRect(x: 60, y: 60, width: 50, height: 50))
                child.backgroundColor = Palette.blue
                $0.addSubview(child)
            },
        ]
    }
}

final class DrawView: UIView {
    private let drawing: (CGContext) -> Void

    init(_ drawing: @escaping (CGContext) -> Void) {
        self.drawing = drawing
        super.init(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        backgroundColor = UIColor(white: 0.95, alpha: 1)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        drawing(context)
    }
}

final class PathsPage: GridPage {
    private func star() -> CGPath {
        let path = CGMutablePath()
        for i in 0..<5 {
            let angle = CGFloat(i) * 4 * .pi / 5 - .pi / 2
            let point = CGPoint(x: 50 + 42 * cos(angle), y: 52 + 42 * sin(angle))
            i == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        path.closeSubpath()
        return path
    }

    private func zigzag(_ join: CGLineJoin, _ cap: CGLineCap) -> UIView {
        DrawView { context in
            context.setStrokeColor(Palette.blue.cgColor)
            context.setLineWidth(12)
            context.setLineJoin(join)
            context.setLineCap(cap)
            context.addLines(between: [CGPoint(x: 18, y: 75), CGPoint(x: 40, y: 28), CGPoint(x: 60, y: 72), CGPoint(x: 82, y: 25)])
            context.strokePath()
        }
    }

    override func makeCells() -> [UIView] {
        [
            DrawView { context in
                context.setFillColor(Palette.red.cgColor)
                context.addPath(self.star())
                context.fillPath(using: .winding)
            },
            DrawView { context in
                context.setFillColor(Palette.red.cgColor)
                context.addPath(self.star())
                context.fillPath(using: .evenOdd)
            },
            DrawView { context in
                context.setStrokeColor(Palette.red.cgColor)
                context.setLineWidth(2)
                context.addPath(self.star())
                context.strokePath()
            },
            zigzag(.miter, .butt),
            zigzag(.round, .round),
            zigzag(.bevel, .square),
            DrawView { context in
                context.setStrokeColor(Palette.green.cgColor)
                context.setLineWidth(4)
                context.setLineDash(phase: 0, lengths: [12, 6])
                context.stroke(CGRect(x: 15, y: 15, width: 70, height: 70))
            },
            DrawView { context in
                context.setStrokeColor(Palette.green.cgColor)
                context.setLineWidth(5)
                context.move(to: CGPoint(x: 10, y: 80))
                context.addCurve(to: CGPoint(x: 90, y: 20), control1: CGPoint(x: 40, y: -20), control2: CGPoint(x: 60, y: 120))
                context.strokePath()
            },
            DrawView { context in
                context.setFillColor(Palette.yellow.cgColor)
                context.move(to: CGPoint(x: 50, y: 50))
                context.addArc(center: CGPoint(x: 50, y: 50), radius: 40, startAngle: 0, endAngle: 1.5 * .pi, clockwise: false)
                context.closePath()
                context.fillPath()
            },
            // One-pixel lines at 3x, on and off the pixel grid.
            DrawView { context in
                context.setFillColor(UIColor.black.cgColor)
                for i in 0..<10 {
                    context.fill(CGRect(x: 10, y: 8 + CGFloat(i) * (9 + 1.0 / 12), width: 80, height: 1.0 / 3))
                }
            },
            DrawView { context in
                context.addEllipse(in: CGRect(x: 15, y: 15, width: 70, height: 70))
                context.clip()
                context.setFillColor(Palette.blue.cgColor)
                context.fill(CGRect(x: 0, y: 0, width: 50, height: 100))
                context.setFillColor(Palette.yellow.cgColor)
                context.fill(CGRect(x: 50, y: 0, width: 50, height: 100))
            },
            DrawView { context in
                context.addPath(UIBezierPath(roundedRect: CGRect(x: 10, y: 25, width: 80, height: 50), cornerRadius: 16).cgPath)
                context.setFillColor(Palette.blue.cgColor)
                context.setStrokeColor(UIColor.black.cgColor)
                context.setLineWidth(3)
                context.drawPath(using: .fillStroke)
            },
        ]
    }
}

final class GradientsPage: GridPage {
    private func gradient(_ type: CAGradientLayerType, _ colors: [UIColor], _ start: CGPoint, _ end: CGPoint, _ locations: [NSNumber]? = nil) -> UIView {
        box(nil) {
            let layer = CAGradientLayer()
            layer.type = type
            layer.colors = colors.map(\.cgColor)
            layer.startPoint = start
            layer.endPoint = end
            layer.locations = locations
            layer.frame = $0.bounds
            $0.layer.addSublayer(layer)
        }
    }

    override func makeCells() -> [UIView] {
        let top = CGPoint(x: 0.5, y: 0), bottom = CGPoint(x: 0.5, y: 1), center = CGPoint(x: 0.5, y: 0.5)
        return [
            gradient(.axial, [Palette.blue, Palette.red], top, bottom),
            gradient(.axial, [Palette.blue, Palette.red], CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 1)),
            gradient(.axial, [Palette.blue, Palette.yellow, Palette.red], top, bottom, [0, 0.2, 1]),
            gradient(.radial, [Palette.yellow, Palette.red], center, CGPoint(x: 1, y: 1)),
            gradient(.conic, [Palette.blue, Palette.red, Palette.blue], center, CGPoint(x: 1, y: 0.5)),
            gradient(.axial, [Palette.blue, Palette.blue.withAlphaComponent(0)], top, bottom),
        ]
    }
}

final class TransformsPage: GridPage {
    override func makeCells() -> [UIView] {
        [
            box(Palette.blue) { $0.transform = CGAffineTransform(rotationAngle: .pi / 12) },
            box(Palette.blue) { $0.transform = CGAffineTransform(scaleX: 0.5, y: 0.8) },
            box(Palette.blue) { $0.transform = CGAffineTransform(translationX: 10, y: -10).rotated(by: .pi / 4).scaledBy(x: 0.6, y: 0.6) },
            // Rotates around the top left corner of the cell.
            box(Palette.green) {
                let child = UIView()
                child.layer.anchorPoint = .zero
                child.frame = CGRect(x: 20, y: 10, width: 70, height: 40)
                child.backgroundColor = Palette.yellow
                child.transform = CGAffineTransform(rotationAngle: .pi / 9)
                $0.addSubview(child)
            },
            // Nested rotation, and opacity applied to a group rather than to each child.
            box(nil) {
                $0.alpha = 0.5
                for (i, color) in [Palette.red, Palette.blue].enumerated() {
                    let child = UIView(frame: CGRect(x: 10 + i * 30, y: 10 + i * 30, width: 50, height: 50))
                    child.backgroundColor = color
                    $0.addSubview(child)
                }
            },
            box(Palette.red) {
                var transform = CATransform3DIdentity
                transform.m34 = -1 / 300
                $0.layer.transform = CATransform3DRotate(transform, .pi / 4, 0, 1, 0)
            },
        ]
    }
}

final class ImagesPage: GridPage {
    private func image(_ mode: UIView.ContentMode, _ configure: (UIImageView) -> Void = { _ in }) -> UIView {
        let view = UIImageView(image: UIImage(named: "Pattern"))
        view.contentMode = mode
        view.backgroundColor = UIColor(white: 0.9, alpha: 1)
        view.clipsToBounds = true
        configure(view)
        return view
    }

    override func makeCells() -> [UIView] {
        [
            image(.scaleToFill), image(.scaleAspectFit), image(.scaleAspectFill),
            image(.center), image(.topLeft), image(.bottomRight),
            image(.scaleAspectFill) { $0.layer.cornerRadius = 50 },
            image(.center) {
                $0.image = UIImage(named: "Pattern")?.withRenderingMode(.alwaysTemplate)
                $0.tintColor = Palette.green
            },
            image(.scaleToFill) { $0.image = UIImage(named: "Pattern")?.resizableImage(withCapInsets: UIEdgeInsets(top: 8, left: 20, bottom: 8, right: 8)) },
        ]
    }
}

final class TextPage: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        let long = "The quick brown fox jumps over the lazy dog, then turns around and does it all over again."
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 8

        add("weights", y: 80, height: 24, attributed: ["Thin ", "Regular ", "Medium ", "Bold ", "Black"].enumerated().reduce(into: NSMutableAttributedString()) {
            let weights: [UIFont.Weight] = [.thin, .regular, .medium, .bold, .black]
            $0.append(NSAttributedString(string: $1.element, attributes: [.font: UIFont.systemFont(ofSize: 17, weight: weights[$1.offset])]))
        })
        add("designs", y: 114, height: 24, attributed: [("Default ", UIFontDescriptor.SystemDesign.default), ("Serif ", .serif), ("Rounded ", .rounded), ("Mono", .monospaced)].reduce(into: NSMutableAttributedString()) {
            let descriptor = UIFont.systemFont(ofSize: 17).fontDescriptor.withDesign($1.1)!
            $0.append(NSAttributedString(string: $1.0, attributes: [.font: UIFont(descriptor: descriptor, size: 17)]))
        })
        add("left", y: 150, height: 24, text: "Left aligned", alignment: .left)
        add("center", y: 180, height: 24, text: "Centered", alignment: .center)
        add("right", y: 210, height: 24, text: "Right aligned", alignment: .right)
        add("wrapped", y: 245, height: 66, text: long, lines: 0)
        add("truncated", y: 320, height: 24, text: long)
        add("twoLines", y: 350, height: 44, text: long, lines: 2)
        add("spacing", y: 405, height: 90, attributed: NSAttributedString(string: long, attributes: [.font: UIFont.systemFont(ofSize: 17), .paragraphStyle: paragraph]), lines: 0)
        add("decorated", y: 505, height: 24, attributed: {
            let text = NSMutableAttributedString(string: "Underline Strike Kern Color", attributes: [.font: UIFont.systemFont(ofSize: 17)])
            text.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: NSRange(location: 0, length: 9))
            text.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: NSRange(location: 10, length: 6))
            text.addAttribute(.kern, value: 4, range: NSRange(location: 17, length: 4))
            text.addAttribute(.foregroundColor, value: Palette.red, range: NSRange(location: 22, length: 5))
            return text
        }())
        add("scripts", y: 540, height: 24, text: "Ünïcödé  日本語  العربية  हिन्दी")
        add("emoji", y: 570, height: 28, text: "Emoji 👋🏽 👩‍👩‍👧 🇯🇵")
        let sizes: [CGFloat] = [11, 13, 15, 20, 28]
        for (i, size) in sizes.enumerated() {
            add("size\(Int(size))", y: 610 + CGFloat(i) * 32, height: 36, attributed: NSAttributedString(string: "\(Int(size)) point text", attributes: [.font: UIFont.systemFont(ofSize: size)]))
        }
    }

    private func add(_ id: String, y: CGFloat, height: CGFloat, text: String? = nil, attributed: NSAttributedString? = nil, alignment: NSTextAlignment = .natural, lines: Int = 1) {
        let label = UILabel(frame: CGRect(x: 20, y: y, width: 350, height: height))
        label.font = .systemFont(ofSize: 17)
        label.textColor = .black
        if let attributed { label.attributedText = attributed } else { label.text = text; label.textAlignment = alignment }
        label.numberOfLines = lines
        label.accessibilityIdentifier = id
        view.addSubview(label)
    }
}
