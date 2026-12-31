@_exported import CoreFoundation
import Foundation
import FoundationNetworking

// HTTP requests and responses as text, which small servers and clients read and write with these functions.
public final class CFHTTPMessage: @unchecked Sendable {
  fileprivate var isRequest: Bool, method = "", url: URL?, status = 0, line = "", version = "HTTP/1.1", fields: [(name: String, value: String)] = [], body = Data()
  /// What was appended while the empty line after the fields hasn't come
  fileprivate var head = Data(), isComplete: Bool
  fileprivate init(isRequest: Bool, isComplete: Bool) { self.isRequest = isRequest; self.isComplete = isComplete }

  fileprivate func append(_ bytes: Data) -> Bool {
    if isComplete { body.append(bytes); return true }
    head.append(bytes)
    // Lines end with CR LF, or only LF
    var at = head.startIndex, end: Data.Index?
    while let feed = head[at...].firstIndex(of: 10) { let text = head[at..<feed]; if at > head.startIndex, text.isEmpty || text.elementsEqual([13]) { end = feed + 1; break }; at = feed + 1 }
    guard let end else { return first(head).map { isRequest ? !$0.isEmpty : $0.hasPrefix("H") } ?? true }
    let lines = String(decoding: head[..<end], as: UTF8.self).split(whereSeparator: \.isNewline).map(String.init); guard let top = lines.first else { return false }
    let parts = top.split(separator: " ", maxSplits: 2).map(String.init)
    if isRequest {
      guard parts.count == 3, parts[2].hasPrefix("HTTP/") else { return false }; method = parts[0]; url = URL(string: parts[1]); version = parts[2]
    } else {
      guard parts.count >= 2, parts[0].hasPrefix("HTTP/"), let number = Int(parts[1]) else { return false }; version = parts[0]; status = number; line = top
    }
    for text in lines.dropFirst() {
      if text.first == " " || text.first == "\t", !fields.isEmpty { fields[fields.count - 1].value += " " + text.trimmingCharacters(in: .whitespaces); continue }  // goes on from the line before
      guard let colon = text.firstIndex(of: ":") else { return false }
      add(String(text[..<colon]), text[text.index(after: colon)...].trimmingCharacters(in: .whitespaces))
    }
    body = Data(head[end...]); head = Data(); isComplete = true
    if isRequest, let host = self["Host"], let path = url, path.host == nil { url = URL(string: "http://\(host)\(path.absoluteString)") ?? path }
    return true
  }
  private func first(_ data: Data) -> String? { data.firstIndex(of: 10).map { String(decoding: data[..<$0], as: UTF8.self) } }
  private func add(_ name: String, _ value: String) { if let i = fields.firstIndex(where: { $0.name.lowercased() == name.lowercased() }) { fields[i].value += ", " + value } else { fields.append((name, value)) } }
  fileprivate subscript(name: String) -> String? {
    get { fields.first { $0.name.lowercased() == name.lowercased() }?.value }
    set {
      let i = fields.firstIndex { $0.name.lowercased() == name.lowercased() }
      if let newValue { if let i { fields[i].value = newValue } else { fields.append((name, newValue)) } } else if let i { fields.remove(at: i) }
    }
  }
  fileprivate var text: Data {
    var out = Data()
    if isRequest {
      var path = url.map { URLComponents(url: $0, resolvingAgainstBaseURL: true)?.percentEncodedPath ?? $0.path } ?? "/"; if path.isEmpty { path = "/" }
      if let query = url.flatMap({ URLComponents(url: $0, resolvingAgainstBaseURL: true)?.percentEncodedQuery }) { path += "?" + query }
      out.append(Data("\(method) \(path) \(version)\r\n".utf8))
      if self["Host"] == nil, let host = url?.host { out.append(Data("Host: \(host)\(url?.port.map { ":\($0)" } ?? "")\r\n".utf8)) }
    } else { out.append(Data("\(line)\r\n".utf8)) }
    for field in fields { out.append(Data("\(field.name): \(field.value)\r\n".utf8)) }
    out.append(Data("\r\n".utf8)); out.append(body); return out
  }
  fileprivate func copy() -> CFHTTPMessage {
    let it = CFHTTPMessage(isRequest: isRequest, isComplete: isComplete); it.method = method; it.url = url; it.status = status; it.line = line; it.version = version; it.fields = fields; it.body = body; it.head = head; return it
  }
}
public let kCFHTTPVersion1_0 = "HTTP/1.0" as NSString, kCFHTTPVersion2_0 = "HTTP/2.0" as NSString, kCFHTTPVersion3_0 = "HTTP/3.0" as NSString
public let kCFHTTPAuthenticationSchemeBasic = "Basic" as NSString, kCFHTTPAuthenticationSchemeDigest = "Digest" as NSString

public func CFHTTPMessageGetTypeID() -> CFTypeID { 0xCF48 }
public func CFHTTPMessageCreateRequest(_ allocator: CFAllocator?, _ method: NSString, _ url: NSURL, _ version: NSString) -> Unmanaged<CFHTTPMessage> {
  let it = CFHTTPMessage(isRequest: true, isComplete: true); it.method = method as String; it.url = url as URL; it.version = version as String; return .passRetained(it)
}
public func CFHTTPMessageCreateResponse(_ allocator: CFAllocator?, _ statusCode: Int, _ statusDescription: NSString?, _ version: NSString) -> Unmanaged<CFHTTPMessage> {
  let it = CFHTTPMessage(isRequest: false, isComplete: true); it.status = statusCode; it.version = version as String
  it.line = "\(it.version) \(statusCode) \(statusDescription.map { $0 as String } ?? reasons[statusCode] ?? HTTPURLResponse.localizedString(forStatusCode: statusCode))"; return .passRetained(it)
}
private let reasons = [200: "OK", 201: "Created", 202: "Accepted", 204: "No Content", 206: "Partial Content", 301: "Moved Permanently", 302: "Found", 304: "Not Modified", 400: "Bad Request", 401: "Unauthorized", 403: "Forbidden", 404: "Not Found", 405: "Method Not Allowed", 500: "Internal Server Error", 501: "Not Implemented", 503: "Service Unavailable"]
public func CFHTTPMessageCreateEmpty(_ allocator: CFAllocator?, _ isRequest: Bool) -> Unmanaged<CFHTTPMessage> { .passRetained(CFHTTPMessage(isRequest: isRequest, isComplete: false)) }
public func CFHTTPMessageCreateCopy(_ allocator: CFAllocator?, _ message: CFHTTPMessage) -> Unmanaged<CFHTTPMessage> { .passRetained(message.copy()) }
/// False for bytes that can't be a message
@discardableResult public func CFHTTPMessageAppendBytes(_ message: CFHTTPMessage, _ newBytes: UnsafePointer<UInt8>, _ numBytes: Int) -> Bool { message.append(Data(bytes: newBytes, count: numBytes)) }
public func CFHTTPMessageIsHeaderComplete(_ message: CFHTTPMessage) -> Bool { message.isComplete }
public func CFHTTPMessageIsRequest(_ message: CFHTTPMessage) -> Bool { message.isRequest }
public func CFHTTPMessageCopyVersion(_ message: CFHTTPMessage) -> Unmanaged<NSString> { .passRetained(message.version as NSString) }
public func CFHTTPMessageCopyRequestMethod(_ request: CFHTTPMessage) -> Unmanaged<NSString>? { request.isRequest && request.isComplete ? .passRetained(request.method as NSString) : nil }
public func CFHTTPMessageCopyRequestURL(_ request: CFHTTPMessage) -> Unmanaged<NSURL>? { request.isRequest ? request.url.map { .passRetained($0 as NSURL) } : nil }
public func CFHTTPMessageGetResponseStatusCode(_ response: CFHTTPMessage) -> Int { response.status }
public func CFHTTPMessageCopyResponseStatusLine(_ response: CFHTTPMessage) -> Unmanaged<NSString>? { response.isRequest || !response.isComplete ? nil : .passRetained(response.line as NSString) }
public func CFHTTPMessageCopyBody(_ message: CFHTTPMessage) -> Unmanaged<NSData>? { message.isComplete ? .passRetained(message.body as NSData) : nil }
public func CFHTTPMessageSetBody(_ message: CFHTTPMessage, _ bodyData: NSData) { message.body = bodyData as Data }
public func CFHTTPMessageCopyHeaderFieldValue(_ message: CFHTTPMessage, _ headerField: NSString) -> Unmanaged<NSString>? { message[headerField as String].map { .passRetained($0 as NSString) } }
public func CFHTTPMessageCopyAllHeaderFields(_ message: CFHTTPMessage) -> Unmanaged<NSDictionary>? {
  message.isComplete ? .passRetained(NSDictionary(dictionary: Dictionary(message.fields.map { ($0.name, $0.value) }) { $1 })) : nil
}
/// nil takes the field away.
public func CFHTTPMessageSetHeaderFieldValue(_ message: CFHTTPMessage, _ headerField: NSString, _ value: NSString?) { message[headerField as String] = value.map { $0 as String } }
public func CFHTTPMessageCopySerializedMessage(_ message: CFHTTPMessage) -> Unmanaged<NSData>? { message.isComplete ? .passRetained(message.text as NSData) : nil }
/// Writes the name and password for the Basic scheme. Digest needs the server's question and isn't there.
@discardableResult public func CFHTTPMessageAddAuthentication(_ request: CFHTTPMessage, _ authenticationFailureResponse: CFHTTPMessage?, _ username: NSString, _ password: NSString, _ authenticationScheme: NSString?, _ forProxy: Bool) -> Bool {
  let scheme = authenticationScheme.map { $0 as String } ?? authenticationFailureResponse?[forProxy ? "Proxy-Authenticate" : "WWW-Authenticate"]?.split(separator: " ").first.map(String.init) ?? "Basic"
  guard request.isRequest, scheme.lowercased() == "basic" else { return false }
  request[forProxy ? "Proxy-Authorization" : "Authorization"] = "Basic " + Data("\(username as String):\(password as String)".utf8).base64EncodedString(); return true
}
