// What `import Foundation` brings along, and names that need a Swift declaration.
@_exported import FoundationInternationalization
@_exported import Dispatch
@_exported import SimDarwin

// FoundationEssentials has small versions of these for its own use. The Objective-C classes are the real ones.
public typealias Dimension = NSDimension
public typealias FileManager = NSFileManager
public typealias NotificationCenter = NSNotificationCenter
public typealias ProcessInfo = NSProcessInfo
public typealias FileManagerDelegate = NSFileManagerDelegate
public typealias NSErrorPointer = AutoreleasingUnsafeMutablePointer<NSError?>?
