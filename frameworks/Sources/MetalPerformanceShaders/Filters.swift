import Foundation
@_exported import Metal

// Without a graphics processor nothing here can run. See Metal.

public func MPSSupportsMTLDevice(_ device: (any MTLDevice)?) -> Bool { false }

open class MPSKernel: NSObject {
  public let device: any MTLDevice
  open var label: String?
  public init(device: any MTLDevice) { self.device = device; super.init() }
}
open class MPSUnaryImageKernel: MPSKernel {
  open func encode(commandBuffer: any MTLCommandBuffer, sourceTexture: any MTLTexture, destinationTexture: any MTLTexture) {
    fatalError("Metal Performance Shaders needs a graphics processor. Ask MPSSupportsMTLDevice first")
  }
}
open class MPSImageThresholdBinary: MPSUnaryImageKernel {
  public let thresholdValue: Float, maximumValue: Float
  public init(device: any MTLDevice, thresholdValue: Float, maximumValue: Float, linearGrayColorTransform transform: UnsafePointer<Float>?) { self.thresholdValue = thresholdValue; self.maximumValue = maximumValue; super.init(device: device) }
}
open class MPSImageGaussianBlur: MPSUnaryImageKernel {
  public let sigma: Float
  public init(device: any MTLDevice, sigma: Float) { self.sigma = sigma; super.init(device: device) }
}
