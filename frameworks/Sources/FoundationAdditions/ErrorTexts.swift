import Foundation

/// The key of a sentence that says what failed, which goes before the reason. Linux Foundation doesn't have it.
public let NSLocalizedFailureErrorKey = "NSLocalizedFailure"

// What errors say, in Apple's words. Apps show these texts to people, and Linux Foundation has its own: "Failed to connect to localhost
// port 1 after 0 ms: Couldn't connect to server". Compare with test-apps/scripts/error-texts.swift. MethodFixes.swift puts these methods in place.
extension NSError {
  #if SIM_OBJC_RUNTIME
  private func foundationsInfo() -> [String: Any] { userInfo }
  private func foundationsReason() -> String? { userInfo[NSLocalizedFailureReasonErrorKey] as? String }
  #else
  @_silgen_name("$s10Foundation7NSErrorC8userInfoSDySSypGvg") private func foundationsInfo() -> [String: Any]
  @_silgen_name("$s10Foundation7NSErrorC22localizedFailureReasonSSSgvg") private func foundationsReason() -> String?
  #endif

  /// Errors of a request have the text of curl.
  @_silgen_name("tapsim_error_info") public func _info() -> [String: Any] {
    var info = foundationsInfo()
    guard domain == NSURLErrorDomain, info["NSErrorFailingURLStringKey"] != nil, info[NSLocalizedDescriptionKey] is String, let text = Self.requestTexts[code] else { return info }
    info[NSLocalizedDescriptionKey] = text
    return info
  }

  @_silgen_name("tapsim_error_text") public func _text() -> String {
    let info = _info()
    if let text = info[NSLocalizedDescriptionKey] as? String { return text }
    let reason = localizedFailureReason
    if let failure = info[NSLocalizedFailureErrorKey] as? String { return reason.map { failure + " " + $0 } ?? failure }
    return fileText(info) ?? "The operation couldn’t be completed. " + (reason ?? "(\(domain == NSCocoaErrorDomain ? "Cocoa" : domain) error \(code).)")
  }

  @_silgen_name("tapsim_error_description") public func _summary() -> String {
    let info = _info(), text = info[NSLocalizedDescriptionKey] as? String ?? fileText(info) ?? localizedFailureReason ?? "(null)"
    return "Error Domain=\(domain) Code=\(code) \"\(text)\"" + (info.isEmpty ? "" : " UserInfo={\(info.map { "\($0)=\($1 is NSError ? "0x\(String(UInt(bitPattern: ObjectIdentifier($1 as! NSError)), radix: 16)) {\($1)}" : "\($1)")" }.joined(separator: ", "))}")
  }

  @_silgen_name("tapsim_error_reason") public func _reason() -> String? {
    if domain == NSCocoaErrorDomain, code == 516, let file = file(userInfo), userInfo[NSLocalizedFailureReasonErrorKey] == nil { return "A file with the name “\(file.name)” already exists." }
    return foundationsReason()
  }
  @_silgen_name("tapsim_error_suggestion") public func _suggestion() -> String? {
    userInfo[NSLocalizedRecoverySuggestionErrorKey] as? String ?? (domain == NSCocoaErrorDomain ? Self.fileTexts[code]?.suggestion : nil)
  }

  private func file(_ info: [String: Any]) -> (name: String, folder: String)? {
    guard let path = info[NSFilePathErrorKey] as? String ?? (info[NSURLErrorKey] as? URL)?.path else { return nil }
    return ((path as NSString).lastPathComponent, ((path as NSString).deletingLastPathComponent as NSString).lastPathComponent)
  }
  /// Errors about files name the file, if they know it.
  private func fileText(_ info: [String: Any]) -> String? {
    guard domain == NSCocoaErrorDomain, let texts = Self.fileTexts[code] else { return nil }
    guard let file = file(info) else { return texts.plain }
    let action = (info["NSUserStringVariant"] as? [String])?.first
    if code == 4, action == "Remove" { return "“\(file.name)” couldn’t be removed." }
    if code == 516, action == "Copy" || action == "Move", let target = info["NSDestinationFilePath"] as? String {
      let folder = ((target as NSString).deletingLastPathComponent as NSString).lastPathComponent
      return "“\(file.name)” couldn’t be \(action == "Copy" ? "copied" : "moved") to “\(folder)” because an item with the same name already exists."
    }
    return (texts.named ?? texts.plain).split(separator: "%", omittingEmptySubsequences: false).enumerated().map { part in
      if part.offset > 0, part.element.hasPrefix("file") { return file.name + part.element.dropFirst(4) }
      if part.offset > 0, part.element.hasPrefix("folder") { return file.folder + part.element.dropFirst(6) }
      return String(part.element)
    }.joined()
  }

  /// By the code of a Cocoa error: the text alone, the text with a file, and what to do about it. Measured on iOS 18.0 and 27.2.
  private static let fileTexts: [Int: (plain: String, named: String?, suggestion: String?)] = [
    4: ("The file doesn’t exist.", "The file “%file” doesn’t exist.", nil),
    255: ("The file couldn’t be locked.", "The file “%file” couldn’t be locked.", "The file might already be locked, or you may not have permission to lock it."),
    256: ("The file couldn’t be opened.", "The file “%file” couldn’t be opened.", nil),
    257: ("The file couldn’t be opened because you don’t have permission to view it.", "The file “%file” couldn’t be opened because you don’t have permission to view it.", "To view or change permissions, select the item in the Finder and choose File > Get Info."),
    258: ("The file name is invalid.", "The item couldn’t be opened because the file name “%file” is invalid.", nil),
    259: ("The file couldn’t be opened because it isn’t in the correct format.", "The file “%file” couldn’t be opened because it isn’t in the correct format.", "The file might be corrupted, truncated, or in an unexpected format."),
    260: ("The file couldn’t be opened because it doesn’t exist.", "The file “%file” couldn’t be opened because there is no such file.", nil),
    261: ("The file couldn’t be opened using the specified text encoding.", nil, "The file may have been saved using a different text encoding, or it may not be a text file."),
    262: ("The file couldn’t be opened because the specified URL type isn’t supported.", nil, nil),
    263: ("The item couldn’t be opened because it is too large.", "The item “%file” couldn’t be opened because it is too large.", nil),
    264: ("The file couldn’t be opened because the text encoding of the contents couldn’t be determined.", "The file “%file” couldn’t be opened because the text encoding of its contents can’t be determined.", "You may be able to open the file by specifying a text encoding."),
    512: ("The file couldn’t be saved.", "The file “%file” couldn’t be saved in the folder “%folder”.", nil),
    513: ("The file couldn’t be saved because you don’t have permission.", "You don’t have permission to save the file “%file” in the folder “%folder”.", "To view or change permissions, select the item in the Finder and choose File > Get Info."),
    514: ("The item couldn’t be saved because the file name is invalid.", "The item couldn’t be saved because the file name “%file” is invalid.", nil),
    516: ("The file couldn’t be saved because a file with the same name already exists.", "The file “%file” couldn’t be saved in the folder “%folder” because a file with the same name already exists.", "To save the file, either provide a different name, or move aside or delete the existing file, and try again."),
    517: ("The file couldn’t be saved using the specified text encoding.", nil, "If possible, select a different text encoding."),
    518: ("The file couldn’t be saved because the specified URL type isn’t supported.", nil, nil),
    640: ("The file couldn’t be saved because there isn’t enough space.", "You can’t save the file “%file” because there isn’t enough space.", "Remove some files from the volume, and then try again."),
    642: ("The file couldn’t be saved because the volume is read only.", "You can’t save the file “%file” because the volume is read only.", "Try saving the file to another volume."),
    1024: ("The value is invalid.", nil, "Please provide a valid value."),
    2048: ("The value is invalid.", nil, "Please provide a valid value."),
    3072: ("The operation was cancelled.", nil, nil),
    3328: ("The requested operation couldn’t be completed because the feature is not supported.", nil, nil),
    3840: ("The data couldn’t be read because it isn’t in the correct format.", nil, nil),
    3841: ("The data couldn’t be read because it is in a format that this application doesn’t understand.", nil, nil),
    3842: ("The data couldn’t be read because of an error in the source of the data.", nil, nil),
    3851: ("The data couldn’t be written because of an error in the destination for the data.", nil, nil),
    4097: ("Couldn’t communicate with a helper application.", nil, "Try your operation again. If that fails, quit and relaunch the application and try again."),
    4099: ("Couldn’t communicate with a helper application.", nil, "Try your operation again. If that fails, quit and relaunch the application and try again."),
    4101: ("Couldn’t communicate with a helper application.", nil, "Try your operation again. If that fails, quit and relaunch the application and try again."),
    4353: ("Couldn’t retrieve the contents of the file because it is not available on iCloud yet.", "Couldn’t retrieve the contents of “%file” because it is not available on iCloud yet.", "Please wait for the device which created this document to upload it to iCloud."),
    4354: ("Couldn’t upload the file to iCloud because there isn’t enough space in your account.", "Couldn’t upload “%file” to iCloud because there isn’t enough space in your account.", "Please visit iCloud settings to make more space available on your account."),
    4355: ("Couldn’t access your iCloud account. The iCloud servers might be unreachable or your settings might be incorrect.", nil, "Please check your network and your iCloud settings."),
    4608: ("Handoff couldn’t be completed.", nil, nil),
    4864: ("The data couldn’t be read because it isn’t in the correct format.", nil, nil),
    4865: ("The data couldn’t be read because it is missing.", nil, nil),
    4866: ("The data couldn’t be written because it isn’t in the correct format.", nil, nil),
  ]

  private static let requestTexts = [
    -999: "cancelled", -1000: "bad URL", -1001: "The request timed out.", -1002: "unsupported URL", -1003: "A server with the specified hostname could not be found.",
    -1004: "Could not connect to the server.", -1005: "The network connection was lost.", -1006: "A server with the specified hostname could not be found.", -1007: "too many HTTP redirects",
    -1008: "resource unavailable", -1009: "The Internet connection appears to be offline.", -1011: "There was a bad response from the server.", -1100: "The requested URL was not found on this server.",
    -1200: "An SSL error has occurred and a secure connection to the server cannot be made.",
  ]
}
#if SIM_OBJC_RUNTIME
/// compiler/overlay/Foundation/AppleTexts.m asks this for NSError's methods.
@_cdecl("SIMErrorText") public func _simErrorText(_ error: NSError, _ kind: Int32) -> NSString? {
  switch kind {
  case 0: return error._text() as NSString
  case 1: return error._reason() as NSString?
  case 2: return error._suggestion() as NSString?
  default: return error._summary() as NSString
  }
}
#endif
