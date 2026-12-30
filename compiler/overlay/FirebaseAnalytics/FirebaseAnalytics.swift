@_exported import FirebaseAnalytics
import StoreKit
import SwiftUI

extension Analytics {
    public static func logTransaction(_ transaction: StoreKit.Transaction) {}
}

extension View {
    /// Logs a screen view each time this view appears.
    public func analyticsScreen(name: String, class: String = "View", extraParameters: [String: Any] = [:]) -> some View {
        onAppear {
            let names = [AnalyticsParameterScreenName: name, AnalyticsParameterScreenClass: `class`]
            Analytics.logEvent(AnalyticsEventScreenView, parameters: extraParameters.merging(names) { _, new in new })
        }
    }
}
