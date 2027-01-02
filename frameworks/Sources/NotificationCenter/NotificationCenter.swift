// The names of Apple's NotificationCenter, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics

func _missing<T>(_ what: String = #function) -> T { fatalError("NotificationCenter: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol NCWidgetProviding {
  func widgetMarginInsets(forProposedMarginInsets: UIEdgeInsets) -> UIEdgeInsets
  func widgetActiveDisplayModeDidChange(_ a: NCWidgetDisplayMode, withMaximumSize: CGSize)
  func widgetPerformUpdate(completionHandler: @escaping (NCUpdateResult) -> Void)
  var widgetAllowsEditing: Bool { get }
  func widgetDidBeginEditing()
  func widgetDidEndEditing()
}
extension NCWidgetProviding {
  public func widgetMarginInsets(forProposedMarginInsets: UIEdgeInsets) -> UIEdgeInsets { .zero }
  public func widgetActiveDisplayModeDidChange(_ a: NCWidgetDisplayMode, withMaximumSize: CGSize) {  }
  public func widgetPerformUpdate(completionHandler: @escaping (NCUpdateResult) -> Void) { completionHandler(.newData) }
  public var widgetAllowsEditing: Bool { false }
  public func widgetDidBeginEditing() {  }
  public func widgetDidEndEditing() {  }
}
public enum NCWidgetDisplayMode: Int, Sendable {
  case compact
  case expanded
}
public enum NCUpdateResult: UInt, Sendable {
  case newData
  case noData
  case failed
}
open class NCWidgetController: NSObject, @unchecked Sendable {
  public static func widgetController() -> Self { _missing("widgetController") }
  open func setHasContent(_ a: Bool, forWidgetWithBundleIdentifier: String) {  }
  public static func `default`() -> NCWidgetController { NCWidgetController() }
}
@preconcurrency @MainActor open class NCWidgetSearchViewController: UIViewController, @unchecked Sendable {
  open weak var delegate: (any NCWidgetSearchViewDelegate)? = nil
  open var searchDescription: String? = nil
  open var searchResultsPlaceholderString: String? = nil
  open var searchResultKeyPath: String? = nil
  open var searchResults: [Any]? = nil
}
public protocol NCWidgetSearchViewDelegate: NSObjectProtocol {
  func widgetSearch(_ a: NCWidgetSearchViewController, searchForTerm: String, maxResults: Int)
  func widgetSearch(_ a: NCWidgetSearchViewController, resultSelected: Any)
  func widgetSearchTermCleared(_ a: NCWidgetSearchViewController)
}
extension NCWidgetSearchViewDelegate {
  public func widgetSearch(_ a: NCWidgetSearchViewController, searchForTerm: String, maxResults: Int) {  }
  public func widgetSearch(_ a: NCWidgetSearchViewController, resultSelected: Any) {  }
  public func widgetSearchTermCleared(_ a: NCWidgetSearchViewController) {  }
}
@preconcurrency @MainActor open class NCWidgetListViewController: UIViewController, @unchecked Sendable {
  open weak var delegate: (any NCWidgetListViewDelegate)? = nil
  open var contents: [Any] = []
  open var minimumVisibleRowCount: Int = 0
  open var hasDividerLines: Bool = false
  #if !SIM_OBJC_RUNTIME   // Otherwise every view controller has it, as isEditing.
  open var editing: Bool = false
  #endif
  open var showsAddButtonWhenEditing: Bool = false
}
public protocol NCWidgetListViewDelegate: NSObjectProtocol {
  func widgetList(_ a: NCWidgetListViewController, didRemoveRow: Int)
  func widgetList(_ a: NCWidgetListViewController, shouldRemoveRow: Int) -> Bool
  func widgetListPerformAddAction(_ a: NCWidgetListViewController)
  func widgetList(_ a: NCWidgetListViewController, didReorderRow: Int, toRow: Int)
  func widgetList(_ a: NCWidgetListViewController, shouldReorderRow: Int) -> Bool
}
extension NCWidgetListViewDelegate {
  public func widgetList(_ a: NCWidgetListViewController, didRemoveRow: Int) {  }
  public func widgetList(_ a: NCWidgetListViewController, shouldRemoveRow: Int) -> Bool { false }
  public func widgetListPerformAddAction(_ a: NCWidgetListViewController) {  }
  public func widgetList(_ a: NCWidgetListViewController, didReorderRow: Int, toRow: Int) {  }
  public func widgetList(_ a: NCWidgetListViewController, shouldReorderRow: Int) -> Bool { false }
}
