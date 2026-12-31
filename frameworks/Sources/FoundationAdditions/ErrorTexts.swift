import Foundation

/// The key of a sentence that says what failed, which goes before the reason. Linux Foundation doesn't have it.
public let NSLocalizedFailureErrorKey = "NSLocalizedFailure"

// What errors say, in Apple's words. Apps show these texts to people, and Linux Foundation has its own: "Failed to connect to localhost
// port 1 after 0 ms: Couldn't connect to server". Compare with test-apps/scripts/error-texts.swift. MethodFixes.swift puts these methods in place.
extension NSError {
  @_silgen_name("$s10Foundation7NSErrorC8userInfoSDySSypGvg") private func foundationsInfo() -> [String: Any]

  /// Errors of a request have the text of curl.
  @_silgen_name("tapsim_error_info") public func _info() -> [String: Any] {
    var info = foundationsInfo()
    guard domain == NSURLErrorDomain, info["NSErrorFailingURLStringKey"] != nil, info[NSLocalizedDescriptionKey] is String, let text = Self.requestTexts[code] else { return info }
    info[NSLocalizedDescriptionKey] = text
    return info
  }

  @_silgen_name("tapsim_error_text") public func _text() -> String {
    let info = userInfo
    if let text = info[NSLocalizedDescriptionKey] as? String { return text }
    let reason = localizedFailureReason
    if let failure = info[NSLocalizedFailureErrorKey] as? String { return reason.map { failure + " " + $0 } ?? failure }
    return fileText(info) ?? "The operation couldn’t be completed. " + (reason ?? "(\(domain == NSCocoaErrorDomain ? "Cocoa" : domain) error \(code).)")
  }

  @_silgen_name("tapsim_error_description") public func _summary() -> String {
    let info = userInfo, text = info[NSLocalizedDescriptionKey] as? String ?? fileText(info) ?? localizedFailureReason ?? "(null)"
    return "Error Domain=\(domain) Code=\(code) \"\(text)\"" + (info.isEmpty ? "" : " UserInfo={\(info.map { "\($0)=\($1 is any Error ? "{\($1)}" : "\($1)")" }.joined(separator: ", "))}")
  }

  /// Errors about files name the file, if they know it.
  private func fileText(_ info: [String: Any]) -> String? {
    guard domain == NSCocoaErrorDomain else { return nil }
    let path = info[NSFilePathErrorKey] as? String ?? (info[NSURLErrorKey] as? URL)?.path
    let file = path.map { "The file “\(($0 as NSString).lastPathComponent)”" }, any = file ?? "The file"
    switch code {
    case 4: return any + " doesn’t exist."
    case 255: return any + " couldn’t be locked."
    case 256: return any + " couldn’t be opened."
    case 257: return any + " couldn’t be opened because you don’t have permission to view it."
    case 258: return any + " couldn’t be opened because the file name is invalid."
    case 259, 264: return any + " couldn’t be opened because it isn’t in the correct format."
    case 260: return file.map { $0 + " couldn’t be opened because there is no such file." } ?? "The file couldn’t be opened because it doesn’t exist."
    case 261: return any + " couldn’t be opened because the text encoding of its contents can’t be determined."
    case 263: return any + " couldn’t be opened because it is too large."
    case 512: return any + " couldn’t be saved."
    case 513: return file == nil ? "You don’t have permission to save the file." : "You don’t have permission to save \(any.prefix(1).lowercased() + any.dropFirst())."
    case 516: return any + " couldn’t be saved because a file with the same name already exists."
    case 640: return any + " couldn’t be saved because there isn’t enough space."
    case 642: return any + " couldn’t be saved because the volume is read only."
    case 3840, 4864: return "The data couldn’t be read because it isn’t in the correct format."
    case 4865: return "The data couldn’t be read because it is missing."
    case 3851, 4866: return "The data couldn’t be written because it isn’t in the correct format."
    default: return nil
    }
  }

  private static let requestTexts = [
    -999: "cancelled", -1000: "bad URL", -1001: "The request timed out.", -1002: "unsupported URL", -1003: "A server with the specified hostname could not be found.",
    -1004: "Could not connect to the server.", -1005: "The network connection was lost.", -1006: "A server with the specified hostname could not be found.", -1007: "too many HTTP redirects",
    -1008: "resource unavailable", -1009: "The Internet connection appears to be offline.", -1011: "There was a bad response from the server.", -1100: "The requested URL was not found on this server.",
    -1200: "An SSL error has occurred and a secure connection to the server cannot be made.",
  ]
}
