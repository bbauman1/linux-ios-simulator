import UIKit

/// Colored stripes, 60 points tall, with a number on each: something for the glass to bend and blur.
final class StripesView: UIView {
    private static let colors: [UIColor] = [.systemRed, .systemYellow, .systemGreen, .systemBlue, .systemPurple, .white, .black]

    /// With `containing`, only the stripes whose number contains it.
    init(count: Int, width: CGFloat, containing: String = "") {
        let shown = (0..<count).filter { containing.isEmpty || "\($0)".contains(containing) }
        super.init(frame: CGRect(x: 0, y: 0, width: width, height: CGFloat(shown.count) * 60))
        for (row, index) in shown.enumerated() {
            let label = UILabel(frame: CGRect(x: 0, y: CGFloat(row) * 60, width: width, height: 60))
            label.backgroundColor = Self.colors[index % Self.colors.count]
            label.textColor = index % 7 == 5 ? .black : .white
            label.font = .systemFont(ofSize: 22, weight: .bold)
            label.text = "  Stripe \(index)"
            addSubview(label)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
}
