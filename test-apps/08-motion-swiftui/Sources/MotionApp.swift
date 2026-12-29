import SwiftUI

@main
struct MotionApp: App {
    private let page = UserDefaults.standard.string(forKey: "page") ?? "curves"

    var body: some Scene {
        WindowGroup {
            Group {
                if page == "transitions" { TransitionsPage() } else { CurvesPage() }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .ignoresSafeArea()
        }
    }
}
