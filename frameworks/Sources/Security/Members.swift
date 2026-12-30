// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import Glibc
import FoundationNetworking
import Foundation
import CoreFoundation
import FoundationAdditions

extension SecAccessControlCreateFlags {
  public static let watch = SecAccessControlCreateFlags(rawValue: 4)
  public static let companion = SecAccessControlCreateFlags(rawValue: 11)
}
extension SecItemImportExportKeyParameters {
}
