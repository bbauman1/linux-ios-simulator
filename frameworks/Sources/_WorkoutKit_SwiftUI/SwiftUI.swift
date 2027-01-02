@_exported import WorkoutKit
@_exported import SwiftUI
import HealthKit

/// What the plan holds, in our own look. No watch is paired, so it can't be sent to one.
private struct Preview: View {
  let plan: WorkoutPlan, close: () -> Void
  private var kind: String { switch plan.workout { case .goal: "Goal"; case .custom: "Custom"; case .pacer: "Pacer"; case .swimBikeRun: "Multisport" } }
  private var name: String { switch plan.workout.activity { case .running: "Running"; case .cycling: "Cycling"; case .walking: "Walking"; case .hiking: "Hiking"; case .swimming: "Swimming"; case .swimBikeRun: "Swim, Bike, Run"; case .rowing: "Rowing"; case .yoga: "Yoga"; default: "Workout" } }
  var body: some View {
    NavigationStack {
      List {
        LabeledContent("Activity", value: name); LabeledContent("Type", value: kind)
        if case .custom(let custom) = plan.workout {
          if let title = custom.displayName { LabeledContent("Name", value: title) }
          LabeledContent("Blocks", value: "\(custom.blocks.count)")
        }
        Section { Text("No Apple Watch is paired.").foregroundStyle(.secondary) }
      }
      .navigationTitle("Workout").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done", action: close) } }
    }
  }
}
extension View {
  nonisolated public func workoutPreview(_ workout: WorkoutPlan, isPresented: Binding<Bool>) -> some View { sheet(isPresented: isPresented) { Preview(plan: workout) { isPresented.wrappedValue = false } } }
}
