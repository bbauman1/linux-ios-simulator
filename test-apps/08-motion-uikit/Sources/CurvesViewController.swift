import UIKit

/// Six dots cross the same 280 points in one second, each with its own timing.
/// `-progress 0.5` stops the animations at that many seconds. `-trace YES` writes every frame's positions to Documents.
final class CurvesViewController: UIViewController {
    private struct Lane {
        let name: String
        let animate: (@escaping () -> Void) -> Void
        let dot = UIView(frame: CGRect(x: 16, y: 0, width: 24, height: 24))
    }

    private static let travel: CGFloat = 280

    private let lanes: [Lane] = [
        Lane(name: "linear") { UIView.animate(withDuration: 1, delay: 0, options: .curveLinear, animations: $0) },
        Lane(name: "easeIn") { UIView.animate(withDuration: 1, delay: 0, options: .curveEaseIn, animations: $0) },
        Lane(name: "easeOut") { UIView.animate(withDuration: 1, delay: 0, options: .curveEaseOut, animations: $0) },
        Lane(name: "easeInOut") { UIView.animate(withDuration: 1, delay: 0, options: .curveEaseInOut, animations: $0) },
        Lane(name: "smooth") { UIView.animate(springDuration: 1, bounce: 0, animations: $0) },
        Lane(name: "bouncy") { UIView.animate(springDuration: 1, bounce: 0.3, animations: $0) },
    ]
    private let lanesView = UIView()
    private let state = UILabel()
    private var isAtEnd = false
    private var link: CADisplayLink?
    private var traceStart: CFTimeInterval = 0
    private var samples: [String: [[Double]]] = [:]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        lanesView.frame = CGRect(x: 0, y: 80, width: 336, height: 480)
        view.addSubview(lanesView)

        for (index, lane) in lanes.enumerated() {
            let y = CGFloat(index) * 72
            let label = UILabel(frame: CGRect(x: 16, y: y, width: 200, height: 20))
            label.text = lane.name
            label.font = .systemFont(ofSize: 15)
            label.accessibilityIdentifier = "lane-\(lane.name)"
            let track = UIView(frame: CGRect(x: 16, y: y + 26, width: Self.travel + 24, height: 24))
            track.backgroundColor = .secondarySystemFill
            track.layer.cornerRadius = 12
            lane.dot.frame.origin.y = y + 26
            lane.dot.backgroundColor = .systemBlue
            lane.dot.layer.cornerRadius = 12
            [label, track, lane.dot].forEach(lanesView.addSubview)
        }

        let play = UIButton(configuration: .filled(), primaryAction: UIAction(title: "Play") { [weak self] _ in self?.play() })
        play.frame = CGRect(x: 16, y: 540, width: 100, height: 44)
        play.accessibilityIdentifier = "play"
        state.frame = CGRect(x: 132, y: 540, width: 200, height: 44)
        state.text = "At start"
        state.accessibilityIdentifier = "state"
        [play, state].forEach(view.addSubview)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard UserDefaults.standard.object(forKey: "progress") != nil else { return }
        // A layer with speed 0 stands still at its timeOffset. The animations must begin at 0 before the offset moves.
        lanesView.layer.speed = 0
        lanesView.layer.timeOffset = 0
        play()
        CATransaction.flush()
        lanesView.layer.timeOffset = UserDefaults.standard.double(forKey: "progress")
    }

    private func play() {
        isAtEnd.toggle()
        state.text = isAtEnd ? "At end" : "At start"
        if UserDefaults.standard.bool(forKey: "trace") { startTrace() }
        for lane in lanes {
            lane.animate { lane.dot.frame.origin.x = 16 + (self.isAtEnd ? Self.travel : 0) }
        }
    }

    private func startTrace() {
        samples = [:]
        traceStart = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(sample))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func sample() {
        let time = CACurrentMediaTime() - traceStart
        for lane in lanes {
            guard let x = lane.dot.layer.presentation()?.frame.minX else { continue }
            samples[lane.name, default: []].append([time, Double((x - 16) / Self.travel)])
        }
        if time > 2.5 {
            link?.invalidate()
            link = nil
            writeTrace(samples)
        }
    }
}

func writeTrace(_ samples: [String: [[Double]]]) {
    let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    do {
        try encoder.encode(samples).write(to: folder.appendingPathComponent("curves.trace.json"))
    } catch {
        assertionFailure("Could not write the trace: \(error)")
    }
}
