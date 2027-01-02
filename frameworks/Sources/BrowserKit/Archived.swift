// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension BEBrowserData: _SimArchived {}
extension BEExportMetadata: _SimArchived {}
extension BEExportOptions: _SimArchived {}
extension BEImportMetadata: _SimArchived {}
extension BEImportOptions: _SimArchived {}
#endif
