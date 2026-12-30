// Swift makes a web view of a class that Objective-C derived from WKWebView, with the initializer that WebKit has in Swift.
import UIKit
import WebKit
MainActor.assumeIsolated {
  let settings = WKWebViewConfiguration(); settings.allowsInlineMediaPlayback = true
  let frame = CGRect(x: 1, y: 2, width: 30, height: 40), reader = Reader(frame: frame, configuration: settings), plain = WKWebView(frame: frame, configuration: settings)
  precondition(type(of: reader) == Reader.self && reader.frame == frame && reader.canGoBack && reader.configuration.allowsInlineMediaPlayback)
  precondition(type(of: plain) == WKWebView.self && !plain.canGoBack)
  print("ok Swift makes web views of an Objective-C class")
}
