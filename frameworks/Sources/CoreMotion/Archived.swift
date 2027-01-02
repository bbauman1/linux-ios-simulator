// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension CMAttitude: _SimArchived {}
extension CMDyskineticSymptomResult: _SimArchived, _SimUnchanging {}
extension CMLogItem: _SimArchived, _SimUnchanging {}
extension CMOdometerData: _SimArchived, _SimUnchanging {}
extension CMPedometerData: _SimArchived, _SimUnchanging {}
extension CMPedometerEvent: _SimArchived, _SimUnchanging {}
extension CMTremorResult: _SimArchived, _SimUnchanging {}
extension CMWaterSubmersionEvent: _SimArchived, _SimUnchanging {}
extension CMWaterSubmersionMeasurement: _SimArchived, _SimUnchanging {}
extension CMWaterTemperature: _SimArchived, _SimUnchanging {}
#endif
