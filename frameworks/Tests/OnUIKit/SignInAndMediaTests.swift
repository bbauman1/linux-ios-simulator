import AuthenticationServices
import FoundationAdditions
import LinkPresentation
import MediaPlayer
import UIKit

final class Waiter: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding, ASWebAuthenticationPresentationContextProviding {
  var got: ASAuthorization?, error: (any Error)?, calls = 0
  func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor { UIWindow() }
  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { UIWindow() }
  func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) { got = authorization; calls += 1 }
  func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) { self.error = error; calls += 1 }
}
@MainActor func turn() { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }

@main struct SignInAndMediaTests {
  @MainActor static func main() {
    // Sign in with Apple: closed by default, and signed in with SIM_APPLE_ID
    let signsIn = ProcessInfo.processInfo.environment["SIM_APPLE_ID"] != nil
    let waiter = Waiter(), request = ASAuthorizationAppleIDProvider().createRequest()
    request.requestedScopes = [.fullName, .email]; request.nonce = "abc"; request.state = "s"
    let controller = ASAuthorizationController(authorizationRequests: [request]); controller.delegate = waiter; controller.presentationContextProvider = waiter
    controller.performRequests(); controller.performRequests(); check(waiter.calls == 0, "answers later"); turn()
    same(waiter.calls, 1, "one answer")
    if signsIn {
      let who = waiter.got?.credential as? ASAuthorizationAppleIDCredential
      check(who?.user == "001.test" && who?.email != nil && who?.fullName?.givenName != nil && who?.state == "s", "credential")
      let parts = String(decoding: who?.identityToken ?? Data(), as: UTF8.self).split(separator: ".", omittingEmptySubsequences: false)
      var body = parts.count == 3 ? String(parts[1]).replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/") : ""; while body.count % 4 != 0 { body += "=" }
      let claims = Data(base64Encoded: body).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
      check(claims?["sub"] as? String == "001.test" && claims?["nonce"] as? String == "abc", "token \(claims ?? [:])")
    } else {
      switch waiter.error { case let e as ASAuthorizationError where e.code == .canceled: break; default: check(false, "cancelled, got \(String(describing: waiter.error))") }
      same((waiter.error as NSError?)?.code, 1001, "code"); same((waiter.error as NSError?)?.domain, ASAuthorizationErrorDomain, "domain")
    }
    let passkey = ASAuthorizationController(authorizationRequests: [ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: "example.com").createCredentialAssertionRequest(challenge: Data())])
    let other = Waiter(); passkey.delegate = other; passkey.performAutoFillAssistedRequests(); turn(); same(other.calls, 0, "suggestions wait"); passkey.cancel(); same(other.calls, 1, "until cancelled")

    // A web page
    var ends: [ASWebAuthenticationSessionError.Code] = []
    func session() -> ASWebAuthenticationSession { ASWebAuthenticationSession(url: URL(string: "https://example.com")!, callbackURLScheme: "app") { url, error in if url == nil, let e = error as? ASWebAuthenticationSessionError { ends.append(e.code) } } }
    let web = session(); web.presentationContextProvider = waiter; check(web.start() && !web.start(), "starts once"); turn(); same(ends, [.presentationContextInvalid], "a window without a page"); check(!web.canStart, "done")
    check(session().start(), "without a window"); turn(); same(ends.last, .presentationContextNotProvided, "says so")
    check(ASWebAuthenticationSession.Callback.https(host: "a.com", path: "/x").matchesURL(URL(string: "https://a.com/x?code=1")!), "callback")

    // The button
    let button = ASAuthorizationAppleIDButton(type: .continue, style: .white); same(button.accessibilityLabel, "Continue with Apple", "label"); check(button is UIControl, "control")

    // Music
    let allowed = ProcessInfo.processInfo.environment["SIM_MUSIC"] == "authorized", player = MPMusicPlayerController.applicationMusicPlayer
    same(MPMediaLibrary.authorizationStatus(), allowed ? .authorized : .notDetermined, "access")
    check(allowed ? MPMediaQuery.songs().items?.isEmpty == true : MPMediaQuery.songs().items == nil, "library")
    var changes = 0; let token = NotificationCenter.default.addObserver(forName: .MPMusicPlayerControllerPlaybackStateDidChange, object: player, queue: .main) { _ in changes += 1 }; defer { NotificationCenter.default.removeObserver(token) }
    player.beginGeneratingPlaybackNotifications()
    let queue = MPMusicPlayerStoreQueueDescriptor(storeIDs: ["1", "2", "3"]); queue.startItemID = "2"; queue.setStartTime(30, forItemWithStoreID: "2"); player.setQueue(with: queue)
    same(player.nowPlayingItem?.playbackStoreID, "2", "starts in the middle"); player.play(); turn()
    same(player.playbackState, allowed ? .playing : .stopped, "plays with access"); same(changes, allowed ? 1 : 0, "tells")
    if allowed {
      check(player.currentPlaybackTime > 30 && player.currentPlaybackTime < 31, "time \(player.currentPlaybackTime)"); player.pause(); let at = player.currentPlaybackTime; turn(); same(player.currentPlaybackTime, at, "paused")
      player.skipToNextItem(); same(player.indexOfNowPlayingItem, 2, "next"); player.skipToNextItem(); same(player.playbackState, .stopped, "the end")
    }
    let command = MPRemoteCommandCenter.shared().playCommand; let target = command.addTarget { _ in .success }; command.removeTarget(target)
    MPNowPlayingInfoCenter.default().nowPlayingInfo = [MPMediaItemPropertyTitle: "Song", MPMediaItemPropertyArtwork: MPMediaItemArtwork(boundsSize: CGSize(width: 1, height: 1)) { _ in UIImage() }]
    same(MPNowPlayingInfoCenter.default().nowPlayingInfo?.count, 2, "now playing")
    // A link's view, whose picture arrives later
    let metadata = LPLinkMetadata(); metadata.url = URL(string: "https://www.example.com/a"); metadata.title = "A page"
    let link = LPLinkView(metadata: metadata), small = link.sizeThatFits(CGSize(width: 200, height: 0))
    check(small.width == 200 && small.height > 30 && small.height < 100, "link without a picture: \(small)")
    let drawn = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 20)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 40, height: 20)) }
    metadata.imageProvider = NSItemProvider(); metadata.imageProvider?.registerDataRepresentation(forTypeIdentifier: "public.png", visibility: .all) { $0(drawn.pngData(), nil); return nil }
    link.metadata = metadata; turn(); turn()
    check(abs(link.sizeThatFits(CGSize(width: 200, height: 0)).height - small.height - 100) < 1, "link with a picture")
    finish("Sign in, media and links")
  }
}
