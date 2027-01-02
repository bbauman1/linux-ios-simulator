// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension PDFAnnotation: _SimCopied {}
extension PDFAction: _SimCopied {}
extension PDFAppearanceCharacteristics: _SimCopied {}
extension PDFBorder: _SimArchived, _SimCopied {}
extension PDFDestination: _SimCopied {}
#endif
