// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension GKAchievement: _SimArchived {}
extension GKAchievementDescription: _SimArchived {}
extension GKBasePlayer: _SimCopied {}
extension GKChallenge: _SimArchived {}
extension GKLeaderboardSet: _SimArchived {}
extension GKScore: _SimArchived {}
#endif
