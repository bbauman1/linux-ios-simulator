import Foundation

// What a Progress says about itself. Foundation for Linux has the two texts, always empty, and none of the names for files.
extension Progress {
#if !SIM_OBJC_RUNTIME  // The Objective-C class has these, see MoreNames.swift in compiler/overlay/Foundation.
  private func set(_ value: Any?, _ key: ProgressUserInfoKey) { setUserInfoObject(value, forKey: key) }
  private func number(_ key: ProgressUserInfoKey) -> Int? { let v = userInfo[key]; return v as? Int ?? (v as? NSNumber)?.intValue }
  public var fileOperationKind: FileOperationKind? { get { userInfo[.fileOperationKindKey] as? FileOperationKind } set { set(newValue, .fileOperationKindKey) } }
  public var fileURL: URL? { get { userInfo[.fileURLKey] as? URL } set { set(newValue, .fileURLKey) } }
  public var fileTotalCount: Int? { get { number(.fileTotalCountKey) } set { set(newValue, .fileTotalCountKey) } }
  public var fileCompletedCount: Int? { get { number(.fileCompletedCountKey) } set { set(newValue, .fileCompletedCountKey) } }
  /// Bytes in a second
  public var throughput: Int? { get { number(.throughputKey) } set { set(newValue, .throughputKey) } }
  public var estimatedTimeRemaining: TimeInterval? {
    get { let v = userInfo[.estimatedTimeRemainingKey]; return v as? Double ?? (v as? NSNumber)?.doubleValue ?? (v as? Int).map(Double.init) } set { set(newValue, .estimatedTimeRemainingKey) }
  }
#endif

  // The two texts. An app's own ones are kept next to the rest; FoundationShadow.swift gives apps the setters.
  public var _wholeDescription: String? {
    @_silgen_name("tapsim_progress_text") get {
      if let own = userInfo[progressKey(false)] as? String { return own }
      if kind == .file {
        let verb = switch fileOperationKind {
        case .downloading?: "Downloading"; case .decompressingAfterDownloading?: "Decompressing"; case .receiving?: "Receiving"; case .copying?: "Copying"
        case let other?: other.rawValue.hasSuffix("Uploading") ? "Uploading" : other.rawValue.hasSuffix("Duplicating") ? "Duplicating" : "Processing"
        case nil: "Processing"
        }
        if let name = fileURL?.lastPathComponent, fileTotalCount ?? 1 == 1 { return "\(verb) “\(name)”…" }
        return fileTotalCount.map { "\(verb) \($0.formatted()) file\($0 == 1 ? "" : "s")…" } ?? "\(verb) files…"
      }
      return isIndeterminate ? "" : "\(Int(fractionCompleted * 100))% completed"
    }
  }
  public var _wholeAdditionalDescription: String? {
    @_silgen_name("tapsim_progress_more_text") get {
      if let own = userInfo[progressKey(true)] as? String { return own }
      guard kind == .file else { return isIndeterminate ? "" : "\(completedUnitCount.formatted()) of \(totalUnitCount.formatted())" }
      let bytes = ByteCountFormatter(); bytes.countStyle = .file; bytes.zeroPadsFractionDigits = true
      func size(_ n: Int64) -> String { bytes.string(fromByteCount: n) }
      var words = isIndeterminate ? "" : "\(size(completedUnitCount)) of \(size(totalUnitCount))"
      if let speed = throughput { words += (words.isEmpty ? "" : " ") + "(\(size(Int64(speed)))/s)" }
      if let left = estimatedTimeRemaining, left.isFinite, left >= 0 {
        let parts = [(86400, "day"), (3600, "hour"), (60, "minute"), (1, "second")], all = Int(left.rounded())
        // Two units at most
        let first = parts.firstIndex { all >= $0.0 } ?? 3
        let said = parts[first..<min(first + 2, 4)].compactMap { unit -> String? in
          let n = (unit.0 == parts[first].0 ? all : all % parts[first].0) / unit.0
          return n == 0 && unit.0 != 1 || n == 0 && first < 3 ? nil : "\(n) \(unit.1)\(n == 1 ? "" : "s")"
        }
        words += (words.isEmpty ? "" : " — ") + "About \(said.joined(separator: ", ")) remaining"
      }
      return words
    }
  }
}
public func simulatorProgressText(_ progress: Progress, more: Bool) -> String { (more ? progress._wholeAdditionalDescription : progress._wholeDescription) ?? "" }
public func simulatorSetProgressText(_ progress: Progress, _ text: String?, more: Bool) { progress.setUserInfoObject(text, forKey: progressKey(more)) }
private func progressKey(_ more: Bool) -> ProgressUserInfoKey { .init(rawValue: more ? "simulatorAdditionalDescription" : "simulatorDescription") }
#if SIM_OBJC_RUNTIME
/// For the class itself, in AppleNames.m
@_cdecl("SIMProgressText") public func _progressText(_ progress: Progress, _ more: Bool) -> NSString { simulatorProgressText(progress, more: more) as NSString }
#endif
