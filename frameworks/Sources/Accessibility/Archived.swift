// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension AXBrailleMap: _SimArchived {}
extension AXBrailleTable: _SimArchived, _SimCopied {}
extension AXBrailleTranslationResult: _SimArchived, _SimCopied {}
extension AXCategoricalDataAxisDescriptor: _SimCopied {}
extension AXChartDescriptor: _SimCopied {}
extension AXDataPoint: _SimCopied {}
extension AXDataPointValue: _SimCopied {}
extension AXDataSeriesDescriptor: _SimCopied {}
extension AXNumericDataAxisDescriptor: _SimCopied {}
extension AccessibilityRequest: _SimArchived, _SimCopied {}
#endif
