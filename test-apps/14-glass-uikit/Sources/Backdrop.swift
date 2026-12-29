import UIKit

/// Colored stripes, 60 points tall, with a number on each: something for the glass to bend and blur.
final class StripesView: UIView {
    private static let colors: [UIColor] = [.systemRed, .systemYellow, .systemGreen, .systemBlue, .systemPurple, .white, .black]

    init(count: Int, width: CGFloat) {
        super.init(frame: CGRect(x: 0, y: 0, width: width, height: CGFloat(count) * 60))
        for index in 0..<count {
            let label = UILabel(frame: CGRect(x: 0, y: CGFloat(index) * 60, width: width, height: 60))
            label.backgroundColor = Self.colors[index % Self.colors.count]
            label.textColor = index % 7 == 5 ? .black : .white
            label.font = .systemFont(ofSize: 22, weight: .bold)
            label.text = "  Stripe \(index)"
            addSubview(label)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
}
