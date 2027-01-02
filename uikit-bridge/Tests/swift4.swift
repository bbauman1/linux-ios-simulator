import AVFoundation
import UIKit

// Names that only targets written in Swift 4 can use
final class Label: UILabel { override func forBaselineLayout() -> UIView { self } }
@main struct Main {
    static func main() {
        let fade = CATransition(); fade.type = kCATransitionFade; fade.timingFunction = CAMediaTimingFunction(name: kCAMediaTimingFunctionEaseIn)
        precondition(fade.type == .fade)
        let line = CAShapeLayer(); line.lineCap = kCALineCapRound; line.fillMode = kCAFillModeForwards
        precondition(line.lineCap == .round && line.fillMode == .forwards)
        precondition(AVAudioSession.Category.playback == AVAudioSessionCategoryPlayback)
        try? AVAudioSession.sharedInstance().setCategory(AVAudioSessionCategoryPlayback, with: .mixWithOthers); try? AVAudioSession.sharedInstance().setActive(true, with: .notifyOthersOnDeactivation)
        precondition(AVAudioSession.sharedInstance().categoryOptions == .mixWithOthers && UISegmentedControl().selectedSegmentIndex == UISegmentedControlNoSegment)
        let label = Label(frame: CGRect(x: 0, y: 0, width: 80, height: 20)); label.text = "a"
        precondition(label.forBaselineLayout() === label && !UIControl.Event.applicationReserved.isEmpty)
        print("swift4 ok")
    }
}
