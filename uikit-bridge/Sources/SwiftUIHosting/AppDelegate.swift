import SwiftUI
import UIKit
import Combine

/// Gives a SwiftUI app a UIKit app delegate. The app's struct is made before UIKit starts, so UIKit starts with the
/// delegate that is made here.
@propertyWrapper @preconcurrency @MainActor
public struct UIApplicationDelegateAdaptor<DelegateType: NSObject & UIApplicationDelegate>: DynamicProperty {
    public let wrappedValue: DelegateType
    public init(_ delegateType: DelegateType.Type = DelegateType.self) {
        wrappedValue = _new(delegateType) as! DelegateType
        Launch.delegate = wrappedValue
    }
    public init(_ delegateType: DelegateType.Type = DelegateType.self) where DelegateType: ObservableObject {
        let d = _new(delegateType) as! DelegateType
        wrappedValue = d
        Launch.delegate = d
        Launch.adapt = { AnyView($0.environmentObject(d)) }
    }
}
extension UIApplicationDelegateAdaptor where DelegateType: ObservableObject {
    public var projectedValue: ObservedObject<DelegateType>.Wrapper { ObservedObject(wrappedValue: wrappedValue).projectedValue }
}
