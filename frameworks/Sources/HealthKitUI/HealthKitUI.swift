@_exported import HealthKit
@_exported import SwiftUI

extension View {
  /// Asks for the health data when the trigger changes. As with the store itself, the answer comes without Apple's sheet.
  nonisolated public func healthDataAccessRequest(store: HKHealthStore, shareTypes: Set<HKSampleType>, readTypes: Set<HKObjectType>? = nil, trigger: some Equatable, completion: @escaping @Sendable (Result<Bool, any Error>) -> Void) -> some View {
    onChange(of: trigger) { store.requestAuthorization(toShare: shareTypes, read: readTypes) { done, error in Task { @MainActor in completion(error.map { .failure($0) } ?? .success(done)) } } }
  }
  nonisolated public func healthDataAccessRequest(store: HKHealthStore, readTypes: Set<HKObjectType>, trigger: some Equatable, completion: @escaping @Sendable (Result<Bool, any Error>) -> Void) -> some View {
    healthDataAccessRequest(store: store, shareTypes: [], readTypes: readTypes, trigger: trigger, completion: completion)
  }
  /// For types whose objects a person allows one by one. All of them are allowed here.
  nonisolated public func healthDataAccessRequest(store: HKHealthStore, objectType: HKObjectType, predicate: NSPredicate? = nil, trigger: some Equatable, completion: @escaping @Sendable (Result<Bool, any Error>) -> Void) -> some View {
    healthDataAccessRequest(store: store, shareTypes: [], readTypes: [objectType], trigger: trigger, completion: completion)
  }
}
