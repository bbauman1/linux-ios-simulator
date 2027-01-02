import AVFoundation
import MapKit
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
        let map = MKMapView(), shape = MKCircle(center: CLLocationCoordinate2D(latitude: 1, longitude: 2), radius: 9); map.add(shape); map.insert(MKCircle(mapRect: MKMapRectWorld), at: 0)
        precondition(map.overlays.count == 2 && map.overlays[1] === shape); map.remove(shape)
        precondition(map.overlays.count == 1 && MKLocalSearchRequest().region.span.latitudeDelta >= 0 && MKMetersBetweenMapPoints(MKMapPointMake(0, 0), MKMapPointMake(0, 0)) == 0)
        print("swift4 ok")
    }
}
