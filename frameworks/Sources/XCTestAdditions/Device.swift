import Foundation
import CoreGraphics
import CoreLocation

public protocol XCUIScreenshotProviding { func screenshot() -> XCUIScreenshot }

open class XCUIScreenshot: NSObject, @unchecked Sendable {
  open private(set) var pngRepresentation: Data
  open var image: UIImage { UIImage(data: pngRepresentation, scale: scale) ?? UIImage() }
  private let scale: CGFloat
  init(_ png: Data, scale: CGFloat) { pngRepresentation = png; self.scale = scale; super.init() }

  static func take(_ part: CGRect?) -> XCUIScreenshot {
    var fields: [String: Any] = [:]
    if let part { fields["rect"] = [part.minX, part.minY, part.width, part.height].map { Double($0) } }
    do {
      guard let reply = try Driver.shared.ask("screenshot", fields) as? [String: Any], let text = reply["png"] as? String, let data = Data(base64Encoded: text) else { throw Driver.Refusal(description: "no picture came back") }
      return XCUIScreenshot(data, scale: CGFloat((reply["scale"] as? NSNumber)?.doubleValue ?? 1))
    } catch {
      XCUITestCase.fail("Failed to take a screenshot: \(error)", "<unknown>", 0)
      return XCUIScreenshot(Data(), scale: 1)
    }
  }
}
extension XCTAttachment {
  public convenience init(screenshot: XCUIScreenshot) { self.init(type: "public.png", name: nil) { screenshot.pngRepresentation } }
  public convenience init(screenshot: XCUIScreenshot, quality: ImageQuality) { if quality == .original { self.init(screenshot: screenshot) } else { self.init(image: screenshot.image, quality: quality) } }
}

open class XCUIScreen: NSObject, XCUIScreenshotProviding, @unchecked Sendable {
  public static let main = XCUIScreen()
  open class var screens: [XCUIScreen] { [main] }
  open func screenshot() -> XCUIScreenshot { .take(nil) }
}

open class XCUILocation: NSObject, @unchecked Sendable {
  public let location: CLLocation
  public init(location: CLLocation) { self.location = location; super.init() }
}
open class XCUISystem: NSObject, @unchecked Sendable {
  open func open(_ url: URL) { XCUIApplication().open(url) }
}

open class XCUISiriService: NSObject, @unchecked Sendable {
  open func activate(voiceRecognitionText: String) { Activities.log("The simulator has no Siri, so nothing happens") }
}

open class XCUIDevice: NSObject, @unchecked Sendable {
  public enum Button: Int, Sendable { case home = 1, action = 4 }  // a simulator has no volume buttons, as Apple's
  public enum Appearance: Int, Sendable { case unspecified, light, dark }
  public static let shared = XCUIDevice()
  public let system = XCUISystem()

  private func ask(_ what: String, _ name: String, _ fields: [String: Any]) {
    Activities.log(what)
    do { try Driver.shared.ask(name, fields) } catch { XCUITestCase.fail("Failed to \(what.prefix(1).lowercased() + what.dropFirst()): \(error)", "<unknown>", 0) }
    XCUIApplication().settle()
  }
  private var turned = UIDeviceOrientation.portrait
  open var orientation: UIDeviceOrientation {
    get { turned }
    set {
      turned = newValue
      // An app that does not turn stays as it is, which is no failure.
      Activities.log("Turn the device")
      _ = try? Driver.shared.ask("turn", ["landscape": newValue == .landscapeLeft || newValue == .landscapeRight])
      XCUIApplication().settle()
    }
  }
  private var look = Appearance.unspecified
  open var appearance: Appearance { get { look } set { look = newValue; ask("Change the appearance", "appearance", ["dark": newValue == .dark]) } }
  open var location: XCUILocation? {
    didSet { if let place = location?.location.coordinate { ask("Change the location", "location", ["latitude": place.latitude, "longitude": place.longitude]) } }
  }
  open func press(_ button: Button) { Activities.log("The simulator has no \(button) button yet, so nothing happens") }
  open func hasHardwareButton(_ button: Button) -> Bool { false }
  open var supportsPointerInteraction: Bool { false }
  open var supportsHandGestures: Bool { false }
  public let siriService = XCUISiriService()
}

open class XCTApplicationLaunchMetric: NSObject, XCTMetric {
  public override init() { super.init() }
  public init(waitUntilResponsive: Bool) { super.init() }
}
open class XCTHitchMetric: NSObject, XCTMetric { public init(application: XCUIApplication) { super.init() } }
open class XCTOSSignpostMetric: NSObject, XCTMetric {
  public init(subsystem: String, category: String, name: String) { super.init() }
  private convenience init(_ name: String) { self.init(subsystem: "", category: "", name: name) }
  open class var applicationLaunch: any XCTMetric { XCTOSSignpostMetric("launch") }
  open class var navigationTransitionMetric: any XCTMetric { XCTOSSignpostMetric("navigation") }
  open class var customNavigationTransitionMetric: any XCTMetric { XCTOSSignpostMetric("custom navigation") }
  open class var scrollDecelerationMetric: any XCTMetric { XCTOSSignpostMetric("deceleration") }
  open class var scrollDraggingMetric: any XCTMetric { XCTOSSignpostMetric("dragging") }
  open class var scrollingAndDecelerationMetric: any XCTMetric { XCTOSSignpostMetric("scrolling") }
}
