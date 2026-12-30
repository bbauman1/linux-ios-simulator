extension Bundle {
  public func urls(forResourcesWithExtension kind: String?, subdirectory: String?) -> [URL]? { paths(forResourcesOfType: kind ?? "", inDirectory: subdirectory).map { URL(fileURLWithPath: $0) } }
}
