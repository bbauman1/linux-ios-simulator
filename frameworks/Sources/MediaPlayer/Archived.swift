// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension MPAdTimeRange: _SimCopied {}
extension MPAppEntityIdentifier: _SimArchived, _SimCopied {}
extension MPMediaEntity: _SimArchived {}
extension MPMediaLibrary: _SimArchived {}
extension MPMediaPredicate: _SimArchived {}
extension MPMediaQuery: _SimArchived, _SimCopied {}
extension MPMediaQuerySection: _SimArchived, _SimCopied {}
extension MPMovieAccessLog: _SimCopied {}
extension MPMovieAccessLogEvent: _SimCopied {}
extension MPMovieErrorLog: _SimCopied {}
extension MPMovieErrorLogEvent: _SimCopied {}
#endif
