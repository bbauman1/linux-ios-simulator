@_exported import AppIntents
@_exported import SwiftUI

extension Button where Label == SwiftUI.Label<Text, Image> {
  @preconcurrency @MainActor public init(_ titleKey: LocalizedStringKey, image: ImageResource, role: ButtonRole? = nil, intent: some AppIntent) { self.init(role: role, intent: intent) { SwiftUI.Label(titleKey, image: image) } }
  @_disfavoredOverload @preconcurrency @MainActor public init(_ title: some StringProtocol, image: ImageResource, role: ButtonRole? = nil, intent: some AppIntent) { self.init(role: role, intent: intent) { SwiftUI.Label(title, image: image) } }
}
