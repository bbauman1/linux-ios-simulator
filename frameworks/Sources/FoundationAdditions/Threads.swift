import Foundation

// Apple's Foundation shows all of Darwin, where these have the type that pthread_mutexattr_settype takes. In Glibc they are Int.
// They are disfavored so that code written for Linux, such as Int32(PTHREAD_MUTEX_RECURSIVE), still means Glibc's.
@_disfavoredOverload public var PTHREAD_MUTEX_NORMAL: Int32 { 0 }
@_disfavoredOverload public var PTHREAD_MUTEX_RECURSIVE: Int32 { 1 }
@_disfavoredOverload public var PTHREAD_MUTEX_ERRORCHECK: Int32 { 2 }
@_disfavoredOverload public var PTHREAD_MUTEX_DEFAULT: Int32 { 0 }
public var PTHREAD_MUTEX_POLICY_FAIRSHARE_NP: Int32 { 1 }
public var PTHREAD_MUTEX_POLICY_FIRSTFIT_NP: Int32 { 3 }
/// Linux mutexes are always handed to whoever comes first, so there is nothing to choose.
@discardableResult
public func pthread_mutexattr_setpolicy_np(_ attributes: UnsafeMutablePointer<pthread_mutexattr_t>, _ policy: Int32) -> Int32 {
  policy == PTHREAD_MUTEX_POLICY_FAIRSHARE_NP || policy == PTHREAD_MUTEX_POLICY_FIRSTFIT_NP ? 0 : EINVAL
}
