import CFNetwork
import CoreFoundation

@main struct Main {
  static func main() {
    func bytes(_ message: CFHTTPMessage, _ text: String) -> Bool { let all = Array(text.utf8); return CFHTTPMessageAppendBytes(message, all, all.count) }
    func text(_ message: CFHTTPMessage) -> String { CFHTTPMessageCopySerializedMessage(message).map { String(decoding: $0.takeRetainedValue() as Data, as: UTF8.self) } ?? "none" }
    let ask = CFHTTPMessageCreateRequest(nil, "POST" as NSString, NSURL(string: "https://user.test:8080/a%20b?c=d")!, kCFHTTPVersion1_1).takeRetainedValue()
    CFHTTPMessageSetHeaderFieldValue(ask, "X-One" as NSString, "1" as NSString); CFHTTPMessageSetHeaderFieldValue(ask, "x-one" as NSString, "2" as NSString); CFHTTPMessageSetBody(ask, NSData(data: Data("hi".utf8)))
    same(text(ask), "POST /a%20b?c=d HTTP/1.1\r\nHost: user.test:8080\r\nX-One: 2\r\n\r\nhi", "a request"); check(CFHTTPMessageIsRequest(ask), "it is one")
    check(CFHTTPMessageAddAuthentication(ask, nil, "me" as NSString, "secret" as NSString, kCFHTTPAuthenticationSchemeBasic, false), "a password"); same(CFHTTPMessageCopyHeaderFieldValue(ask, "authorization" as NSString)?.takeRetainedValue(), "Basic bWU6c2VjcmV0" as NSString, "in its field")
    // A response that comes in pieces
    let answer = CFHTTPMessageCreateEmpty(nil, false).takeRetainedValue()
    check(bytes(answer, "HTTP/1.1 404 Not Fo"), "a start"); check(!CFHTTPMessageIsHeaderComplete(answer), "not yet"); same(text(answer), "none", "nothing to write yet")
    check(bytes(answer, "und\r\nServer: x\r\nSet-Thing: a\r\nset-thing: b\r\nLong: one\r\n two\r\n\r"), "more"); check(!CFHTTPMessageIsHeaderComplete(answer), "still not"); check(bytes(answer, "\nbo"), "the empty line"); check(bytes(answer, "dy"), "the body goes on")
    check(CFHTTPMessageIsHeaderComplete(answer), "complete"); same(CFHTTPMessageGetResponseStatusCode(answer), 404, "its number"); same(CFHTTPMessageCopyResponseStatusLine(answer)?.takeRetainedValue(), "HTTP/1.1 404 Not Found" as NSString, "its first line")
    same(CFHTTPMessageCopyHeaderFieldValue(answer, "SET-THING" as NSString)?.takeRetainedValue(), "a, b" as NSString, "a field that comes twice"); same(CFHTTPMessageCopyHeaderFieldValue(answer, "Long" as NSString)?.takeRetainedValue(), "one two" as NSString, "over two lines")
    same(CFHTTPMessageCopyAllHeaderFields(answer)?.takeRetainedValue().count, 3, "all fields"); same(CFHTTPMessageCopyBody(answer).map { $0.takeRetainedValue() as Data }, Data("body".utf8), "the body")
    // What a small server reads and answers
    let request = CFHTTPMessageCreateEmpty(nil, true).takeRetainedValue(); check(bytes(request, "GET /page?x=1 HTTP/1.1\nHost: localhost:80\n\n"), "a request to read")
    same(CFHTTPMessageCopyRequestMethod(request)?.takeRetainedValue(), "GET" as NSString, "its method"); same(CFHTTPMessageCopyRequestURL(request)?.takeRetainedValue().absoluteString, "http://localhost:80/page?x=1", "its address")
    let good = CFHTTPMessageCreateResponse(nil, 200, nil, kCFHTTPVersion1_1).takeRetainedValue(); same(text(good), "HTTP/1.1 200 OK\r\n\r\n", "a response")
    let copy = CFHTTPMessageCreateCopy(nil, good).takeRetainedValue(); CFHTTPMessageSetHeaderFieldValue(copy, "A" as NSString, "b" as NSString); check(CFHTTPMessageCopyHeaderFieldValue(good, "A" as NSString) == nil, "a copy of its own")
    check(!bytes(CFHTTPMessageCreateEmpty(nil, false).takeRetainedValue(), "What is this\r\n\r\n"), "no message"); finish("HTTP messages")
  }
}
