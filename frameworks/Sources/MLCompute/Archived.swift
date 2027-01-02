// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension MLCActivationDescriptor: _SimCopied {}
extension MLCConvolutionDescriptor: _SimCopied {}
extension MLCDevice: _SimCopied {}
extension MLCEmbeddingDescriptor: _SimCopied {}
extension MLCLSTMDescriptor: _SimCopied {}
extension MLCLossDescriptor: _SimCopied {}
extension MLCMatMulDescriptor: _SimCopied {}
extension MLCMultiheadAttentionDescriptor: _SimCopied {}
extension MLCOptimizer: _SimCopied {}
extension MLCOptimizerDescriptor: _SimCopied {}
extension MLCPaddingLayer: _SimCopied {}
extension MLCPoolingDescriptor: _SimCopied {}
extension MLCTensor: _SimCopied {}
extension MLCTensorDescriptor: _SimCopied {}
extension MLCTensorOptimizerDeviceData: _SimCopied {}
extension MLCYOLOLossDescriptor: _SimCopied {}
#endif
