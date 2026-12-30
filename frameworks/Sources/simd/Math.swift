import Foundation

// The functions of math.h on every number of a vector, as Apple's simd has them

private func each<V: SIMD>(_ x: V, _ body: (V.Scalar) -> V.Scalar) -> V { var out = x; for i in x.indices { out[i] = body(x[i]) }; return out }
private func each<V: SIMD>(_ x: V, _ y: V, _ body: (V.Scalar, V.Scalar) -> V.Scalar) -> V { var out = x; for i in x.indices { out[i] = body(x[i], y[i]) }; return out }

public func sin<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.sin($0) } }
public func cos<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.cos($0) } }
public func tan<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.tan($0) } }
public func asin<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.asin($0) } }
public func acos<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.acos($0) } }
public func atan<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.atan($0) } }
public func sinh<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.sinh($0) } }
public func cosh<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.cosh($0) } }
public func tanh<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.tanh($0) } }
public func asinh<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.asinh($0) } }
public func acosh<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.acosh($0) } }
public func atanh<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.atanh($0) } }
public func exp<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.exp($0) } }
public func exp2<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.exp2($0) } }
public func expm1<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.expm1($0) } }
public func log<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.log($0) } }
public func log2<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.log2($0) } }
public func log10<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.log10($0) } }
public func log1p<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.log1p($0) } }
public func cbrt<V: SIMD>(_ x: V) -> V where V.Scalar == Float { each(x) { Foundation.cbrt($0) } }
public func pow<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Float { each(x, y) { Foundation.pow($0, $1) } }
public func atan2<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Float { each(x, y) { Foundation.atan2($0, $1) } }
public func hypot<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Float { each(x, y) { Foundation.hypot($0, $1) } }
public func fmod<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Float { each(x, y) { Foundation.fmod($0, $1) } }
public func remainder<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Float { each(x, y) { Foundation.remainder($0, $1) } }
public func sin<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.sin($0) } }
public func cos<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.cos($0) } }
public func tan<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.tan($0) } }
public func asin<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.asin($0) } }
public func acos<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.acos($0) } }
public func atan<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.atan($0) } }
public func sinh<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.sinh($0) } }
public func cosh<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.cosh($0) } }
public func tanh<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.tanh($0) } }
public func asinh<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.asinh($0) } }
public func acosh<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.acosh($0) } }
public func atanh<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.atanh($0) } }
public func exp<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.exp($0) } }
public func exp2<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.exp2($0) } }
public func expm1<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.expm1($0) } }
public func log<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.log($0) } }
public func log2<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.log2($0) } }
public func log10<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.log10($0) } }
public func log1p<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.log1p($0) } }
public func cbrt<V: SIMD>(_ x: V) -> V where V.Scalar == Double { each(x) { Foundation.cbrt($0) } }
public func pow<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Double { each(x, y) { Foundation.pow($0, $1) } }
public func atan2<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Double { each(x, y) { Foundation.atan2($0, $1) } }
public func hypot<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Double { each(x, y) { Foundation.hypot($0, $1) } }
public func fmod<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Double { each(x, y) { Foundation.fmod($0, $1) } }
public func remainder<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Double { each(x, y) { Foundation.remainder($0, $1) } }
