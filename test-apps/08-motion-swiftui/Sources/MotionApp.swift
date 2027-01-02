import SwiftUI

@main
struct MotionApp: App {
    private let page = UserDefaults.standard.string(forKey: "page") ?? "curves"

    var body: some Scene {
        WindowGroup {
            Group {
                switch page {
                case "transitions": TransitionsPage()
                case "steps": StepsPage()
                case "phases": PhasesPage()
                case "matched": MatchedPage()
                case "scrolled": ScrolledPage()
                default: CurvesPage()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .ignoresSafeArea()
        }
    }
}
