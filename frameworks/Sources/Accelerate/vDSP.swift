// The part of vDSP that apps use most. The functions keep Apple's argument order, which is unusual for vsub and vdiv.
import Foundation

public typealias vDSP_Length = UInt
public typealias vDSP_Stride = Int

// MARK: Float
public func vDSP_vadd(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] + b[i * ib] } }
public func vDSP_vmul(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] * b[i * ib] } }
/// The second vector minus the first.
public func vDSP_vsub(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = b[i * ib] - a[i * ia] } }
/// The second vector divided by the first.
public func vDSP_vdiv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = b[i * ib] / a[i * ia] } }
public func vDSP_vmax(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = max(a[i * ia], b[i * ib]) } }
public func vDSP_vmin(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = min(a[i * ia], b[i * ib]) } }
public func vDSP_vsmul(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] * b.pointee } }
public func vDSP_vsadd(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] + b.pointee } }
public func vDSP_vsdiv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] / b.pointee } }
public func vDSP_vsq(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] * a[i * ia] } }
public func vDSP_vabs(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = abs(a[i * ia]) } }
public func vDSP_vneg(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = -a[i * ia] } }
public func vDSP_sve(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { c.pointee = sum(a, ia, n) { $0 } }
public func vDSP_svesq(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { c.pointee = sum(a, ia, n) { $0 * $0 } }
public func vDSP_svemg(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { c.pointee = sum(a, ia, n) { abs($0) } }
public func vDSP_meanv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { c.pointee = sum(a, ia, n) { $0 } / Float(n) }
public func vDSP_measqv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { c.pointee = sum(a, ia, n) { $0 * $0 } / Float(n) }
public func vDSP_meamgv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { c.pointee = sum(a, ia, n) { abs($0) } / Float(n) }
public func vDSP_rmsqv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { c.pointee = (sum(a, ia, n) { $0 * $0 } / Float(n)).squareRoot() }
public func vDSP_maxv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { c.pointee = (0..<Int(n)).reduce(-Float.infinity) { max($0, a[$1 * ia]) } }
public func vDSP_minv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { c.pointee = (0..<Int(n)).reduce(Float.infinity) { min($0, a[$1 * ia]) } }
public func vDSP_maxmgv(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { c.pointee = (0..<Int(n)).reduce(0) { max($0, abs(a[$1 * ia])) } }
public func vDSP_dotpr(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ b: UnsafePointer<Float>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length) { c.pointee = (0..<Int(n)).reduce(0) { $0 + a[$1 * ia] * b[$1 * ib] } }
public func vDSP_vclip(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ low: UnsafePointer<Float>, _ high: UnsafePointer<Float>, _ d: UnsafeMutablePointer<Float>, _ id: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { d[i * id] = min(max(a[i * ia], low.pointee), high.pointee) } }
public func vDSP_vclr(_ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = 0 } }
public func vDSP_vfill(_ a: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a.pointee } }
public func vDSP_vramp(_ start: UnsafePointer<Float>, _ step: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = start.pointee + Float(i) * step.pointee } }
/// Decibels. `kind` is 0 for power and 1 for amplitude.
public func vDSP_vdbcon(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ zero: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length, _ kind: UInt32) { for i in 0..<Int(n) { c[i * ic] = (kind == 0 ? 10 : 20) * log10(a[i * ia] / zero.pointee) } }
/// Filters, and keeps one result for every `factor` inputs.
public func vDSP_desamp(_ a: UnsafePointer<Float>, _ factor: vDSP_Stride, _ filter: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>, _ n: vDSP_Length, _ taps: vDSP_Length) { for i in 0..<Int(n) { c[i] = (0..<Int(taps)).reduce(0) { $0 + a[i * factor + $1] * filter[$1] } } }
private func sum(_ a: UnsafePointer<Float>, _ ia: Int, _ n: UInt, _ each: (Float) -> Float) -> Float { (0..<Int(n)).reduce(0) { $0 + each(a[$1 * ia]) } }
public func vDSP_vflt8(_ a: UnsafePointer<Int8>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Float(a[i * ia]) } }
public func vDSP_vfix8(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int8>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Int8(a[i * ia]) } }
public func vDSP_vflt16(_ a: UnsafePointer<Int16>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Float(a[i * ia]) } }
public func vDSP_vfix16(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int16>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Int16(a[i * ia]) } }
public func vDSP_vflt32(_ a: UnsafePointer<Int32>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Float(a[i * ia]) } }
public func vDSP_vfix32(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Int32(a[i * ia]) } }
public func vDSP_vfltu8(_ a: UnsafePointer<UInt8>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Float(a[i * ia]) } }
public func vDSP_vfixu8(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<UInt8>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = UInt8(a[i * ia]) } }
public func vDSP_vfltu16(_ a: UnsafePointer<UInt16>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Float(a[i * ia]) } }
public func vDSP_vfixu16(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<UInt16>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = UInt16(a[i * ia]) } }
public func vDSP_vfltu32(_ a: UnsafePointer<UInt32>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Float(a[i * ia]) } }
public func vDSP_vfixu32(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<UInt32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = UInt32(a[i * ia]) } }

// MARK: Double
public func vDSP_vaddD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] + b[i * ib] } }
public func vDSP_vmulD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] * b[i * ib] } }
/// The second vector minus the first.
public func vDSP_vsubD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = b[i * ib] - a[i * ia] } }
/// The second vector divided by the first.
public func vDSP_vdivD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = b[i * ib] / a[i * ia] } }
public func vDSP_vmaxD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = max(a[i * ia], b[i * ib]) } }
public func vDSP_vminD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = min(a[i * ia], b[i * ib]) } }
public func vDSP_vsmulD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] * b.pointee } }
public func vDSP_vsaddD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] + b.pointee } }
public func vDSP_vsdivD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] / b.pointee } }
public func vDSP_vsqD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] * a[i * ia] } }
public func vDSP_vabsD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = abs(a[i * ia]) } }
public func vDSP_vnegD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = -a[i * ia] } }
public func vDSP_sveD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { c.pointee = sum(a, ia, n) { $0 } }
public func vDSP_svesqD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { c.pointee = sum(a, ia, n) { $0 * $0 } }
public func vDSP_svemgD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { c.pointee = sum(a, ia, n) { abs($0) } }
public func vDSP_meanvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { c.pointee = sum(a, ia, n) { $0 } / Double(n) }
public func vDSP_measqvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { c.pointee = sum(a, ia, n) { $0 * $0 } / Double(n) }
public func vDSP_meamgvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { c.pointee = sum(a, ia, n) { abs($0) } / Double(n) }
public func vDSP_rmsqvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { c.pointee = (sum(a, ia, n) { $0 * $0 } / Double(n)).squareRoot() }
public func vDSP_maxvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { c.pointee = (0..<Int(n)).reduce(-Double.infinity) { max($0, a[$1 * ia]) } }
public func vDSP_minvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { c.pointee = (0..<Int(n)).reduce(Double.infinity) { min($0, a[$1 * ia]) } }
public func vDSP_maxmgvD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { c.pointee = (0..<Int(n)).reduce(0) { max($0, abs(a[$1 * ia])) } }
public func vDSP_dotprD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ b: UnsafePointer<Double>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length) { c.pointee = (0..<Int(n)).reduce(0) { $0 + a[$1 * ia] * b[$1 * ib] } }
public func vDSP_vclipD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ low: UnsafePointer<Double>, _ high: UnsafePointer<Double>, _ d: UnsafeMutablePointer<Double>, _ id: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { d[i * id] = min(max(a[i * ia], low.pointee), high.pointee) } }
public func vDSP_vclrD(_ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = 0 } }
public func vDSP_vfillD(_ a: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a.pointee } }
public func vDSP_vrampD(_ start: UnsafePointer<Double>, _ step: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = start.pointee + Double(i) * step.pointee } }
/// Decibels. `kind` is 0 for power and 1 for amplitude.
public func vDSP_vdbconD(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ zero: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length, _ kind: UInt32) { for i in 0..<Int(n) { c[i * ic] = (kind == 0 ? 10 : 20) * log10(a[i * ia] / zero.pointee) } }
/// Filters, and keeps one result for every `factor` inputs.
public func vDSP_desampD(_ a: UnsafePointer<Double>, _ factor: vDSP_Stride, _ filter: UnsafePointer<Double>, _ c: UnsafeMutablePointer<Double>, _ n: vDSP_Length, _ taps: vDSP_Length) { for i in 0..<Int(n) { c[i] = (0..<Int(taps)).reduce(0) { $0 + a[i * factor + $1] * filter[$1] } } }
private func sum(_ a: UnsafePointer<Double>, _ ia: Int, _ n: UInt, _ each: (Double) -> Double) -> Double { (0..<Int(n)).reduce(0) { $0 + each(a[$1 * ia]) } }
public func vDSP_vflt8D(_ a: UnsafePointer<Int8>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Double(a[i * ia]) } }
public func vDSP_vfix8D(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int8>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Int8(a[i * ia]) } }
public func vDSP_vflt16D(_ a: UnsafePointer<Int16>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Double(a[i * ia]) } }
public func vDSP_vfix16D(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int16>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Int16(a[i * ia]) } }
public func vDSP_vflt32D(_ a: UnsafePointer<Int32>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Double(a[i * ia]) } }
public func vDSP_vfix32D(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Int32(a[i * ia]) } }
public func vDSP_vfltu8D(_ a: UnsafePointer<UInt8>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Double(a[i * ia]) } }
public func vDSP_vfixu8D(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<UInt8>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = UInt8(a[i * ia]) } }
public func vDSP_vfltu16D(_ a: UnsafePointer<UInt16>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Double(a[i * ia]) } }
public func vDSP_vfixu16D(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<UInt16>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = UInt16(a[i * ia]) } }
public func vDSP_vfltu32D(_ a: UnsafePointer<UInt32>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Double(a[i * ia]) } }
public func vDSP_vfixu32D(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<UInt32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = UInt32(a[i * ia]) } }

/// The same for collections.
public enum vDSP {
    public static func sum<A: AccelerateBuffer>(_ a: A) -> Float where A.Element == Float { a.reduce(0, +) }
    public static func mean<A: AccelerateBuffer>(_ a: A) -> Float where A.Element == Float { a.reduce(0, +) / Float(a.count) }
    public static func meanSquare<A: AccelerateBuffer>(_ a: A) -> Float where A.Element == Float { a.reduce(0) { $0 + $1 * $1 } / Float(a.count) }
    public static func rootMeanSquare<A: AccelerateBuffer>(_ a: A) -> Float where A.Element == Float { meanSquare(a).squareRoot() }
    public static func sumOfSquares<A: AccelerateBuffer>(_ a: A) -> Float where A.Element == Float { a.reduce(0) { $0 + $1 * $1 } }
    public static func maximum<A: AccelerateBuffer>(_ a: A) -> Float where A.Element == Float { a.max() ?? -.infinity }
    public static func minimum<A: AccelerateBuffer>(_ a: A) -> Float where A.Element == Float { a.min() ?? .infinity }
    public static func maximumMagnitude<A: AccelerateBuffer>(_ a: A) -> Float where A.Element == Float { a.reduce(0) { max($0, abs($1)) } }
    public static func dot<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, _ b: B) -> Float where A.Element == Float, B.Element == Float { zip(a, b).reduce(0) { $0 + $1.0 * $1.1 } }
    public static func add<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, _ b: B) -> [Float] where A.Element == Float, B.Element == Float { zip(a, b).map(+) }
    public static func subtract<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, _ b: B) -> [Float] where A.Element == Float, B.Element == Float { zip(a, b).map(-) }
    public static func multiply<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, _ b: B) -> [Float] where A.Element == Float, B.Element == Float { zip(a, b).map(*) }
    public static func divide<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, _ b: B) -> [Float] where A.Element == Float, B.Element == Float { zip(a, b).map(/) }
    public static func add<A: AccelerateBuffer>(_ x: Float, _ a: A) -> [Float] where A.Element == Float { a.map { x + $0 } }
    public static func multiply<A: AccelerateBuffer>(_ x: Float, _ a: A) -> [Float] where A.Element == Float { a.map { x * $0 } }
    public static func divide<A: AccelerateBuffer>(_ a: A, _ x: Float) -> [Float] where A.Element == Float { a.map { $0 / x } }
    public static func square<A: AccelerateBuffer>(_ a: A) -> [Float] where A.Element == Float { a.map { $0 * $0 } }
    public static func absolute<A: AccelerateBuffer>(_ a: A) -> [Float] where A.Element == Float { a.map { abs($0) } }
    public static func clip<A: AccelerateBuffer>(_ a: A, to bounds: ClosedRange<Float>) -> [Float] where A.Element == Float { a.map { min(max($0, bounds.lowerBound), bounds.upperBound) } }
    public static func sum<A: AccelerateBuffer>(_ a: A) -> Double where A.Element == Double { a.reduce(0, +) }
    public static func mean<A: AccelerateBuffer>(_ a: A) -> Double where A.Element == Double { a.reduce(0, +) / Double(a.count) }
    public static func meanSquare<A: AccelerateBuffer>(_ a: A) -> Double where A.Element == Double { a.reduce(0) { $0 + $1 * $1 } / Double(a.count) }
    public static func rootMeanSquare<A: AccelerateBuffer>(_ a: A) -> Double where A.Element == Double { meanSquare(a).squareRoot() }
    public static func sumOfSquares<A: AccelerateBuffer>(_ a: A) -> Double where A.Element == Double { a.reduce(0) { $0 + $1 * $1 } }
    public static func maximum<A: AccelerateBuffer>(_ a: A) -> Double where A.Element == Double { a.max() ?? -.infinity }
    public static func minimum<A: AccelerateBuffer>(_ a: A) -> Double where A.Element == Double { a.min() ?? .infinity }
    public static func maximumMagnitude<A: AccelerateBuffer>(_ a: A) -> Double where A.Element == Double { a.reduce(0) { max($0, abs($1)) } }
    public static func dot<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, _ b: B) -> Double where A.Element == Double, B.Element == Double { zip(a, b).reduce(0) { $0 + $1.0 * $1.1 } }
    public static func add<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, _ b: B) -> [Double] where A.Element == Double, B.Element == Double { zip(a, b).map(+) }
    public static func subtract<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, _ b: B) -> [Double] where A.Element == Double, B.Element == Double { zip(a, b).map(-) }
    public static func multiply<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, _ b: B) -> [Double] where A.Element == Double, B.Element == Double { zip(a, b).map(*) }
    public static func divide<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, _ b: B) -> [Double] where A.Element == Double, B.Element == Double { zip(a, b).map(/) }
    public static func add<A: AccelerateBuffer>(_ x: Double, _ a: A) -> [Double] where A.Element == Double { a.map { x + $0 } }
    public static func multiply<A: AccelerateBuffer>(_ x: Double, _ a: A) -> [Double] where A.Element == Double { a.map { x * $0 } }
    public static func divide<A: AccelerateBuffer>(_ a: A, _ x: Double) -> [Double] where A.Element == Double { a.map { $0 / x } }
    public static func square<A: AccelerateBuffer>(_ a: A) -> [Double] where A.Element == Double { a.map { $0 * $0 } }
    public static func absolute<A: AccelerateBuffer>(_ a: A) -> [Double] where A.Element == Double { a.map { abs($0) } }
    public static func clip<A: AccelerateBuffer>(_ a: A, to bounds: ClosedRange<Double>) -> [Double] where A.Element == Double { a.map { min(max($0, bounds.lowerBound), bounds.upperBound) } }
}
public protocol AccelerateBuffer: Collection {}
extension Array: AccelerateBuffer {}
extension ArraySlice: AccelerateBuffer {}
extension ContiguousArray: AccelerateBuffer {}
extension UnsafeBufferPointer: AccelerateBuffer {}
extension UnsafeMutableBufferPointer: AccelerateBuffer {}
extension Slice: AccelerateBuffer where Base: AccelerateBuffer {}
