import Foundation
@_spi(Host) import DeveloperToolsSupport

extension Image {
    nonisolated public init(_ resource: ImageResource) { self.init(resource.name, bundle: resource.bundle) }
    nonisolated public init(decorative resource: ImageResource) { self.init(decorative: resource.name, bundle: resource.bundle) }
}
extension Color {
    nonisolated public init(_ resource: ColorResource) { self.init(resource.name, bundle: resource.bundle) }
}
extension Label where Title == Text, Icon == Image {
    public init(_ title: LocalizedStringKey, image resource: ImageResource) { self.init(title: { Text(title) }, icon: { Image(resource) }) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, image resource: ImageResource) { self.init(title: { Text(title) }, icon: { Image(resource) }) }
}
extension Button where Label == SwiftUI.Label<Text, Image> {
    @preconcurrency nonisolated public init(_ title: LocalizedStringKey, image resource: ImageResource, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { SwiftUI.Label(title, image: resource) } }
    @preconcurrency @_disfavoredOverload nonisolated public init<S: StringProtocol>(_ title: S, image resource: ImageResource, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { SwiftUI.Label(title, image: resource) } }
}
