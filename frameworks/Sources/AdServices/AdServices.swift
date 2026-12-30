@_exported import Foundation

public enum AAAttributionError: Int, Error, Sendable { case networkError = 1, internalError, platformNotSupported }
/// As in Apple's simulator, there is no attribution.
open class AAAttribution: NSObject { open class func attributionToken() throws -> String { throw AAAttributionError.platformNotSupported } }
