import Compression
import PassKit
import UIKit

@MainActor func run(_ seconds: Double = 0.05) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
@MainActor func every(_ view: UIView) -> [UIView] { [view] + view.subviews.flatMap(every) }
@MainActor func words(_ view: UIView) -> [String] { every(view).compactMap { ($0 as? UILabel)?.text }.filter { !$0.isEmpty } }
@MainActor func save(_ view: UIView, _ name: String) {
  guard let folder = ProcessInfo.processInfo.environment["PICTURES"] else { return }
  try? UIGraphicsImageRenderer(bounds: view.bounds).image { view.layer.render(in: $0.cgContext) }.pngData()?.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
}

/// A zip archive whose files are packed if that is asked for
func zip(_ files: [(String, Data)], packed: Bool = true) -> Data {
  var all = Data(), list = Data()
  func two(_ n: Int, _ d: inout Data) { d.append(UInt8(n & 255)); d.append(UInt8(n >> 8 & 255)) }
  func four(_ n: Int, _ d: inout Data) { two(n & 0xFFFF, &d); two(n >> 16, &d) }
  for (name, data) in files {
    var out = [UInt8](repeating: 0, count: data.count + 100), body = data
    if packed { let size = data.withUnsafeBytes { compression_encode_buffer(&out, out.count, $0.bindMemory(to: UInt8.self).baseAddress!, data.count, nil, COMPRESSION_ZLIB) }; body = Data(out[..<size]) }
    let start = all.count
    func common(_ d: inout Data) { two(20, &d); two(0, &d); two(packed ? 8 : 0, &d); four(0, &d); four(0, &d); four(body.count, &d); four(data.count, &d); two(name.utf8.count, &d); two(0, &d) }
    four(0x0403_4B50, &all); common(&all); all.append(Data(name.utf8)); all.append(body)
    four(0x0201_4B50, &list); two(20, &list); common(&list); two(0, &list); two(0, &list); two(0, &list); four(0, &list); four(start, &list); list.append(Data(name.utf8))
  }
  let at = all.count; all.append(list); four(0x0605_4B50, &all); four(0, &all); two(files.count, &all); two(files.count, &all); four(list.count, &all); four(at, &all); two(0, &all); return all
}
func ticket(_ serial: String, seat: String = "12A", version: Int = 1) -> Data {
  Data("""
  {"formatVersion": \(version), "passTypeIdentifier": "pass.com.example.flight", "serialNumber": "\(serial)", "teamIdentifier": "TEAM", "organizationName": "Example Air", "description": "Flight to Oslo",
   "logoText": "Example Air", "foregroundColor": "rgb(255, 255, 255)", "labelColor": "rgb(200,220,255)", "backgroundColor": "rgb(20, 60, 120)", "relevantDate": "2027-03-04T09:30-08:00",
   "webServiceURL": "https://example.com/passes", "authenticationToken": "abc", "userInfo": {"trip": 7},
   "barcodes": [{"message": "M1TEST/PERSON", "format": "PKBarcodeFormatQR", "messageEncoding": "iso-8859-1", "altText": "M1TEST"}],
   "boardingPass": {"transitType": "PKTransitTypeAir", "headerFields": [{"key": "gate", "label": "GATE_LABEL", "value": 23}],
    "primaryFields": [{"key": "from", "label": "San Francisco", "value": "SFO"}, {"key": "to", "label": "Oslo", "value": "OSL"}],
    "auxiliaryFields": [{"key": "seat", "label": "Seat", "value": "\(seat)"}, {"key": "price", "label": "Price", "value": 129.5, "currencyCode": "USD"}],
    "secondaryFields": [{"key": "name", "label": "Passenger", "value": "Test Person"}]}}
  """.utf8)
}
func pass(_ serial: String = "1", seat: String = "12A", packed: Bool = true) -> Data { zip([("pass.json", ticket(serial, seat: seat)), ("en.lproj/pass.strings", Data("\"GATE_LABEL\" = \"Gate\";".utf8))], packed: packed) }

final class Shop: NSObject, PKPaymentAuthorizationViewControllerDelegate {
  var log: [String] = [], answer = PKPaymentAuthorizationResult(status: .success, errors: nil), payment: PKPayment?
  func paymentAuthorizationViewControllerDidFinish(_ controller: PKPaymentAuthorizationViewController) { log.append("finished") }
  func paymentAuthorizationViewControllerWillAuthorizePayment(_ controller: PKPaymentAuthorizationViewController) { log.append("will") }
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didAuthorizePayment payment: PKPayment, handler: @escaping (PKPaymentAuthorizationResult) -> Void) { log.append("paid"); self.payment = payment; handler(answer) }
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelectShippingContact contact: PKContact, handler: @escaping (PKPaymentRequestShippingContactUpdate) -> Void) {
    log.append("ship to \(contact.postalAddress?.city ?? "") \(contact.postalAddress?.street ?? "")\(contact.name == nil ? "" : "name")"); handler(.init(errors: nil, paymentSummaryItems: items(5), shippingMethods: ways))
  }
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelect way: PKShippingMethod, handler: @escaping (PKPaymentRequestShippingMethodUpdate) -> Void) { log.append("by \(way.identifier ?? "")"); handler(.init(paymentSummaryItems: items(way.amount.intValue))) }
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didChangeCouponCode code: String, handler: @escaping (PKPaymentRequestCouponCodeUpdate) -> Void) {
    log.append("coupon \(code)"); handler(.init(errors: [PKPaymentRequest.paymentCouponCodeInvalidError(localizedDescription: "No such coupon")], paymentSummaryItems: items(5), shippingMethods: ways))
  }
  func items(_ ship: Int) -> [PKPaymentSummaryItem] { [.init(label: "Mug", amount: 12), .init(label: "Shipping", amount: NSDecimalNumber(value: ship)), .init(label: "Example Shop", amount: NSDecimalNumber(value: 12 + ship))] }
  let ways: [PKShippingMethod] = [("slow", 5), ("fast", 9)].map { let way = PKShippingMethod(label: $0.0.capitalized, amount: NSDecimalNumber(value: $0.1)); way.identifier = $0.0; way.detail = "Comes \($0.0)"; return way }
}

@main struct PassKitTests {
  @MainActor static func main() throws {
    // Passes
    for packed in [true, false] {
      let one = try PKPass(data: pass(packed: packed))
      same(one.serialNumber, "1", "serial number"); same(one.organizationName, "Example Air", "organization"); same(one.localizedDescription, "Flight to Oslo", "description"); same(one.localizedName, "Boarding Pass", "kind")
      same(one.localizedValue(forFieldKey: "seat") as? String, "12A", "field"); same(one.localizedValue(forFieldKey: "gate") as? Int, 23, "number"); check(one.localizedValue(forFieldKey: "none") == nil, "no field")
      same(one.relevantDate, Date(timeIntervalSince1970: 1_804_181_400), "date"); same(one.webServiceURL?.host, "example.com", "address"); same(one.userInfo?["trip"] as? Int, 7, "user info"); same(one.passType, .barcode, "type")
    }
    func code(_ data: Data) -> PKPassKitError.Code? { do { _ = try PKPass(data: data); return nil } catch { return (error as? PKPassKitError)?.code } }
    same(code(Data("no".utf8)), .invalidDataError, "not a pass"); same(code(pass().dropLast(40)), .invalidDataError, "half a pass"); same(code(zip([("pass.json", ticket("1", version: 2))])), .unsupportedVersionError, "newer version")
    let library = PKPassLibrary(), first = try PKPass(data: pass()), newer = try PKPass(data: pass(seat: "1F")), second = try PKPass(data: pass("2"))
    var heard: [String] = []
    let watch = NotificationCenter.default.addObserver(forName: Notification.Name(PKPassLibraryNotificationName.PKPassLibraryDidChange.rawValue), object: nil, queue: nil) { heard.append(($0.userInfo?.keys.first as? String ?? "").replacingOccurrences(of: "PKPassLibrary", with: "")) }
    check(!library.containsPass(first) && !library.replacePass(with: first), "empty library")

    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852)); window.makeKeyAndVisible()
    let screen = try unwrap(PKAddPassesViewController(passes: [first, second])); window.rootViewController = screen; window.layoutIfNeeded(); run()
    let shown = words(screen.view); for word in ["GATE", "23", "SFO", "OSL", "SEAT", "12A", "$129.50", "Example Air", "M1TEST"] { check(shown.contains(word), "\(word) in \(shown)") }
    save(window, "pass"); screen.perform(NSSelectorFromString("add")); run()
    same(library.passes().map(\.serialNumber).sorted(), ["1", "2"], "added"); check(library.containsPass(first), "contains")
    check(library.replacePass(with: newer), "replaces"); same(library.pass(withPassTypeIdentifier: "pass.com.example.flight", serialNumber: "1")?.localizedValue(forFieldKey: "seat") as? String, "1F", "newer")
    library.removePass(second); run(); same(library.passes().count, 1, "removed"); same(heard, ["AddedPassesUserInfo", "ReplacementPassesUserInfo", "RemovedPassInfosUserInfo"], "notifications"); library.removePass(first); NotificationCenter.default.removeObserver(watch)
    check(PKAddPassesViewController(pass: PKPass()) == nil && PKAddPassesViewController(passes: []) == nil, "nothing to add")
    check(PKAddPassesViewController(passesArchiveData: zip([("a.pkpass", pass()), ("b.pkpass", pass("2"))])) != nil, "archive of passes")

    // Paying
    let request = PKPaymentRequest(), shop = Shop()
    check(PKPaymentAuthorizationViewController(paymentRequest: request) == nil, "an empty request")
    request.merchantIdentifier = "merchant.com.example"; request.countryCode = "US"; request.currencyCode = "USD"; request.supportedNetworks = [.visa, .amex]; request.merchantCapabilities = .threeDSecure
    request.paymentSummaryItems = shop.items(0); request.requiredShippingContactFields = [.postalAddress, .emailAddress]; request.requiredBillingContactFields = [.postalAddress]; request.supportsCouponCode = true
    check(PKPaymentAuthorizationController.canMakePayments() && PKPaymentAuthorizationViewController.canMakePayments(usingNetworks: [.visa]) && !PKPaymentAuthorizationController.canMakePayments(usingNetworks: []), "can pay")
    let sheet = try unwrap(PKPaymentAuthorizationViewController(paymentRequest: request)); sheet.delegate = shop; window.rootViewController = sheet; window.layoutIfNeeded(); run(0.3)
    if shop.log.isEmpty { sheet.viewDidAppear(false); run(0.3) }
    same(shop.log, ["ship to Cupertino "], "address without a name or street"); window.layoutIfNeeded()
    var seen = words(sheet.view); for word in ["Mug", "$12.00", "Pay Example Shop", "$17.00", "test@example.com", "Visa"] { check(seen.contains(word), "\(word) in \(seen)") }
    save(window, "pay")
    let coupon = try unwrap(every(sheet.view).compactMap { $0 as? UITextField }.first); coupon.text = "FREE"; sheet.perform(NSSelectorFromString("couponDone")); run(); check(words(sheet.view).contains("No such coupon") && shop.log.last == "coupon FREE", "coupon"); coupon.text = ""
    let fast = try unwrap(every(sheet.view).first { $0.accessibilityLabel == "Fast" }), tap = try unwrap(fast.gestureRecognizers?.first as? UITapGestureRecognizer)
    sheet.perform(NSSelectorFromString("choose:"), with: tap); run(); seen = words(sheet.view); same(shop.log.last, "by fast", "shipping"); check(seen.contains("$21.00"), "new total in \(seen)")
    shop.answer = .init(status: .failure, errors: [PKPaymentRequest.paymentContactInvalidError(withContactField: .emailAddress, localizedDescription: "Another address, please")])
    sheet.perform(NSSelectorFromString("payNow")); run(); check(words(sheet.view).contains("Another address, please") && !shop.log.contains("finished"), "failure keeps the sheet")
    shop.answer = .init(status: .success, errors: nil); sheet.perform(NSSelectorFromString("payNow")); run(1.2)
    same(shop.log.suffix(5), ["will", "paid", "will", "paid", "finished"], "order of calls")
    same(shop.payment?.token.transactionIdentifier, "Simulated Identifier", "token"); same(shop.payment?.token.paymentData.count, 0, "no data"); same(shop.payment?.token.paymentMethod.network, .visa, "network")
    same(shop.payment?.shippingMethod?.identifier, "fast", "method"); same(shop.payment?.shippingContact?.postalAddress?.street, "1 Test Street", "whole address"); check(shop.payment?.billingContact != nil, "billing")
    let error = PKPaymentRequest.paymentShippingAddressInvalidError(withKey: "city", localizedDescription: "x") as NSError; same(error.domain, "PKPaymentErrorDomain", "domain"); same(error.code, 1, "code"); same(error.userInfo["PKPaymentErrorPostalAddress"] as? String, "city", "key")
    same(PKPaymentSummaryItem(label: "A", amount: 1), PKPaymentSummaryItem(label: "A", amount: 1), "summary items"); check(PKAutomaticReloadPaymentSummaryItem(label: "A", amount: 1) as PKPaymentSummaryItem != PKPaymentSummaryItem(label: "A", amount: 1), "another kind")
    let button = PKPaymentButton(paymentButtonType: .buy, paymentButtonStyle: .black); same(button.accessibilityLabel, "Buy with Apple Pay", "button"); same(button.intrinsicContentSize.height, 30, "height")
    finish("PassKit")
  }
}
func unwrap<T>(_ value: T?, line: Int = #line) throws -> T { guard let value else { check(false, "nil in line \(line)"); throw CocoaError(.coderInvalidValue) }; return value }
