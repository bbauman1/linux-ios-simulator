// Written by scripts/vdsp.py: vForce on pointers.
import Foundation

public func vvceilf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = a.rounded(.up) } }
public func vvfloorf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = a.rounded(.down) } }
public func vvintf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = a.rounded(.towardZero) } }
public func vvnintf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = a.rounded(.toNearestOrEven) } }
public func vvrsqrtf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = 1 / a.squareRoot() } }
public func vvrecf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = 1 / a } }
public func vvsqrtf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = a.squareRoot() } }
public func vvsinpif(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = sinpi(a) } }
public func vvcospif(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = cospi(a) } }
public func vvtanpif(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = sinpi(a) / cospi(a) } }
public func vvexpf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.exp(a) } }
public func vvexpm1f(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.expm1(a) } }
public func vvexp2f(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.exp2(a) } }
public func vvlogf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.log(a) } }
public func vvlog1pf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.log1p(a) } }
public func vvlog2f(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.log2(a) } }
public func vvlog10f(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.log10(a) } }
public func vvlogbf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.logb(a) } }
public func vvsinf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.sin(a) } }
public func vvcosf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.cos(a) } }
public func vvtanf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.tan(a) } }
public func vvsinhf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.sinh(a) } }
public func vvcoshf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.cosh(a) } }
public func vvtanhf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.tanh(a) } }
public func vvasinf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.asin(a) } }
public func vvacosf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.acos(a) } }
public func vvatanf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.atan(a) } }
public func vvasinhf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.asinh(a) } }
public func vvacoshf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.acosh(a) } }
public func vvatanhf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.atanh(a) } }
public func vvfabsf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = abs(a) } }
public func vvcbrtf(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.cbrt(a) } }
public func vvatan2f(_ z: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = Foundation.atan2(y, x) } }
public func vvpowf(_ z: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = Foundation.pow(x, y) } }
public func vvdivf(_ z: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = y / x } }
public func vvfmodf(_ z: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = y.truncatingRemainder(dividingBy: x) } }
public func vvremainderf(_ z: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = y.remainder(dividingBy: x) } }
public func vvcopysignf(_ z: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = Foundation.copysign(y, x) } }
public func vvnextafterf(_ z: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = y == x ? x : y < x ? y.nextUp : y.nextDown } }
/// Every element of `x` to the power of one number.
public func vvpowsf(_ z: UnsafeMutablePointer<Float>, _ y: UnsafePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { let y = y.pointee; for i in 0..<Int(n.pointee) { z[i] = Foundation.pow(x[i], y) } }
public func vvsincosf(_ z: UnsafeMutablePointer<Float>, _ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; z[i] = sin(a); y[i] = cos(a) } }
public func vvceil(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = a.rounded(.up) } }
public func vvfloor(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = a.rounded(.down) } }
public func vvint(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = a.rounded(.towardZero) } }
public func vvnint(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = a.rounded(.toNearestOrEven) } }
public func vvrsqrt(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = 1 / a.squareRoot() } }
public func vvrec(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = 1 / a } }
public func vvsqrt(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = a.squareRoot() } }
public func vvsinpi(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = sinpi(a) } }
public func vvcospi(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = cospi(a) } }
public func vvtanpi(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = sinpi(a) / cospi(a) } }
public func vvexp(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.exp(a) } }
public func vvexpm1(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.expm1(a) } }
public func vvexp2(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.exp2(a) } }
public func vvlog(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.log(a) } }
public func vvlog1p(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.log1p(a) } }
public func vvlog2(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.log2(a) } }
public func vvlog10(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.log10(a) } }
public func vvlogb(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.logb(a) } }
public func vvsin(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.sin(a) } }
public func vvcos(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.cos(a) } }
public func vvtan(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.tan(a) } }
public func vvsinh(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.sinh(a) } }
public func vvcosh(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.cosh(a) } }
public func vvtanh(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.tanh(a) } }
public func vvasin(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.asin(a) } }
public func vvacos(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.acos(a) } }
public func vvatan(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.atan(a) } }
public func vvasinh(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.asinh(a) } }
public func vvacosh(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.acosh(a) } }
public func vvatanh(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.atanh(a) } }
public func vvfabs(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = abs(a) } }
public func vvcbrt(_ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; y[i] = Foundation.cbrt(a) } }
public func vvatan2(_ z: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = Foundation.atan2(y, x) } }
public func vvpow(_ z: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = Foundation.pow(x, y) } }
public func vvdiv(_ z: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = y / x } }
public func vvfmod(_ z: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = y.truncatingRemainder(dividingBy: x) } }
public func vvremainder(_ z: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = y.remainder(dividingBy: x) } }
public func vvcopysign(_ z: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = Foundation.copysign(y, x) } }
public func vvnextafter(_ z: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let y = y[i], x = x[i]; z[i] = y == x ? x : y < x ? y.nextUp : y.nextDown } }
/// Every element of `x` to the power of one number.
public func vvpows(_ z: UnsafeMutablePointer<Double>, _ y: UnsafePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { let y = y.pointee; for i in 0..<Int(n.pointee) { z[i] = Foundation.pow(x[i], y) } }
public func vvsincos(_ z: UnsafeMutablePointer<Double>, _ y: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ n: UnsafePointer<Int32>) { for i in 0..<Int(n.pointee) { let a = x[i]; z[i] = sin(a); y[i] = cos(a) } }
/// Exact at multiples of a half.
func sinpi(_ x: Float) -> Float { let r = x.remainder(dividingBy: 2); if r == r.rounded() { return 0 }; if abs(r) == 0.5 { return r > 0 ? 1 : -1 }; return sin(r * .pi) }
func cospi(_ x: Float) -> Float { let r = abs(x.remainder(dividingBy: 2)); if r == 0.5 || r == 1.5 { return 0 }; return cos(r * .pi) }
/// Exact at multiples of a half.
func sinpi(_ x: Double) -> Double { let r = x.remainder(dividingBy: 2); if r == r.rounded() { return 0 }; if abs(r) == 0.5 { return r > 0 ? 1 : -1 }; return sin(r * .pi) }
func cospi(_ x: Double) -> Double { let r = abs(x.remainder(dividingBy: 2)); if r == 0.5 || r == 1.5 { return 0 }; return cos(r * .pi) }
