import Foundation
@_exported import UIKit

/// Text from web pages, which WebKit makes without holding up the app.
extension NSAttributedString {
  public typealias CompletionHandler = @MainActor (NSAttributedString?, [DocumentAttributeKey: Any]?, (any Error)?) -> Void
  @MainActor public class func fromHTML(_ string: String, options: [DocumentReadingOptionKey: Any] = [:]) async throws -> (NSAttributedString, [DocumentAttributeKey: Any]) {
    var options = options; options[.documentType] = DocumentType.html; options[.characterEncoding] = String.Encoding.utf8.rawValue
    return (try NSAttributedString(data: Data(string.utf8), options: options, documentAttributes: nil), [.documentType: DocumentType.html])
  }
  @MainActor public class func loadFromHTML(string: String, options: [DocumentReadingOptionKey: Any] = [:], completionHandler: @escaping CompletionHandler) {
    Task { @MainActor in
      do { let (text, attributes) = try await fromHTML(string, options: options); completionHandler(text, attributes, nil) } catch { completionHandler(nil, nil, error) }
    }
  }
}
