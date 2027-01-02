import Foundation
@_implementationOnly import CoreFoundation

/// What subclasses of `Bundle` derive from instead; the source rewriter puts it there. Apps that let people choose a language have one,
/// whose `localizedString(forKey:value:table:)` asks another bundle.
///
/// A subclass needs all that `Bundle` has, and some of that uses types of the toolchain's own CoreFoundation, which apps don't see: ours has
/// its name. This module sees it, and because it is built with library evolution, subclasses of this class don't have to.
open class _SubBundle: Bundle, @unchecked Sendable {}
