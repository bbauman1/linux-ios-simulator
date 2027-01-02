import Foundation
// C: extern void vDSP_biquadm(vDSP_biquadm_Setup, const float **, vDSP_Stride, float **, vDSP_Stride, vDSP_Length);
@_cdecl("vDSP_biquadm") @_spi(C) public func c_vDSP_biquadm(_ s: OpaquePointer, _ x: UnsafeMutableRawPointer, _ ix: vDSP_Stride, _ y: UnsafeMutableRawPointer, _ iy: vDSP_Stride, _ n: vDSP_Length) { vDSP_biquadm(s, x.assumingMemoryBound(to: UnsafePointer<Float>.self), ix, y.assumingMemoryBound(to: UnsafeMutablePointer<Float>.self), iy, n) }
// C: extern void vDSP_biquadm_CopyState(vDSP_biquadm_Setup, const struct vDSP_biquadm_SetupStruct *);
@_cdecl("vDSP_biquadm_CopyState") @_spi(C) public func c_vDSP_biquadm_CopyState(_ to: OpaquePointer, _ from: OpaquePointer) { withUnsafePointer(to: from) { vDSP_biquadm_CopyState(to, $0) } }
// C: extern void vDSP_biquadm_SetActiveFilters(vDSP_biquadm_Setup, const bool *);
@_cdecl("vDSP_biquadm_SetActiveFilters") @_spi(C) public func c_vDSP_biquadm_SetActiveFilters(_ s: OpaquePointer, _ on: UnsafeRawPointer) { vDSP_biquadm_SetActiveFilters(s, on.assumingMemoryBound(to: Bool.self)) }
// C: extern void vDSP_biquadmD(vDSP_biquadm_SetupD, const double **, vDSP_Stride, double **, vDSP_Stride, vDSP_Length);
@_cdecl("vDSP_biquadmD") @_spi(C) public func c_vDSP_biquadmD(_ s: OpaquePointer, _ x: UnsafeMutableRawPointer, _ ix: vDSP_Stride, _ y: UnsafeMutableRawPointer, _ iy: vDSP_Stride, _ n: vDSP_Length) { vDSP_biquadmD(s, x.assumingMemoryBound(to: UnsafePointer<Double>.self), ix, y.assumingMemoryBound(to: UnsafeMutablePointer<Double>.self), iy, n) }
// C: extern void vDSP_biquadm_CopyStateD(vDSP_biquadm_SetupD, const struct vDSP_biquadm_SetupStructD *);
@_cdecl("vDSP_biquadm_CopyStateD") @_spi(C) public func c_vDSP_biquadm_CopyStateD(_ to: OpaquePointer, _ from: OpaquePointer) { withUnsafePointer(to: from) { vDSP_biquadm_CopyStateD(to, $0) } }
// C: extern void vDSP_biquadm_SetActiveFiltersD(vDSP_biquadm_SetupD, const bool *);
@_cdecl("vDSP_biquadm_SetActiveFiltersD") @_spi(C) public func c_vDSP_biquadm_SetActiveFiltersD(_ s: OpaquePointer, _ on: UnsafeRawPointer) { vDSP_biquadm_SetActiveFiltersD(s, on.assumingMemoryBound(to: Bool.self)) }
