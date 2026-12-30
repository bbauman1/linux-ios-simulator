import Symbols
import UIKit

/// Twelve symbols in a grid. The button starts all of them, and the bar at the top turns black in the same moment,
/// so a clip shows when time zero was.
final class EffectsViewController: UIViewController {
    private let page: String
    private let bar = UIView(frame: CGRect(x: 16, y: 64, width: 361, height: 16))
    private var cells: [UIImageView] = []
    private var isOn = false

    init(page: String) {
        self.page = EffectNames.pages[page] == nil ? "once" : page
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        bar.backgroundColor = UIColor.gray.withAlphaComponent(0.2)
        view.addSubview(bar)
        for (index, name) in EffectNames.pages[page]!.enumerated() {
            let x = 16 + CGFloat(index % 3) * 124, y = 96 + CGFloat(index / 3) * 150
            let image = UIImageView(frame: CGRect(x: x, y: y, width: 113, height: 104))
            image.contentMode = .center
            image.tintColor = .label
            image.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 52)
            image.image = UIImage(systemName: symbol(index))
            let label = UILabel(frame: CGRect(x: x, y: y + 108, width: 113, height: 16))
            label.font = .systemFont(ofSize: 12)
            label.textAlignment = .center
            label.text = name
            view.addSubview(image)
            view.addSubview(label)
            cells.append(image)
        }
        hideAtFirst()
        let play = UIButton(type: .system, primaryAction: UIAction(title: "Play") { [weak self] _ in self?.play() })
        play.frame = CGRect(x: 16, y: 720, width: 110, height: 44)
        play.accessibilityIdentifier = "play"
        view.addSubview(play)
    }

    private func symbol(_ index: Int) -> String {
        let stack = "square.stack.3d.up.fill"
        switch page {
        case "loop": return index < 4 ? "wifi" : "square.fill"
        case "change": return [3: "play.fill", 4: "bell", 5: "person.badge.minus", 8: stack, 10: stack][index] ?? "square.fill"
        case "draw": return ["square", "wifi", "wifi", "wifi", "square", "square", "wifi", "wifi", "checkmark.circle", "arrow.right", "heart.fill", "wifi"][index]
        default: return index == 2 || index == 3 ? stack : "square.fill"
        }
    }

    /// Symbols that appear start out hidden.
    private func hideAtFirst() {
        if page == "change" { for index in 9...10 { cells[index].addSymbolEffect(.disappear, animated: false) } }
        if #available(iOS 26.0, *), page == "draw" {
            for index in [0, 1, 2, 3, 8, 9, 10] { cells[index].addSymbolEffect(.drawOff, animated: false) }
        }
    }

    private func play() {
        isOn.toggle()
        bar.backgroundColor = isOn ? .black : UIColor.gray.withAlphaComponent(0.2)
        switch page {
        case "loop": loop()
        case "change": change()
        case "draw": if #available(iOS 26.0, *) { draw() }
        default: once()
        }
    }

    private func once() {
        cells[0].addSymbolEffect(.bounce)
        cells[1].addSymbolEffect(.bounce.down)
        cells[2].addSymbolEffect(.bounce.byLayer)
        cells[3].addSymbolEffect(.bounce.wholeSymbol)
        cells[4].addSymbolEffect(.wiggle)
        cells[5].addSymbolEffect(.wiggle.left)
        cells[6].addSymbolEffect(.wiggle.clockwise)
        cells[7].addSymbolEffect(.wiggle.custom(angle: 30))
        cells[8].addSymbolEffect(.rotate, options: .nonRepeating)
        cells[9].addSymbolEffect(.rotate.counterClockwise, options: .nonRepeating)
        cells[10].addSymbolEffect(.breathe, options: .nonRepeating)
        cells[11].addSymbolEffect(.pulse, options: .nonRepeating)
    }

    private func loop() {
        guard isOn else { return cells.forEach { $0.removeAllSymbolEffects() } }
        cells[0].addSymbolEffect(.variableColor.iterative)
        cells[1].addSymbolEffect(.variableColor.cumulative)
        cells[2].addSymbolEffect(.variableColor.iterative.reversing)
        cells[3].addSymbolEffect(.variableColor.cumulative.hideInactiveLayers)
        cells[4].addSymbolEffect(.pulse)
        cells[5].addSymbolEffect(.breathe)
        cells[6].addSymbolEffect(.breathe.plain)
        cells[7].addSymbolEffect(.rotate)
        cells[8].addSymbolEffect(.scale.up)
        cells[9].addSymbolEffect(.scale.down)
        cells[10].addSymbolEffect(.bounce, options: .repeat(.periodic(2, delay: 0.5)))
        cells[11].addSymbolEffect(.wiggle, options: .repeat(2))
    }

    private func change() {
        let shape = UIImage(systemName: isOn ? "circle.fill" : "square.fill")!
        cells[0].setSymbolImage(shape, contentTransition: .replace.downUp)
        cells[1].setSymbolImage(shape, contentTransition: .replace.upUp)
        cells[2].setSymbolImage(shape, contentTransition: .replace.offUp)
        cells[3].setSymbolImage(UIImage(systemName: isOn ? "pause.fill" : "play.fill")!, contentTransition: .replace)
        cells[4].setSymbolImage(UIImage(systemName: isOn ? "bell.slash" : "bell")!, contentTransition: .replace)
        cells[5].setSymbolImage(UIImage(systemName: isOn ? "person.badge.plus" : "person.badge.minus")!, contentTransition: .replace)
        cells[11].setSymbolImage(shape, contentTransition: .replace.downUp, options: .speed(2))
        if isOn {
            cells[6].addSymbolEffect(.disappear)
            cells[7].addSymbolEffect(.disappear.up)
            cells[8].addSymbolEffect(.disappear.wholeSymbol)
            cells[9].addSymbolEffect(.appear)
            cells[10].addSymbolEffect(.appear.byLayer)
        } else {
            for index in 6...8 { cells[index].addSymbolEffect(.appear) }
            for index in 9...10 { cells[index].addSymbolEffect(.disappear) }
        }
    }

    @available(iOS 26.0, *)
    private func draw() {
        if isOn {
            for index in [0, 8, 9, 10] { cells[index].addSymbolEffect(.drawOn) }
            cells[1].addSymbolEffect(.drawOn.byLayer)
            cells[2].addSymbolEffect(.drawOn.individually)
            cells[3].addSymbolEffect(.drawOn.wholeSymbol)
            cells[4].addSymbolEffect(.drawOff)
            cells[5].addSymbolEffect(.drawOff.reversed)
            cells[6].addSymbolEffect(.drawOff.byLayer)
            cells[7].addSymbolEffect(.drawOff.wholeSymbol)
            cells[11].addSymbolEffect(.drawOff.individually)
        } else {
            for index in [0, 1, 2, 3, 8, 9, 10] { cells[index].addSymbolEffect(.drawOff) }
            for index in [4, 5, 6, 7, 11] { cells[index].addSymbolEffect(.drawOn) }
        }
    }
}
