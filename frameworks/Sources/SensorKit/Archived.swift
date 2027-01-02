// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension SRAcousticSettings: _SimArchived, _SimUnchanging {}
extension SRAcousticSettings.Accessibility: _SimArchived, _SimUnchanging {}
extension SRAcousticSettings.Accessibility.BackgroundSounds: _SimArchived, _SimUnchanging {}
extension SRAcousticSettings.Accessibility.HeadphoneAccommodations: _SimArchived, _SimUnchanging {}
extension SRAcousticSettings.MusicEQ: _SimArchived, _SimUnchanging {}
extension SRAudioLevel: _SimArchived, _SimUnchanging {}
extension SRDeletionRecord: _SimArchived {}
extension SRDevice: _SimArchived, _SimUnchanging {}
extension SRElectrocardiogramData: _SimArchived, _SimUnchanging {}
extension SRElectrocardiogramSample: _SimArchived, _SimUnchanging {}
extension SRElectrocardiogramSession: _SimArchived, _SimUnchanging {}
extension SRFaceMetrics: _SimArchived, _SimUnchanging {}
extension SRFaceMetricsExpression: _SimArchived, _SimUnchanging {}
extension SRHeadphoneSettings: _SimArchived, _SimUnchanging {}
extension SRHeadphoneSettings.HearingAssistance: _SimArchived, _SimUnchanging {}
extension SRMediaEvent: _SimArchived, _SimUnchanging {}
extension SRPhotoplethysmogramAccelerometerSample: _SimArchived, _SimUnchanging {}
extension SRPhotoplethysmogramOpticalSample: _SimArchived, _SimUnchanging {}
extension SRPhotoplethysmogramSample: _SimArchived, _SimUnchanging {}
extension SRSleepSession: _SimArchived, _SimUnchanging {}
extension SRSourceDevice: _SimArchived, _SimUnchanging {}
extension SRSpeechExpression: _SimArchived, _SimUnchanging {}
extension SRSpeechMetrics: _SimArchived, _SimUnchanging {}
extension SRSupplementalCategory: _SimArchived, _SimUnchanging {}
extension SRWristTemperature: _SimArchived, _SimUnchanging {}
extension SRWristTemperatureSession: _SimArchived, _SimUnchanging {}
#endif
