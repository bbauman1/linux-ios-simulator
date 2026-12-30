import Foundation
import FoundationNetworking

/// Loads requests as apps did before URLSession. Only the calls that need no delegate.
open class NSURLConnection: NSObject, @unchecked Sendable {
  /// Apple's checks whether the app can load such an address at all.
  open class func canHandle(_ request: URLRequest) -> Bool { ["http", "https", "file", "data"].contains(request.url?.scheme?.lowercased() ?? "") }
  open class func sendAsynchronousRequest(_ request: URLRequest, queue: OperationQueue, completionHandler handler: @escaping (URLResponse?, Data?, (any Error)?) -> Void) {
    nonisolated(unsafe) let handler = handler
    URLSession.shared.dataTask(with: request) { data, response, error in
      queue.addOperation { handler(response, data, error) }
    }.resume()
  }
  open class func sendSynchronousRequest(_ request: URLRequest, returning response: UnsafeMutablePointer<URLResponse?>?) throws -> Data {
    nonisolated(unsafe) var result: (Data?, URLResponse?, (any Error)?)
    let done = DispatchSemaphore(value: 0)
    URLSession.shared.dataTask(with: request) { result = ($0, $1, $2); done.signal() }.resume()
    done.wait()
    response?.pointee = result.1
    if let error = result.2 { throw error }
    return result.0 ?? Data()
  }
}
