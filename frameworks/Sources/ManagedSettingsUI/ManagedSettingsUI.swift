// The names of Apple's ManagedSettingsUI, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
import ManagedSettings

func _missing<T>(_ what: String = #function) -> T { fatalError("ManagedSettingsUI: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct ShieldConfiguration: @unchecked Sendable {
  public var backgroundBlurStyle: UIBlurEffect.Style? = nil
  public var backgroundColor: UIColor? = nil
  public var icon: UIImage? = nil
  public var title: ShieldConfiguration.Label? = nil
  public var subtitle: ShieldConfiguration.Label? = nil
  public var primaryButtonLabel: ShieldConfiguration.Label? = nil
  public var primaryButtonBackgroundColor: UIColor? = nil
  public var secondaryButtonLabel: ShieldConfiguration.Label? = nil
  public var secondaryButtonSubmenuItems: [String]? = nil
  public init(backgroundBlurStyle: UIBlurEffect.Style? = nil, backgroundColor: UIColor? = nil, icon: UIImage? = nil, title: ShieldConfiguration.Label? = nil, subtitle: ShieldConfiguration.Label? = nil, primaryButtonLabel: ShieldConfiguration.Label? = nil, primaryButtonBackgroundColor: UIColor? = nil, secondaryButtonLabel: ShieldConfiguration.Label? = nil) { self.backgroundBlurStyle = backgroundBlurStyle; self.backgroundColor = backgroundColor; self.icon = icon; self.title = title; self.subtitle = subtitle; self.primaryButtonLabel = primaryButtonLabel; self.primaryButtonBackgroundColor = primaryButtonBackgroundColor; self.secondaryButtonLabel = secondaryButtonLabel }
  public init(backgroundBlurStyle: UIBlurEffect.Style? = nil, backgroundColor: UIColor? = nil, icon: UIImage? = nil, title: ShieldConfiguration.Label? = nil, subtitle: ShieldConfiguration.Label? = nil, primaryButtonLabel: ShieldConfiguration.Label? = nil, primaryButtonBackgroundColor: UIColor? = nil, secondaryButtonLabel: ShieldConfiguration.Label? = nil, secondaryButtonSubmenuItems: [String]? = nil) { self.backgroundBlurStyle = backgroundBlurStyle; self.backgroundColor = backgroundColor; self.icon = icon; self.title = title; self.subtitle = subtitle; self.primaryButtonLabel = primaryButtonLabel; self.primaryButtonBackgroundColor = primaryButtonBackgroundColor; self.secondaryButtonLabel = secondaryButtonLabel; self.secondaryButtonSubmenuItems = secondaryButtonSubmenuItems }
  init() {}
}
extension ShieldConfiguration { public struct Label: @unchecked Sendable {
  public var color: UIColor = .clear
  public var text: String = ""
  public init(text: String, color: UIColor) { self.text = text; self.color = color }
  init() {}
} }
open class ShieldConfigurationDataSource: NSObject, @unchecked Sendable {
  open func configuration(shielding: Application) -> ShieldConfiguration { ShieldConfiguration() }
  open func configuration(shielding: Application, in b: ActivityCategory) -> ShieldConfiguration { ShieldConfiguration() }
  open func configuration(shielding: WebDomain) -> ShieldConfiguration { ShieldConfiguration() }
  open func configuration(shielding: WebDomain, in b: ActivityCategory) -> ShieldConfiguration { ShieldConfiguration() }
}
