import Foundation

/// The two texts of a `Progress`: what the app sets, or else Apple's own words for how far it is. FoundationShadow.swift shows them to apps.
public func simulatorProgressText(_ progress: Progress, more: Bool) -> String {
  if let text = progress.userInfo[key(more)] as? String { return text }
  if more { return progress.isIndeterminate ? "" : "\(progress.completedUnitCount.formatted()) of \(progress.totalUnitCount.formatted())" }
  return progress.isIndeterminate ? "" : "\(Int(progress.fractionCompleted * 100))% completed"
}
public func simulatorSetProgressText(_ progress: Progress, _ text: String?, more: Bool) { progress.setUserInfoObject(text, forKey: key(more)) }
private func key(_ more: Bool) -> ProgressUserInfoKey { .init(rawValue: more ? "simulatorAdditionalDescription" : "simulatorDescription") }
