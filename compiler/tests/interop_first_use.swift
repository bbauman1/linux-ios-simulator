// The first thing this program touches is a class whose only field has a size that is known at run time.
import Foundation
@MainActor protocol Stepping: AnyObject { func go() }
@MainActor final class Typing: NSObject, @preconcurrency Stepping { var next: CheckedContinuation<[String], Never>?; func go() { next = nil } }
@main struct FirstUse {
  @MainActor static func main() async {
    let t = Typing(); let empty = t.next == nil; t.go(); let kept = t.isKind(of: Typing.self)
    print(empty && kept ? "ok  " : "FAIL", "a field of a size known at run time leaves the object's class alone"); exit(empty && kept ? 0 : 1)
  }
}
