#!/usr/bin/env python3
"""Writes Sources/Accelerate/{Vectors,Buffers,Force}.swift: vDSP's functions on pointers, vDSP's functions on arrays, and vForce.
Each is written once here and comes out for Float and Double. usage: scripts/vdsp.py (from frameworks/)"""
import re

# Parameters: a = vector and stride, *b = one number read through a pointer, >c = vector written, *>c = one number written,
# ~a = split complex vector, ~*b = one split complex number, n = count. Anything with a colon is written as it is.
# In a body, A stands for this element of a.
V = r'''
vadd a b >c n | C = A + B
vsub b a >c n | C = A - B | The second vector minus the first.
vmul a b >c n | C = A * B
vdiv b a >c n | C = A / B | The second vector divided by the first.
vmax a b >c n | C = max(A, B)
vmin a b >c n | C = min(A, B)
vmaxmg a b >c n | C = max(abs(A), abs(B))
vminmg a b >c n | C = min(abs(A), abs(B))
vdist a b >c n | C = (A * A + B * B).squareRoot()
vsmul a *b >c n | C = A * B
vsadd a *b >c n | C = A + B
vsdiv a *b >c n | C = A / B
svdiv *a b >c n | C = A / B
vthr a *b >c n | C = A >= B ? A : B
vthres a *b >c n | C = A >= B ? A : 0
vthrsc a *b *c >d n | D = A >= B ? C : -C
vlim a *b *c >d n | D = A >= B ? C : -C
vclip a *b *c >d n | D = min(max(A, B), C)
viclip a *b *c >d n | D = A <= B || A >= C ? A : (A < 0 ? B : C)
vsq a >c n | C = A * A
vssq a >c n | C = A * abs(A)
vabs a >c n | C = abs(A)
vnabs a >c n | C = -abs(A)
vneg a >c n | C = -A
vfrac a >c n | C = A - A.rounded(.towardZero)
vfill *a >c n | C = A
vclr >c n | C = 0
vam a b c >d n | D = (A + B) * C
vasm a b *c >d n | D = (A + B) * C
vsbm a b c >d n | D = (A - B) * C
vsbsm a b *c >d n | D = (A - B) * C
vma a b c >d n | D = A * B + C
vmsa a b *c >d n | D = A * B + C
vmsb a b c >d n | D = A * B - C
vsma a *b c >d n | D = A * B + C
vsmsa a *b *c >d n | D = A * B + C
vsmsb a *b c >d n | D = A * B - C
vaam a b c d >e n | E = (A + B) * (C + D)
vasbm a b c d >e n | E = (A + B) * (C - D)
vsbsbm a b c d >e n | E = (A - B) * (C - D)
vmma a b c d >e n | E = A * B + C * D
vmmsb a b c d >e n | E = A * B - C * D
vsmsma a *b c *d >e n | E = A * B + C * D
vpythg a b c d >e n | E = ((A - C) * (A - C) + (B - D) * (B - D)).squareRoot()
venvlp a b c >d n | D = C < B || C > A ? C : 0
vintb a b *c >d n | D = A + C * (B - A)
vavlin a *b >c n | C = (C * B + A) / (B + 1)
vaddsub a b >c >d n | let x = A, y = B; C = y + x; D = y - x
vswap >a >b n | let x = A; A = B; B = x
vramp *a *b >c n | C = A + T(i) * B
vgen *a *b >c n | C = n < 2 ? A : A + T(i) * (B - A) / T(n - 1)
vtmerg a b >c n | C = n < 2 ? A : A + T(i) * (B - A) / T(n - 1)
'''
# Bodies written out. N is the count as an Int.
F = r'''
sve a *>c n | c.pointee = total(a, ia, n) { $0 }
svesq a *>c n | c.pointee = total(a, ia, n) { $0 * $0 }
svemg a *>c n | c.pointee = total(a, ia, n) { abs($0) }
svs a *>c n | c.pointee = total(a, ia, n) { $0 * abs($0) }
sve_svesq a *>s *>q n | s.pointee = total(a, ia, n) { $0 }; q.pointee = total(a, ia, n) { $0 * $0 }
meanv a *>c n | c.pointee = total(a, ia, n) { $0 } / T(n)
measqv a *>c n | c.pointee = total(a, ia, n) { $0 * $0 } / T(n)
meamgv a *>c n | c.pointee = total(a, ia, n) { abs($0) } / T(n)
mvessq a *>c n | c.pointee = total(a, ia, n) { $0 * abs($0) } / T(n)
rmsqv a *>c n | c.pointee = (total(a, ia, n) { $0 * $0 } / T(n)).squareRoot()
maxv a *>c n | var best = -T.infinity; for i in 0..<N { best = max(best, a[i * ia]) }; c.pointee = best
minv a *>c n | var best = T.infinity; for i in 0..<N { best = min(best, a[i * ia]) }; c.pointee = best
maxmgv a *>c n | var best: T = 0; for i in 0..<N { best = max(best, abs(a[i * ia])) }; c.pointee = best
minmgv a *>c n | var best = T.infinity; for i in 0..<N { best = min(best, abs(a[i * ia])) }; c.pointee = best
maxvi a *>c i:UnsafeMutablePointer<vDSP_Length> n | (c.pointee, i.pointee) = first(a, ia, n, -.infinity) { $0 } than: { $0 > $1 } | The index counts the stride: it is an index into the memory.
minvi a *>c i:UnsafeMutablePointer<vDSP_Length> n | (c.pointee, i.pointee) = first(a, ia, n, .infinity) { $0 } than: { $0 < $1 }
maxmgvi a *>c i:UnsafeMutablePointer<vDSP_Length> n | (c.pointee, i.pointee) = first(a, ia, n, -.infinity) { abs($0) } than: { $0 > $1 }
minmgvi a *>c i:UnsafeMutablePointer<vDSP_Length> n | (c.pointee, i.pointee) = first(a, ia, n, .infinity) { abs($0) } than: { $0 < $1 }
dotpr a b *>c n | var sum: T = 0; for i in 0..<N { sum += a[i * ia] * b[i * ib] }; c.pointee = sum
distancesq a b *>c n | var sum: T = 0; for i in 0..<N { let d = a[i * ia] - b[i * ib]; sum += d * d }; c.pointee = sum
dotpr2 a b c *>d *>e n | vDSP_dotpr#(a, ia, c, ic, d, n); vDSP_dotpr#(b, ib, c, ic, e, n)
normalize a c:UnsafeMutablePointer<T>? ic:vDSP_Stride *>m *>s n | vDSP_meanv#(a, ia, m, n); let mean = m.pointee; s.pointee = (total(a, ia, n) { ($0 - mean) * ($0 - mean) } / T(n)).squareRoot(); if let c { for i in 0..<N { c[i * ic] = (a[i * ia] - mean) / s.pointee } }
vclipc a *b *c >d n low:UnsafeMutablePointer<vDSP_Length> high:UnsafeMutablePointer<vDSP_Length> | low.pointee = 0; high.pointee = 0; for i in 0..<N { let x = a[i * ia]; if x < b.pointee { low.pointee += 1 } else if x > c.pointee { high.pointee += 1 }; d[i * id] = min(max(x, b.pointee), c.pointee) }
nzcros a most:vDSP_Length last:UnsafeMutablePointer<vDSP_Length> count:UnsafeMutablePointer<vDSP_Length> n | last.pointee = 0; count.pointee = 0; for i in 1..<max(N, 1) where (a[i * ia].sign != a[(i - 1) * ia].sign) { count.pointee += 1; if count.pointee == most { last.pointee = UInt(i * ia); return } }
vswsum a >c n p:vDSP_Length | guard n > 0 else { return }; var sum = total(a, ia, p) { $0 }; c[0] = sum; for i in 1..<max(N, 1) { sum += a[(i + Int(p) - 1) * ia] - a[(i - 1) * ia]; c[i * ic] = sum }
vswmax a >c n p:vDSP_Length | for i in 0..<N { var best = -T.infinity; for j in 0..<Int(p) { best = max(best, a[(i + j) * ia]) }; c[i * ic] = best }
vrsum a *s >c n | var sum: T = 0; for i in 0..<N { if i > 0 { sum += a[i * ia] }; c[i * ic] = sum * s.pointee } | The first element counts for nothing, as in Apple's.
vtrapz a *s >c n | var sum: T = 0; for i in 0..<N { if i > 0 { sum += (a[(i - 1) * ia] + a[i * ia]) * s.pointee / 2 }; c[i * ic] = sum }
vsimps a *s >c n | for i in 0..<N { c[i * ic] = i == 0 ? 0 : i == 1 ? (a[0] + a[ia]) * s.pointee / 2 : c[(i - 2) * ic] + (a[(i - 2) * ia] + 4 * a[(i - 1) * ia] + a[i * ia]) * s.pointee / 3 }
vpoly a b >c n p:vDSP_Length | for i in 0..<N { let x = b[i * ib]; var sum: T = 0; for j in 0...Int(p) { sum = sum * x + a[j * ia] }; c[i * ic] = sum } | The highest power comes first.
vlint a:UnsafePointer<T> b >c n m:vDSP_Length | for i in 0..<N { let x = b[i * ib], at = Int(x), rest = x - T(at); c[i * ic] = rest == 0 ? a[at] : a[at] + rest * (a[at + 1] - a[at]) }
vqint a:UnsafePointer<T> b >c n m:vDSP_Length | for i in 0..<N { let x = b[i * ib], at = max(Int(x), 1), r = x - T(at); c[i * ic] = (a[at - 1] * (r * r - r) + a[at] * (2 - 2 * r * r) + a[at + 1] * (r * r + r)) / 2 }
vtabi a *s1 *s2 c:UnsafePointer<T> m:vDSP_Length >d n | for i in 0..<N { let p = a[i * ia] * s1.pointee + s2.pointee; if p < 0 { d[i * id] = c[0] } else if p >= T(m - 1) { d[i * id] = c[Int(m) - 1] } else { let at = Int(p); d[i * id] = c[at] + (p - T(at)) * (c[at + 1] - c[at]) } }
vgathr a:UnsafePointer<T> b:UnsafePointer<vDSP_Length> ib:vDSP_Stride >c n | for i in 0..<N { c[i * ic] = a[Int(b[i * ib]) - 1] } | Indices start at one.
vindex a:UnsafePointer<T> b >c n | for i in 0..<N { c[i * ic] = a[Int(b[i * ib])] }
vcmprs a b >c n | var to = 0; for i in 0..<N where b[i * ib] != 0 { c[to * ic] = a[i * ia]; to += 1 }
vrvrs >c n | for i in 0..<N / 2 { let x = c[i * ic]; c[i * ic] = c[(N - 1 - i) * ic]; c[(N - 1 - i) * ic] = x }
vsort >c:- n order:Int32 | var all = UnsafeMutableBufferPointer(start: c, count: N); if order >= 0 { all.sort() } else { all.sort(by: >) }
vsorti c:UnsafePointer<T> i:UnsafeMutablePointer<vDSP_Length> temporary:UnsafeMutablePointer<vDSP_Length>? n order:Int32 | var all = UnsafeMutableBufferPointer(start: i, count: N); if order >= 0 { all.sort { c[Int($0)] < c[Int($1)] } } else { all.sort { c[Int($0)] > c[Int($1)] } }
vgenp a b >c n m:vDSP_Length | var at = 0; for i in 0..<N { let x = T(i); while at < Int(m), b[at * ib] < x { at += 1 }; if at == 0 { c[i * ic] = a[0] } else if at == Int(m) { c[i * ic] = a[(at - 1) * ia] } else { let from = b[(at - 1) * ib], to = b[at * ib]; c[i * ic] = a[(at - 1) * ia] + (x - from) / (to - from) * (a[at * ia] - a[(at - 1) * ia]) } }
vrampmul a start:UnsafeMutablePointer<T> *step >c n | for i in 0..<N { c[i * ic] = a[i * ia] * (start.pointee + T(i) * step.pointee) }; start.pointee += T(n) * step.pointee
vrampmuladd a start:UnsafeMutablePointer<T> *step >c n | for i in 0..<N { c[i * ic] += a[i * ia] * (start.pointee + T(i) * step.pointee) }; start.pointee += T(n) * step.pointee
vrampmul2 a:UnsafePointer<T> b:UnsafePointer<T> ia:vDSP_Stride start:UnsafeMutablePointer<T> *step c:UnsafeMutablePointer<T> d:UnsafeMutablePointer<T> ic:vDSP_Stride n | for i in 0..<N { let by = start.pointee + T(i) * step.pointee; c[i * ic] = a[i * ia] * by; d[i * ic] = b[i * ia] * by }; start.pointee += T(n) * step.pointee
vrampmuladd2 a:UnsafePointer<T> b:UnsafePointer<T> ia:vDSP_Stride start:UnsafeMutablePointer<T> *step c:UnsafeMutablePointer<T> d:UnsafeMutablePointer<T> ic:vDSP_Stride n | for i in 0..<N { let by = start.pointee + T(i) * step.pointee; c[i * ic] += a[i * ia] * by; d[i * ic] += b[i * ia] * by }; start.pointee += T(n) * step.pointee
vdbcon a *zero >c n kind:UInt32 | for i in 0..<N { c[i * ic] = log10(a[i * ia] / zero.pointee) * (kind == 0 ? 10 : 20) } | Decibels. `kind` is 0 for power and 1 for amplitude.
vpolar a >c n | for i in 0..<N { let x = a[i * ia], y = a[i * ia + 1]; c[i * ic] = (x * x + y * y).squareRoot(); c[i * ic + 1] = atan2(y, x) } | Pairs of numbers, from x and y to length and angle.
vrect a >c n | for i in 0..<N { let r = a[i * ia], angle = a[i * ia + 1]; c[i * ic] = r * cos(angle); c[i * ic + 1] = r * sin(angle) }
mtrans a >c m:vDSP_Length n | let M = Int(m); var out = [T](repeating: 0, count: M * N); for y in 0..<M { for x in 0..<N { out[y * N + x] = a[(x * M + y) * ia] } }; for i in out.indices { c[i * ic] = out[i] } | `m` rows and `n` columns in the result.
mmul a b >c m:vDSP_Length n p:vDSP_Length | let M = Int(m), P = Int(p); for y in 0..<M { for x in 0..<N { var sum: T = 0; for k in 0..<P { sum += a[(y * P + k) * ia] * b[(k * N + x) * ib] }; c[(y * N + x) * ic] = sum } }
mmov a:UnsafePointer<T> c:UnsafeMutablePointer<T> m:vDSP_Length n ta:vDSP_Length tc:vDSP_Length | for y in 0..<N { for x in 0..<Int(m) { c[y * Int(tc) + x] = a[y * Int(ta) + x] } }
conv a f:UnsafePointer<T> jf:vDSP_Stride >c n p:vDSP_Length | for i in 0..<N { var sum: T = 0; for j in 0..<Int(p) { sum += a[(i + j) * ia] * f[j * jf] }; c[i * ic] = sum } | Correlates. With the last element of the filter and a stride of -1, it convolves.
desamp a:UnsafePointer<T> factor:vDSP_Stride f:UnsafePointer<T> c:UnsafeMutablePointer<T> n p:vDSP_Length | for i in 0..<N { var sum: T = 0; for j in 0..<Int(p) { sum += a[i * factor + j] * f[j] }; c[i] = sum }
deq22 a b:UnsafePointer<T> >c n | for i in stride(from: 2, to: N + 2, by: 1) { c[i * ic] = a[i * ia] * b[0] + a[(i - 1) * ia] * b[1] + a[(i - 2) * ia] * b[2] - c[(i - 1) * ic] * b[3] - c[(i - 2) * ic] * b[4] }
imgfir a:UnsafePointer<T> nr:vDSP_Length nc:vDSP_Length f:UnsafePointer<T> c:UnsafeMutablePointer<T> p:vDSP_Length q:vDSP_Length | filter(a, Int(nr), Int(nc), f, c, Int(p), Int(q))
f3x3 a:UnsafePointer<T> nr:vDSP_Length nc:vDSP_Length f:UnsafePointer<T> c:UnsafeMutablePointer<T> | filter(a, Int(nr), Int(nc), f, c, 3, 3)
f5x5 a:UnsafePointer<T> nr:vDSP_Length nc:vDSP_Length f:UnsafePointer<T> c:UnsafeMutablePointer<T> | filter(a, Int(nr), Int(nc), f, c, 5, 5)
hann_window c:UnsafeMutablePointer<T> n flag:Int32 | let by = Double(flag & 2 != 0 ? 0.8165 : 0.5); for i in 0..<(flag & 1 != 0 ? (N + 1) / 2 : N) { c[i] = T(by * (1 - cos(2 * Double.pi * Double(i) / Double(N)))) }
hamm_window c:UnsafeMutablePointer<T> n flag:Int32 | for i in 0..<(flag & 1 != 0 ? (N + 1) / 2 : N) { c[i] = T(0.54 - 0.46 * cos(2 * Double.pi * Double(i) / Double(N))) }
blkman_window c:UnsafeMutablePointer<T> n flag:Int32 | for i in 0..<(flag & 1 != 0 ? (N + 1) / 2 : N) { let x = 2 * Double.pi * Double(i) / Double(N); c[i] = T(0.42 - 0.5 * cos(x) + 0.08 * cos(2 * x)) }
ctoz c:UnsafePointer<DSP#Complex> ic:vDSP_Stride ~z n | c.withMemoryRebound(to: T.self, capacity: 2) { c in for i in 0..<N { let x = c[i * ic], y = c[i * ic + 1]; z.pointee.realp[i * iz] = x; z.pointee.imagp[i * iz] = y } } | The stride of the pairs counts single numbers, so it is 2 for pairs that follow each other.
ztoc ~z c:UnsafeMutablePointer<DSP#Complex> ic:vDSP_Stride n | c.withMemoryRebound(to: T.self, capacity: 2) { c in for i in 0..<N { let x = z.pointee.realp[i * iz], y = z.pointee.imagp[i * iz]; c[i * ic] = x; c[i * ic + 1] = y } }
zdotpr ~a ~b c:UnsafePointer<DSP#SplitComplex> n | let (x, y) = dot(a, ia, b, ib, n, 1); c.pointee.realp.pointee = x; c.pointee.imagp.pointee = y
zidotpr ~a ~b c:UnsafePointer<DSP#SplitComplex> n | let (x, y) = dot(a, ia, b, ib, n, -1); c.pointee.realp.pointee = x; c.pointee.imagp.pointee = y
zrdotpr ~a b c:UnsafePointer<DSP#SplitComplex> n | vDSP_dotpr#(a.pointee.realp, ia, b, ib, c.pointee.realp, n); vDSP_dotpr#(a.pointee.imagp, ia, b, ib, c.pointee.imagp, n)
zaspec a:UnsafePointer<DSP#SplitComplex> c:UnsafeMutablePointer<T> n | for i in 0..<N { c[i] += a.pointee.realp[i] * a.pointee.realp[i] + a.pointee.imagp[i] * a.pointee.imagp[i] }
zcspec a:UnsafePointer<DSP#SplitComplex> b:UnsafePointer<DSP#SplitComplex> c:UnsafePointer<DSP#SplitComplex> n | let (a, b, c) = (a.pointee, b.pointee, c.pointee); for i in 0..<N { c.realp[i] += a.realp[i] * b.realp[i] + a.imagp[i] * b.imagp[i]; c.imagp[i] += a.realp[i] * b.imagp[i] - a.imagp[i] * b.realp[i] }
zcoher a:UnsafePointer<T> b:UnsafePointer<T> c:UnsafePointer<DSP#SplitComplex> d:UnsafeMutablePointer<T> n | for i in 0..<N { let x = c.pointee.realp[i], y = c.pointee.imagp[i]; d[i] = (x * x + y * y) / (a[i] * b[i]) }
ztrans a:UnsafePointer<T> b:UnsafePointer<DSP#SplitComplex> c:UnsafePointer<DSP#SplitComplex> n | for i in 0..<N { c.pointee.realp[i] = b.pointee.realp[i] / a[i]; c.pointee.imagp[i] = b.pointee.imagp[i] / a[i] }
zmmul ~a ~b ~c m:vDSP_Length n p:vDSP_Length | let M = Int(m), P = Int(p), (a, b, c) = (a.pointee, b.pointee, c.pointee); for y in 0..<M { for x in 0..<N { var re: T = 0, im: T = 0; for k in 0..<P { let i = (y * P + k) * ia, j = (k * N + x) * ib; re += a.realp[i] * b.realp[j] - a.imagp[i] * b.imagp[j]; im += a.realp[i] * b.imagp[j] + a.imagp[i] * b.realp[j] }; c.realp[(y * N + x) * ic] = re; c.imagp[(y * N + x) * ic] = im } }
zconv ~a ~f ~c n p:vDSP_Length | let (a, f, c) = (a.pointee, f.pointee, c.pointee); for i in 0..<N { var re: T = 0, im: T = 0; for j in 0..<Int(p) { let k = (i + j) * ia, l = j * `if`; re += a.realp[k] * f.realp[l] - a.imagp[k] * f.imagp[l]; im += a.realp[k] * f.imagp[l] + a.imagp[k] * f.realp[l] }; c.realp[i * ic] = re; c.imagp[i * ic] = im }
'''
# Complex, element by element: Ar and Ai are the parts of this element of a.
Z = r'''
zvadd ~a ~b ~c n | Cr = Ar + Br; Ci = Ai + Bi
zvsub ~a ~b ~c n | Cr = Ar - Br; Ci = Ai - Bi
zvcmul ~a ~b ~c n | let x = Ar * Br + Ai * Bi, y = Ar * Bi - Ai * Br; Cr = x; Ci = y | The conjugate of the first times the second.
zvmul ~a ~b ~c n conjugate:Int32 | let s = T(conjugate), x = Ar * Br - s * Ai * Bi, y = Ar * Bi + s * Ai * Br; Cr = x; Ci = y | With -1, the first is conjugated.
zvdiv ~b ~a ~c n | let d = Br * Br + Bi * Bi, x = (Ar * Br + Ai * Bi) / d, y = (Ai * Br - Ar * Bi) / d; Cr = x; Ci = y | The second divided by the first.
zvma ~a ~b ~c ~d n | let x = Ar * Br - Ai * Bi + Cr, y = Ar * Bi + Ai * Br + Ci; Dr = x; Di = y
zvcma ~a ~b ~c ~d n | let x = Ar * Br + Ai * Bi + Cr, y = Ar * Bi - Ai * Br + Ci; Dr = x; Di = y
zvsma ~a ~*b ~c ~d n | let x = Ar * Br - Ai * Bi + Cr, y = Ar * Bi + Ai * Br + Ci; Dr = x; Di = y
zvzsml ~a ~*b ~c n | let x = Ar * Br - Ai * Bi, y = Ar * Bi + Ai * Br; Cr = x; Ci = y
zvconj ~a ~c n | Cr = Ar; Ci = -Ai
zvneg ~a ~c n | Cr = -Ar; Ci = -Ai
zvmov ~a ~c n | Cr = Ar; Ci = Ai
zvfill ~*a ~c n | Cr = Ar; Ci = Ai
zvabs ~a >c n | C = (Ar * Ar + Ai * Ai).squareRoot()
zvmags ~a >c n | C = Ar * Ar + Ai * Ai
zvmgsa ~a b >c n | C = Ar * Ar + Ai * Ai + B
zvphas ~a >c n | C = atan2(Ai, Ar)
zrvadd ~a b ~c n | Cr = Ar + B; Ci = Ai
zrvsub ~a b ~c n | Cr = Ar - B; Ci = Ai
zrvmul ~a b ~c n | let k = B; Cr = Ar * k; Ci = Ai * k
zrvdiv ~a b ~c n | let k = B; Cr = Ar / k; Ci = Ai / k
'''
def lines(text): return [[p.strip() for p in l.split(' | ')] for l in text.strip().split('\n')]
def kind(t, s):  # for one precision
    D = 'D' if t == 'Double' else ''; s = s.replace('DSP#', 'DSPDouble' if D else 'DSP')
    s = re.sub(r'(vDSP_\w+)#', lambda m: m[1] + D, s); return re.sub(r'\bT\b', t, s)
def stride(v): return '`if`' if v == 'f' else 'i' + v
def params(spec):
    out, vectors, zs = [], [], []
    for p in spec:
        if p == 'n': out.append('_ n: vDSP_Length')
        elif ':-' in p: out.append(f'_ {p[1]}: UnsafeMutablePointer<T>')
        elif ':' in p: n, ty = p.split(':'); out.append(f'_ {n}: {ty}')
        elif p[:2] == '*>': out.append(f'_ {p[2:]}: UnsafeMutablePointer<T>')
        elif p[0] == '*': out.append(f'_ {p[1:]}: UnsafePointer<T>'); vectors.append((p[1:], None))
        elif p[0] == '>': out.append(f'_ {p[1:]}: UnsafeMutablePointer<T>, _ i{p[1:]}: vDSP_Stride'); vectors.append((p[1:], stride(p[1:])))
        elif p[:2] == '~*': out.append(f'_ {p[2:]}: UnsafePointer<DSP#SplitComplex>'); zs.append((p[2:], None))
        elif p[0] == '~': out.append(f'_ {p[1:]}: UnsafePointer<DSP#SplitComplex>, _ {stride(p[1:])}: vDSP_Stride'); zs.append((p[1:], stride(p[1:])))
        else: out.append(f'_ {p}: UnsafePointer<T>, _ i{p}: vDSP_Stride'); vectors.append((p, stride(p)))
    return ', '.join(out), vectors, zs
def body(b, vectors, zs):
    before = []
    for v, s in vectors:
        if s is None: before.append(f'let {v}0 = {v}.pointee')
    for v, s in zs:
        before.append(f'let {v}r = {v}.pointee.realp, {v}m = {v}.pointee.imagp' if s else f'let {v}r = {v}.pointee.realp.pointee, {v}m = {v}.pointee.imagp.pointee')
    def loop(one):
        x = b
        for v, s in vectors: x = re.sub(rf'\b{v.upper()}\b', f'{v}0' if s is None else f'{v}[i]' if one else f'{v}[i * {s}]', x)
        for v, s in zs:
            at = '' if s is None else '[i]' if one else f'[i * {s}]'
            x = re.sub(rf'\b{v.upper()}r\b', f'{v}r{at}', x); x = re.sub(rf'\b{v.upper()}i\b', f'{v}m{at}', x)
        return f'for i in 0..<Int(n) {{ {x} }}'
    st = [s for _, s in vectors + zs if s]
    # Vectors without gaps have a loop of their own, which the compiler turns into vector instructions.
    return '; '.join(before + [f"if {' && '.join(s + ' == 1' for s in st)} {{ {loop(True)} }} else {{ {loop(False)} }}"])

out = ['// Written by scripts/vdsp.py: vDSP on pointers. The functions keep Apple\'s argument order.', 'import Foundation\n']
for t in ('Float', 'Double'):
    D = 'D' if t == 'Double' else ''; out.append(f'// MARK: {t}')
    for text, simple in ((V, True), (Z, True), (F, False)):
        for l in lines(text):
            name, *spec = l[0].split(); ps, vs, zs = params(spec)
            if len(l) > 2: out.append('/// ' + l[2])
            code = body(l[1], vs, zs) if simple else l[1]
            if not simple and re.search(r'\bN\b', code): code = 'let N = Int(n); ' + code
            out.append(kind(t, f'public func vDSP_{name}{D}({ps}) {{ {code} }}'))
    for bits, signed in ((8, 1), (16, 1), (32, 1), (8, 0), (16, 0), (32, 0)):
        u = '' if signed else 'u'; I = f"{'' if signed else 'U'}Int{bits}"
        out.append(f'public func vDSP_vflt{u}{bits}{D}(_ a: UnsafePointer<{I}>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<{t}>, _ ic: vDSP_Stride, _ n: vDSP_Length) {{ for i in 0..<Int(n) {{ c[i * ic] = {t}(a[i * ia]) }} }}')
        out.append(f'public func vDSP_vfix{u}{bits}{D}(_ a: UnsafePointer<{t}>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<{I}>, _ ic: vDSP_Stride, _ n: vDSP_Length) {{ for i in 0..<Int(n) {{ c[i * ic] = whole(a[i * ia].rounded(.towardZero)) }} }}')
        out.append(f'public func vDSP_vfixr{u}{bits}{D}(_ a: UnsafePointer<{t}>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<{I}>, _ ic: vDSP_Stride, _ n: vDSP_Length) {{ for i in 0..<Int(n) {{ c[i * ic] = whole(a[i * ia].rounded(.toNearestOrEven)) }} }}')
out.append('''// MARK: Whole numbers and both precisions
public func vDSP_vdpsp(_ a: UnsafePointer<Double>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Float(a[i * ia]) } }
public func vDSP_vspdp(_ a: UnsafePointer<Float>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = Double(a[i * ia]) } }
public func vDSP_vaddi(_ a: UnsafePointer<Int32>, _ ia: vDSP_Stride, _ b: UnsafePointer<Int32>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] &+ b[i * ib] } }
/// The second vector divided by the first.
public func vDSP_vdivi(_ b: UnsafePointer<Int32>, _ ib: vDSP_Stride, _ a: UnsafePointer<Int32>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] / b[i * ib] } }
public func vDSP_vsaddi(_ a: UnsafePointer<Int32>, _ ia: vDSP_Stride, _ b: UnsafePointer<Int32>, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] &+ b.pointee } }
public func vDSP_vsdivi(_ a: UnsafePointer<Int32>, _ ia: vDSP_Stride, _ b: UnsafePointer<Int32>, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a[i * ia] / b.pointee } }
public func vDSP_vabsi(_ a: UnsafePointer<Int32>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = abs(a[i * ia]) } }
public func vDSP_vfilli(_ a: UnsafePointer<Int32>, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = a.pointee } }
public func vDSP_veqvi(_ a: UnsafePointer<Int32>, _ ia: vDSP_Stride, _ b: UnsafePointer<Int32>, _ ib: vDSP_Stride, _ c: UnsafeMutablePointer<Int32>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for i in 0..<Int(n) { c[i * ic] = ~(a[i * ia] ^ b[i * ib]) } }''')
open('Sources/Accelerate/Vectors.swift', 'w').write('\n'.join(out) + '\n')

# vDSP on arrays. Parameters: name:label or name for no label, with a type after a slash where it is one number.
O = r'''
add a b | a + b
subtract a b | a - b
multiply a b | a * b
divide a b | a / b
add x/T b | x + b
multiply x/T b | x * b
divide a x/T | a / x
divide x/T b | x / b
add addition:a+b by | -
multiply addition:(a,b) c | (a + b) * c
multiply addition:(a,b) x/T | (a + b) * x
multiply subtraction:(a,b) c | (a - b) * c
multiply subtraction:(a,b) x/T | (a - b) * x
multiply addition:(a,b) addition:(c,d) | (a + b) * (c + d)
multiply addition:(a,b) subtraction:(c,d) | (a + b) * (c - d)
multiply subtraction:(a,b) subtraction:(c,d) | (a - b) * (c - d)
add multiplication:(a,b) c | a * b + c
add multiplication:(a,b) x/T | a * b + x
add multiplication:(a,x/T) c | a * x + c
add multiplication:(a,x/T) y/T | a * x + y
add multiplication:(a,b) multiplication:(c,d) | a * b + c * d
add multiplication:(a,x/T) multiplication:(b,y/T) | a * x + b * y
subtract multiplication:(a,b) c | a * b - c
subtract multiplication:(a,x/T) c | a * x - c
subtract multiplication:(a,b) multiplication:(c,d) | a * b - c * d
absolute a | abs(a)
negativeAbsolute a | -abs(a)
negative a | -a
square a | a * a
signedSquare a | a * abs(a)
trunc a | a - a.rounded(.towardZero)
hypot a b | (a * a + b * b).squareRoot()
hypot x0:a x1:b y0:c y1:d | ((a - b) * (a - b) + (c - d) * (c - d)).squareRoot()
maximum a b | max(a, b)
minimum a b | min(a, b)
clip a to:bounds/ClosedRange<T> | min(max(a, bounds.lowerBound), bounds.upperBound)
invertedClip a to:bounds/ClosedRange<T> | a <= bounds.lowerBound || a >= bounds.upperBound ? a : (a < 0 ? bounds.lowerBound : bounds.upperBound)
threshold a to:low/T with:rule/ThresholdRule<T> | a >= low ? (rule.constant ?? a) : rule.constant.map { -$0 } ?? (rule.clamps ? low : 0)
limit a limit:bound/T withOutputConstant:x/T | a >= bound ? x : -x
linearInterpolate a b using:x/T | a + x * (b - a)
taperedMerge a b | n < 2 ? a : a + T(i) * (b - a) / T(n - 1)
powerToDecibels a zeroReference:zero/T | 10 * log10(a / zero)
amplitudeToDecibels a zeroReference:zero/T | 20 * log10(a / zero)
'''
def overlay(where, name, spec, expr, t):
    vecs, labels, gens = [], [], []
    def one(p):
        if '/' in p: n, ty = p.split('/'); return n, ty
        vecs.append(p); return p, p.upper()
    for p in spec:
        label, _, v = p.partition(':'); 
        if not v: label, v = '_', p
        if v[0] == '(':
            two = [one(q) for q in v[1:-1].split(',')]; key = f'p{len(labels)}'
            labels.append((label, key, f"({two[0][0]}: {two[0][1]}, {two[1][0]}: {two[1][1]})", [(q[0], f'{key}.{q[0]}') for q in two]))
        else:
            n, ty = one(v); labels.append((label, n, ty, []))
    ps = ', '.join(f'{l} {n}: {ty}' if l != n else f'{n}: {ty}' for l, n, ty, _ in labels)
    undo = [f'let {a} = {b}' for *_, two in labels for a, b in two]
    g = ', '.join(f'{v.upper()}: AccelerateBuffer' for v in vecs); w = ', '.join(f'{v.upper()}.Element == {t}' for v in vecs)
    code = expr
    for v in vecs: code = re.sub(rf'\b{v}\b(?!\w)', f'{v}[i]', code)
    code = re.sub(r'\bT\b', t, code); opens = ''.join(f'{v}.withUnsafeBufferPointer {{ {v} in ' for v in vecs)
    first = vecs[0]; call = ', '.join(('' if l == '_' else l + ': ') + n for l, n, _, _ in labels)
    big = [f'precondition({first}.count == {v}.count)' for v in vecs[1:]]; pre = '; '.join(undo + big + [f'let n = {first}.count'])
    ps = re.sub(r'\bT\b', t, ps)
    return [f'  public static func {name}<{g}, Result: AccelerateMutableBuffer>({ps}, result: inout Result) where {w}, Result.Element == {t} {{ {pre}; precondition(result.count == n); {opens}result.withUnsafeMutableBufferPointer {{ r in for i in 0..<n {{ r[i] = {code} }} }} {"}" * len(vecs)} }}',
            f'  public static func {name}<{g}>({ps}) -> [{t}] where {w} {{ var result = [{t}](repeating: 0, count: {undo and [b for *_, two in labels for a, b in two if a == first] and [b for *_, two in labels for a, b in two if a == first][0] or first}.count); {name}({call}, result: &result); return result }}']
out = ["// Written by scripts/vdsp.py: vDSP and vForce on arrays, one element at a time. The rest is in Arrays.swift.", 'import Foundation\n', 'extension vDSP {']
for t in ('Float', 'Double'):
    for e, x in lines(O):
        if x == '-': continue
        name, *spec = e.split(); out += overlay('vDSP', name, spec, x, t)
out.append('}\n\nextension vForce {')
U = {'ceil': 'a.rounded(.up)', 'floor': 'a.rounded(.down)', 'trunc': 'a.rounded(.towardZero)', 'nearestInteger': 'a.rounded(.toNearestOrEven)', 'rsqrt': '1 / a.squareRoot()', 'reciprocal': '1 / a', 'sqrt': 'a.squareRoot()',
     'sinPi': 'sinpi(a)', 'cosPi': 'cospi(a)', 'tanPi': 'sinpi(a) / cospi(a)'}
for f in 'exp expm1 exp2 log log1p log2 log10 logb sin cos tan sinh cosh tanh asin acos atan asinh acosh atanh'.split(): U[f] = f'Foundation.{f}(a)'
B = {'copysign': ('magnitudes:a signs:b', 'Foundation.copysign(a, b)'), 'pow': ('bases:a exponents:b', 'Foundation.pow(a, b)'), 'atan2': ('x:a y:b', 'Foundation.atan2(b, a)'),
     'truncatingRemainder': ('dividends:a divisors:b', 'a.truncatingRemainder(dividingBy: b)'), 'remainder': ('dividends:a divisors:b', 'a.remainder(dividingBy: b)')}
for t in ('Float', 'Double'):
    for f, x in U.items(): out += overlay('vForce', f, ['a'], x, t)
    for f, (s, x) in B.items(): out += overlay('vForce', f, s.split(), x, t)
out.append('}')
open('Sources/Accelerate/Buffers.swift', 'w').write('\n'.join(out) + '\n')

out = ['// Written by scripts/vdsp.py: vForce on pointers.', 'import Foundation\n']
C = {'ceil': 'ceil', 'floor': 'floor', 'int': 'trunc', 'nint': 'nearestInteger', 'rsqrt': 'rsqrt', 'rec': 'reciprocal', 'sqrt': 'sqrt', 'sinpi': 'sinPi', 'cospi': 'cosPi', 'tanpi': 'tanPi'}
for f in 'exp expm1 exp2 log log1p log2 log10 logb sin cos tan sinh cosh tanh asin acos atan asinh acosh atanh'.split(): C[f] = f
C = {k: U[v] for k, v in C.items()}; C['fabs'] = 'abs(a)'; C['cbrt'] = 'Foundation.cbrt(a)'
two = {'atan2': 'Foundation.atan2(y, x)', 'pow': 'Foundation.pow(x, y)', 'div': 'y / x', 'fmod': 'y.truncatingRemainder(dividingBy: x)', 'remainder': 'y.remainder(dividingBy: x)', 'copysign': 'Foundation.copysign(y, x)', 'nextafter': 'y == x ? x : y < x ? y.nextUp : y.nextDown'}
for t, s in (('Float', 'f'), ('Double', '')):
    for f, x in C.items(): out.append(f'public func vv{f}{s}(_ y: UnsafeMutablePointer<{t}>, _ x: UnsafePointer<{t}>, _ n: UnsafePointer<Int32>) {{ for i in 0..<Int(n.pointee) {{ let a = x[i]; y[i] = {x} }} }}')
    for f, x in two.items(): out.append(f'public func vv{f}{s}(_ z: UnsafeMutablePointer<{t}>, _ y: UnsafePointer<{t}>, _ x: UnsafePointer<{t}>, _ n: UnsafePointer<Int32>) {{ for i in 0..<Int(n.pointee) {{ let y = y[i], x = x[i]; z[i] = {x} }} }}')
    out.append(f'/// Every element of `x` to the power of one number.\npublic func vvpows{s}(_ z: UnsafeMutablePointer<{t}>, _ y: UnsafePointer<{t}>, _ x: UnsafePointer<{t}>, _ n: UnsafePointer<Int32>) {{ let y = y.pointee; for i in 0..<Int(n.pointee) {{ z[i] = Foundation.pow(x[i], y) }} }}')
    out.append(f'public func vvsincos{s}(_ z: UnsafeMutablePointer<{t}>, _ y: UnsafeMutablePointer<{t}>, _ x: UnsafePointer<{t}>, _ n: UnsafePointer<Int32>) {{ for i in 0..<Int(n.pointee) {{ let a = x[i]; z[i] = sin(a); y[i] = cos(a) }} }}')
for t in ('Float', 'Double'):
    out.append(f'''/// Exact at multiples of a half.
func sinpi(_ x: {t}) -> {t} {{ let r = x.remainder(dividingBy: 2); if r == r.rounded() {{ return 0 }}; if abs(r) == 0.5 {{ return r > 0 ? 1 : -1 }}; return sin(r * .pi) }}
func cospi(_ x: {t}) -> {t} {{ let r = abs(x.remainder(dividingBy: 2)); if r == 0.5 || r == 1.5 {{ return 0 }}; return cos(r * .pi) }}''')
open('Sources/Accelerate/Force.swift', 'w').write('\n'.join(out) + '\n')

# Transforms and filters
T2 = r'''// MARK: T
public struct DSP#Complex: Sendable { public var real: T, imag: T; public init() { real = 0; imag = 0 }; public init(real: T, imag: T) { self.real = real; self.imag = imag } }
public struct DSP#SplitComplex { public var realp: UnsafeMutablePointer<T>, imagp: UnsafeMutablePointer<T>; public init(realp: UnsafeMutablePointer<T>, imagp: UnsafeMutablePointer<T>) { self.realp = realp; self.imagp = imagp } }
public func vDSP_create_fftsetup#(_ log2n: vDSP_Length, _ radix: FFTRadix) -> FFTSetup#? { log2n < 31 ? Setup<T>(most: Int(log2n)).id : nil }
public func vDSP_destroy_fftsetup#(_ setup: FFTSetup#?) { Setup<T>.end(setup) }
public func vDSP_fft_zop#(_ s: FFTSetup#, _ a: UnsafePointer<DSP#SplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) {
  Setup<T>.of(s).plan(1 << Int(log2n)).run(a.pointee.realp, a.pointee.imagp, ia, c.pointee.realp, c.pointee.imagp, ic, back: way < 0)
}
public func vDSP_fft_zip#(_ s: FFTSetup#, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zop#(s, c, ic, c, ic, log2n, way) }
public func vDSP_fft_zopt#(_ s: FFTSetup#, _ a: UnsafePointer<DSP#SplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ temporary: UnsafePointer<DSP#SplitComplex>, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zop#(s, a, ia, c, ic, log2n, way) }
public func vDSP_fft_zipt#(_ s: FFTSetup#, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ temporary: UnsafePointer<DSP#SplitComplex>, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zop#(s, c, ic, c, ic, log2n, way) }
/// Real numbers, the even ones in `realp` and the odd ones in `imagp`. The result is twice the mathematical one, with the last frequency in the first imaginary part.
public func vDSP_fft_zrop#(_ s: FFTSetup#, _ a: UnsafePointer<DSP#SplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) {
  guard log2n > 0 else { return }; real(Setup<T>.of(s).plan(1 << (Int(log2n) - 1)), a.pointee.realp, a.pointee.imagp, ia, c.pointee.realp, c.pointee.imagp, ic, back: way < 0)
}
public func vDSP_fft_zrip#(_ s: FFTSetup#, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zrop#(s, c, ic, c, ic, log2n, way) }
public func vDSP_fft_zropt#(_ s: FFTSetup#, _ a: UnsafePointer<DSP#SplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ temporary: UnsafePointer<DSP#SplitComplex>, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zrop#(s, a, ia, c, ic, log2n, way) }
public func vDSP_fft_zript#(_ s: FFTSetup#, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ temporary: UnsafePointer<DSP#SplitComplex>, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zrop#(s, c, ic, c, ic, log2n, way) }
/// Several signals; `ima` and `imc` lead from one to the next.
public func vDSP_fftm_zop#(_ s: FFTSetup#, _ a: UnsafePointer<DSP#SplitComplex>, _ ia: vDSP_Stride, _ ima: vDSP_Stride, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ imc: vDSP_Stride, _ log2n: vDSP_Length, _ m: vDSP_Length, _ way: FFTDirection) {
  for i in 0..<Int(m) { var x = DSP#SplitComplex(realp: a.pointee.realp + i * ima, imagp: a.pointee.imagp + i * ima), y = DSP#SplitComplex(realp: c.pointee.realp + i * imc, imagp: c.pointee.imagp + i * imc); vDSP_fft_zop#(s, &x, ia, &y, ic, log2n, way) }
}
public func vDSP_fftm_zip#(_ s: FFTSetup#, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ imc: vDSP_Stride, _ log2n: vDSP_Length, _ m: vDSP_Length, _ way: FFTDirection) { vDSP_fftm_zop#(s, c, ic, imc, c, ic, imc, log2n, m, way) }
public func vDSP_fftm_zrop#(_ s: FFTSetup#, _ a: UnsafePointer<DSP#SplitComplex>, _ ia: vDSP_Stride, _ ima: vDSP_Stride, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ imc: vDSP_Stride, _ log2n: vDSP_Length, _ m: vDSP_Length, _ way: FFTDirection) {
  for i in 0..<Int(m) { var x = DSP#SplitComplex(realp: a.pointee.realp + i * ima, imagp: a.pointee.imagp + i * ima), y = DSP#SplitComplex(realp: c.pointee.realp + i * imc, imagp: c.pointee.imagp + i * imc); vDSP_fft_zrop#(s, &x, ia, &y, ic, log2n, way) }
}
public func vDSP_fftm_zrip#(_ s: FFTSetup#, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ imc: vDSP_Stride, _ log2n: vDSP_Length, _ m: vDSP_Length, _ way: FFTDirection) { vDSP_fftm_zrop#(s, c, ic, imc, c, ic, imc, log2n, m, way) }
/// Rows of 2 to the power of `log0` columns. A row stride of 0 means that rows follow each other.
public func vDSP_fft2d_zop#(_ s: FFTSetup#, _ a: UnsafePointer<DSP#SplitComplex>, _ ia0: vDSP_Stride, _ ia1: vDSP_Stride, _ c: UnsafePointer<DSP#SplitComplex>, _ ic0: vDSP_Stride, _ ic1: vDSP_Stride, _ log0: vDSP_Length, _ log1: vDSP_Length, _ way: FFTDirection) {
  let across = 1 << Int(log0), down = 1 << Int(log1), rowA = ia1 == 0 ? across * ia0 : ia1, rowC = ic1 == 0 ? across * ic0 : ic1
  vDSP_fftm_zop#(s, a, ia0, rowA, c, ic0, rowC, log0, vDSP_Length(down), way); vDSP_fftm_zip#(s, c, rowC, ic0, log1, vDSP_Length(across), way)
}
public func vDSP_fft2d_zip#(_ s: FFTSetup#, _ c: UnsafePointer<DSP#SplitComplex>, _ ic0: vDSP_Stride, _ ic1: vDSP_Stride, _ log0: vDSP_Length, _ log1: vDSP_Length, _ way: FFTDirection) { vDSP_fft2d_zop#(s, c, ic0, ic1, c, ic0, ic1, log0, log1, way) }
/// Real numbers. The first column holds two real columns, each packed as first and last frequency, then pairs of real and imaginary parts.
public func vDSP_fft2d_zrop#(_ s: FFTSetup#, _ a: UnsafePointer<DSP#SplitComplex>, _ ia0: vDSP_Stride, _ ia1: vDSP_Stride, _ c: UnsafePointer<DSP#SplitComplex>, _ ic0: vDSP_Stride, _ ic1: vDSP_Stride, _ log0: vDSP_Length, _ log1: vDSP_Length, _ way: FFTDirection) {
  let across = 1 << (Int(log0) - 1), down = 1 << Int(log1), rowA = ia1 == 0 ? across * ia0 : ia1, rowC = ic1 == 0 ? across * ic0 : ic1
  func columns() {
    var rest = DSP#SplitComplex(realp: c.pointee.realp + ic0, imagp: c.pointee.imagp + ic0); vDSP_fftm_zip#(s, &rest, rowC, ic0, log1, vDSP_Length(across - 1), way)
    guard log1 > 0 else { return }
    for one in [c.pointee.realp, c.pointee.imagp] {
      var pair = DSP#SplitComplex(realp: one, imagp: one + rowC); vDSP_fft_zrip#(s, &pair, 2 * rowC, log1, way)
      if way > 0 { for i in 0..<down { one[i * rowC] /= 2 } }
    }
  }
  if way > 0 { vDSP_fftm_zrop#(s, a, ia0, rowA, c, ic0, rowC, log0, vDSP_Length(down), way); columns() }
  else { for y in 0..<down { for x in 0..<across { c.pointee.realp[y * rowC + x * ic0] = a.pointee.realp[y * rowA + x * ia0]; c.pointee.imagp[y * rowC + x * ic0] = a.pointee.imagp[y * rowA + x * ia0] } }; columns(); vDSP_fftm_zrip#(s, c, ic0, rowC, log0, vDSP_Length(down), way) }
}
public func vDSP_fft2d_zrip#(_ s: FFTSetup#, _ c: UnsafePointer<DSP#SplitComplex>, _ ic0: vDSP_Stride, _ ic1: vDSP_Stride, _ log0: vDSP_Length, _ log1: vDSP_Length, _ way: FFTDirection) { vDSP_fft2d_zrop#(s, c, ic0, ic1, c, ic0, ic1, log0, log1, way) }
/// 3 and 5 times a power of two
public func vDSP_fft3_zop#(_ s: FFTSetup#, _ a: UnsafePointer<DSP#SplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) { Setup<T>.of(s).plan(3 << Int(log2n)).run(a.pointee.realp, a.pointee.imagp, ia, c.pointee.realp, c.pointee.imagp, ic, back: way < 0) }
public func vDSP_fft5_zop#(_ s: FFTSetup#, _ a: UnsafePointer<DSP#SplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSP#SplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) { Setup<T>.of(s).plan(5 << Int(log2n)).run(a.pointee.realp, a.pointee.imagp, ia, c.pointee.realp, c.pointee.imagp, ic, back: way < 0) }

public func vDSP_DFT_zop_CreateSetup#(_ previous: vDSP_DFT_Setup#?, _ length: vDSP_Length, _ way: vDSP_DFT_Direction) -> vDSP_DFT_Setup#? { dftLength(length, 8) ? Setup<T>(length: Int(length), .complex, back: way == .INVERSE).id : nil }
/// `length` counts the real numbers; every array has half as many.
public func vDSP_DFT_zrop_CreateSetup#(_ previous: vDSP_DFT_Setup#?, _ length: vDSP_Length, _ way: vDSP_DFT_Direction) -> vDSP_DFT_Setup#? { dftLength(length, 16) ? Setup<T>(length: Int(length) / 2, .real, back: way == .INVERSE).id : nil }
public func vDSP_DFT_DestroySetup#(_ setup: vDSP_DFT_Setup#?) { Setup<T>.end(setup) }
public func vDSP_DFT_Execute#(_ s: vDSP_DFT_Setup#, _ ir: UnsafePointer<T>, _ ii: UnsafePointer<T>, _ or: UnsafeMutablePointer<T>, _ oi: UnsafeMutablePointer<T>) {
  let s = Setup<T>.of(s); if s.kind == .real { real(s.plan(s.length), ir, ii, 1, or, oi, 1, back: s.back) } else { s.plan(s.length).run(ir, ii, 1, or, oi, 1, back: s.back) }
}
public func vDSP_DFT_Interleaved_CreateSetup#(_ previous: vDSP_DFT_Interleaved_Setup#?, _ length: vDSP_Length, _ way: vDSP_DFT_Direction, _ kind: vDSP_DFT_RealtoComplex) -> vDSP_DFT_Interleaved_Setup#? { dftLength(length, 4) ? Setup<T>(length: Int(length), kind == .interleaved_RealtoComplex ? .real : .complex, back: way == .INVERSE).id : nil }
public func vDSP_DFT_Interleaved_DestroySetup#(_ setup: vDSP_DFT_Interleaved_Setup#?) { Setup<T>.end(setup) }
public func vDSP_DFT_Interleaved_Execute#(_ s: vDSP_DFT_Interleaved_Setup#, _ a: UnsafePointer<DSP#Complex>, _ c: UnsafeMutablePointer<DSP#Complex>) {
  let s = Setup<T>.of(s), n = 2 * s.length
  a.withMemoryRebound(to: T.self, capacity: n) { a in c.withMemoryRebound(to: T.self, capacity: n) { c in if s.kind == .real { real(s.plan(s.length), a, a + 1, 2, c, c + 1, 2, back: s.back) } else { s.plan(s.length).run(a, a + 1, 2, c, c + 1, 2, back: s.back) } } }
}
'''
FLOATS = r'''public func vDSP_DCT_CreateSetup(_ previous: vDSP_DFT_Setup?, _ length: vDSP_Length, _ type: vDSP_DCT_Type) -> vDSP_DFT_Setup? { dftLength(length, 16) ? Setup<Float>(length: Int(length), type == .II ? .cosine2 : type == .III ? .cosine3 : .cosine4, back: false).id : nil }
public func vDSP_DCT_Execute(_ s: vDSP_DFT_Setup, _ a: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>) { cosine(Setup<Float>.of(s), a, c) }
'''
BI = r'''// MARK: T
/// Five numbers for each section: b0, b1, b2, a1 and a2.
public func vDSP_biquad_CreateSetup#(_ coefficients: UnsafePointer<Double>, _ sections: vDSP_Length) -> vDSP_biquad_Setup#? { sections == 0 ? nil : Biquad<T>(coefficients, sections: Int(sections), channels: 1).id }
public func vDSP_biquad_DestroySetup#(_ setup: vDSP_biquad_Setup#?) { Biquad<T>.end(setup) }
/// `delay` holds the last two inputs, then the last two outputs of each section.
public func vDSP_biquad#(_ s: vDSP_biquad_Setup#, _ delay: UnsafeMutablePointer<T>, _ x: UnsafePointer<T>, _ ix: vDSP_Stride, _ y: UnsafeMutablePointer<T>, _ iy: vDSP_Stride, _ n: vDSP_Length) { Biquad<T>.of(s).run(0, delay, x, ix, y, iy, Int(n)) }
/// Several channels, each with coefficients of its own: section by section, and channel by channel in each. The setup keeps the state.
public func vDSP_biquadm_CreateSetup#(_ coefficients: UnsafePointer<Double>, _ sections: vDSP_Length, _ channels: vDSP_Length) -> vDSP_biquadm_Setup#? { sections == 0 || channels == 0 ? nil : Biquad<T>(coefficients, sections: Int(sections), channels: Int(channels)).id }
public func vDSP_biquadm_DestroySetup#(_ setup: vDSP_biquadm_Setup#?) { Biquad<T>.end(setup) }
public func vDSP_biquadm_ResetState#(_ s: vDSP_biquadm_Setup#) { let s = Biquad<T>.of(s); for i in s.state.indices { s.state[i] = 0 } }
public func vDSP_biquadm_CopyState#(_ to: vDSP_biquadm_Setup#, _ from: UnsafePointer<OpaquePointer>) { Biquad<T>.of(to).state = Biquad<T>.of(from.pointee).state }
public func vDSP_biquadm#(_ s: vDSP_biquadm_Setup#, _ x: UnsafeMutablePointer<UnsafePointer<T>>, _ ix: vDSP_Stride, _ y: UnsafeMutablePointer<UnsafeMutablePointer<T>>, _ iy: vDSP_Stride, _ n: vDSP_Length) {
  let s = Biquad<T>.of(s), each = 2 * s.sections + 2; s.state.withUnsafeMutableBufferPointer { state in for i in 0..<s.channels { s.run(i, state.baseAddress! + i * each, x[i], ix, y[i], iy, Int(n)) } }
}
'''
def both(text): return '\n'.join(kind(t, re.sub(r'(FFTSetup|vDSP_biquadm?_Setup|vDSP_DFT_(?:Interleaved_)?Setup)#', lambda m: m[1] + ('D' if t == 'Double' else ''), text)) for t in ('Float', 'Double'))
open('Sources/Accelerate/Transforms.swift', 'w').write('// Written by scripts/vdsp.py: Fourier transforms and biquad filters on pointers. Transform.swift and Biquad.swift do the work.\nimport Foundation\n\n' + both(T2) + FLOATS + '\n' + both(BI))

# The rest of vDSP on arrays
A2 = r'''extension vDSP {
  public static func sum<A: AccelerateBuffer>(_ a: A) -> T where A.Element == T { one(a) { vDSP_sve#($0, 1, $1, $2) } }
  public static func sumOfSquares<A: AccelerateBuffer>(_ a: A) -> T where A.Element == T { one(a) { vDSP_svesq#($0, 1, $1, $2) } }
  public static func sumOfMagnitudes<A: AccelerateBuffer>(_ a: A) -> T where A.Element == T { one(a) { vDSP_svemg#($0, 1, $1, $2) } }
  public static func sumAndSumOfSquares<A: AccelerateBuffer>(_ a: A) -> (elementsSum: T, squaresSum: T) where A.Element == T { (sum(a), sumOfSquares(a)) }
  public static func mean<A: AccelerateBuffer>(_ a: A) -> T where A.Element == T { one(a) { vDSP_meanv#($0, 1, $1, $2) } }
  public static func meanSquare<A: AccelerateBuffer>(_ a: A) -> T where A.Element == T { one(a) { vDSP_measqv#($0, 1, $1, $2) } }
  public static func meanMagnitude<A: AccelerateBuffer>(_ a: A) -> T where A.Element == T { one(a) { vDSP_meamgv#($0, 1, $1, $2) } }
  public static func rootMeanSquare<A: AccelerateBuffer>(_ a: A) -> T where A.Element == T { one(a) { vDSP_rmsqv#($0, 1, $1, $2) } }
  public static func maximum<A: AccelerateBuffer>(_ a: A) -> T where A.Element == T { one(a) { vDSP_maxv#($0, 1, $1, $2) } }
  public static func minimum<A: AccelerateBuffer>(_ a: A) -> T where A.Element == T { one(a) { vDSP_minv#($0, 1, $1, $2) } }
  public static func maximumMagnitude<A: AccelerateBuffer>(_ a: A) -> T where A.Element == T { one(a) { vDSP_maxmgv#($0, 1, $1, $2) } }
  public static func indexOfMaximum<A: AccelerateBuffer>(_ a: A) -> (UInt, T) where A.Element == T { found(a) { vDSP_maxvi#($0, 1, $1, $2, $3) } }
  public static func indexOfMinimum<A: AccelerateBuffer>(_ a: A) -> (UInt, T) where A.Element == T { found(a) { vDSP_minvi#($0, 1, $1, $2, $3) } }
  public static func indexOfMaximumMagnitude<A: AccelerateBuffer>(_ a: A) -> (UInt, T) where A.Element == T { found(a) { vDSP_maxmgvi#($0, 1, $1, $2, $3) } }
  public static func countZeroCrossings<A: AccelerateBuffer>(_ a: A) -> UInt where A.Element == T { a.withUnsafeBufferPointer { var at: UInt = 0, many: UInt = 0; vDSP_nzcros#($0.baseAddress!, 1, UInt($0.count), &at, &many, UInt($0.count)); return many } }
  public static func dot<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, _ b: B) -> T where A.Element == T, B.Element == T { precondition(a.count == b.count); return a.withUnsafeBufferPointer { a in b.withUnsafeBufferPointer { b in var x: T = 0; for i in 0..<a.count { x += a[i] * b[i] }; return x } } }
  public static func distanceSquared<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, _ b: B) -> T where A.Element == T, B.Element == T { precondition(a.count == b.count); return a.withUnsafeBufferPointer { a in b.withUnsafeBufferPointer { b in var x: T = 0; for i in 0..<a.count { let d = a[i] - b[i]; x += d * d }; return x } } }
  public static func standardDeviation<A: AccelerateBuffer>(_ a: A) -> T where A.Element == T { a.withUnsafeBufferPointer { var mean: T = 0, one: T = 0; vDSP_normalize#($0.baseAddress!, 1, nil, 1, &mean, &one, UInt($0.count)); return one } }
  public static func normalize<A: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, result: inout R) where A.Element == T, R.Element == T { into(a, &result) { var mean: T = 0, one: T = 0; vDSP_normalize#($0, 1, $1, 1, &mean, &one, $2) } }
  public static func normalize<A: AccelerateBuffer>(_ a: A) -> [T] where A.Element == T { var r = [T](repeating: 0, count: a.count); normalize(a, result: &r); return r }
  public static func addSubtract<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer, S: AccelerateMutableBuffer>(_ a: A, _ b: B, addResult: inout R, subtractResult: inout S) where A.Element == T, B.Element == T, R.Element == T, S.Element == T { add(a, b, result: &addResult); subtract(a, b, result: &subtractResult) }
  public static func fill<R: AccelerateMutableBuffer>(_ r: inout R, with x: T) where R.Element == T { r.withUnsafeMutableBufferPointer { for i in $0.indices { $0[i] = x } } }
  public static func clear<R: AccelerateMutableBuffer>(_ r: inout R) where R.Element == T { fill(&r, with: 0) }
  public static func reverse<R: AccelerateMutableBuffer>(_ r: inout R) where R.Element == T { r.withUnsafeMutableBufferPointer { $0.reverse() } }
  public static func sort<R: AccelerateMutableBuffer>(_ r: inout R, sortOrder: SortOrder) where R.Element == T { r.withUnsafeMutableBufferPointer { if sortOrder == .ascending { $0.sort() } else { $0.sort(by: >) } } }
  public static func swapElements<R: AccelerateMutableBuffer, S: AccelerateMutableBuffer>(_ a: inout R, _ b: inout S) where R.Element == T, S.Element == T { a.withUnsafeMutableBufferPointer { a in b.withUnsafeMutableBufferPointer { b in for i in a.indices { let x = a[i]; a[i] = b[i]; b[i] = x } } } }
  public static func ramp(withInitialValue start: T, increment: T, count: Int) -> [T] { (0..<count).map { start + T($0) * increment } }
  public static func ramp(in range: ClosedRange<T>, count: Int) -> [T] { ramp(from: range.lowerBound, through: range.upperBound, count: count) }
  public static func ramp(from start: T, through end: T, count: Int) -> [T] { var r = [T](repeating: 0, count: count); formRamp(from: start, through: end, result: &r); return r }
  public static func ramp<A: AccelerateBuffer>(withInitialValue start: inout T, multiplyingBy a: A, increment: T) -> [T] where A.Element == T { var r = [T](repeating: 0, count: a.count); formRamp(withInitialValue: &start, multiplyingBy: a, increment: increment, result: &r); return r }
  public static func formRamp<R: AccelerateMutableBuffer>(withInitialValue start: T, increment: T, result: inout R) where R.Element == T { result.withUnsafeMutableBufferPointer { for i in $0.indices { $0[i] = start + T(i) * increment } } }
  public static func formRamp<R: AccelerateMutableBuffer>(in range: ClosedRange<T>, result: inout R) where R.Element == T { formRamp(from: range.lowerBound, through: range.upperBound, result: &result) }
  public static func formRamp<R: AccelerateMutableBuffer>(from start: T, through end: T, result: inout R) where R.Element == T { formRamp(withInitialValue: start, increment: result.count < 2 ? 0 : (end - start) / T(result.count - 1), result: &result) }
  public static func formRamp<A: AccelerateBuffer, R: AccelerateMutableBuffer>(withInitialValue start: inout T, multiplyingBy a: A, increment: T, result: inout R) where A.Element == T, R.Element == T { withUnsafeMutablePointer(to: &start) { start in into(a, &result) { var step = increment; vDSP_vrampmul#($0, 1, start, &step, $1, 1, $2) } } }
  public static func stereoRamp<A: AccelerateBuffer, B: AccelerateBuffer>(withInitialValue start: inout T, multiplyingBy a: A, _ b: B, increment: T) -> (firstOutput: [T], secondOutput: [T]) where A.Element == T, B.Element == T { let first = start, x = ramp(withInitialValue: &start, multiplyingBy: a, increment: increment); start = first; return (x, ramp(withInitialValue: &start, multiplyingBy: b, increment: increment)) }
  public static func formStereoRamp<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer, S: AccelerateMutableBuffer>(withInitialValue start: inout T, multiplyingBy a: A, _ b: B, increment: T, results r: inout R, _ s: inout S) where A.Element == T, B.Element == T, R.Element == T, S.Element == T { let first = start; formRamp(withInitialValue: &start, multiplyingBy: a, increment: increment, result: &r); start = first; formRamp(withInitialValue: &start, multiplyingBy: b, increment: increment, result: &s) }
  public static func window(ofType: T.Type, usingSequence sequence: WindowSequence, count: Int, isHalfWindow: Bool) -> [T] { var r = [T](repeating: 0, count: isHalfWindow ? (count + 1) / 2 : count); shape(&r, sequence, count, isHalfWindow); return r }
  public static func formWindow<R: AccelerateMutableBuffer>(usingSequence sequence: WindowSequence, result: inout R, isHalfWindow: Bool) where R.Element == T { shape(&result, sequence, result.count, isHalfWindow) }
  private static func shape<R: AccelerateMutableBuffer>(_ r: inout R, _ sequence: WindowSequence, _ count: Int, _ half: Bool) where R.Element == T {
    r.withUnsafeMutableBufferPointer { let to = $0.baseAddress!, n = UInt(count), flag: Int32 = half ? 1 : 0; switch sequence { case .hanningNormalized: vDSP_hann_window#(to, n, flag | 2); case .hanningDenormalized: vDSP_hann_window#(to, n, flag); case .hamming: vDSP_hamm_window#(to, n, flag); case .blackman: vDSP_blkman_window#(to, n, flag) } }
  }
  public static func integrate<A: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, using rule: IntegrationRule, stepSize: T = 1, result: inout R) where A.Element == T, R.Element == T { into(a, &result) { var step = stepSize; switch rule { case .runningSum: vDSP_vrsum#($0, 1, &step, $1, 1, $2); case .simpson: vDSP_vsimps#($0, 1, &step, $1, 1, $2); case .trapezoidal: vDSP_vtrapz#($0, 1, &step, $1, 1, $2) } } }
  public static func integrate<A: AccelerateBuffer>(_ a: A, using rule: IntegrationRule, stepSize: T = 1) -> [T] where A.Element == T { var r = [T](repeating: 0, count: a.count); integrate(a, using: rule, stepSize: stepSize, result: &r); return r }
  public static func slidingWindowSum<A: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, usingWindowLength length: Int, result: inout R) where A.Element == T, R.Element == T { precondition(result.count == a.count - length + 1); into(a, &result) { vDSP_vswsum#($0, 1, $1, 1, $2, UInt(length)) } }
  public static func slidingWindowSum<A: AccelerateBuffer>(_ a: A, usingWindowLength length: Int) -> [T] where A.Element == T { var r = [T](repeating: 0, count: a.count - length + 1); slidingWindowSum(a, usingWindowLength: length, result: &r); return r }
  public static func evaluatePolynomial<B: AccelerateBuffer, R: AccelerateMutableBuffer>(usingCoefficients c: [T], withVariables b: B, result: inout R) where B.Element == T, R.Element == T { into(b, &result) { vDSP_vpoly#(c, 1, $0, 1, $1, 1, $2, UInt(c.count - 1)) } }
  public static func evaluatePolynomial<B: AccelerateBuffer>(usingCoefficients c: [T], withVariables b: B) -> [T] where B.Element == T { var r = [T](repeating: 0, count: b.count); evaluatePolynomial(usingCoefficients: c, withVariables: b, result: &r); return r }
  public static func correlate<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, withKernel f: B, result: inout R) where A.Element == T, B.Element == T, R.Element == T { precondition(a.count >= f.count + result.count - 1); f.withUnsafeBufferPointer { f in into(a, &result) { vDSP_conv#($0, 1, f.baseAddress!, 1, $1, 1, $2, UInt(f.count)) } } }
  public static func correlate<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, withKernel f: B) -> [T] where A.Element == T, B.Element == T { var r = [T](repeating: 0, count: a.count - f.count + 1); correlate(a, withKernel: f, result: &r); return r }
  public static func convolve<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, withKernel f: B, result: inout R) where A.Element == T, B.Element == T, R.Element == T { precondition(a.count >= f.count + result.count - 1); f.withUnsafeBufferPointer { f in into(a, &result) { vDSP_conv#($0, 1, f.baseAddress! + f.count - 1, -1, $1, 1, $2, UInt(f.count)) } } }
  public static func convolve<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, withKernel f: B) -> [T] where A.Element == T, B.Element == T { var r = [T](repeating: 0, count: a.count - f.count + 1); convolve(a, withKernel: f, result: &r); return r }
  public static func convolve<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, rowCount: Int, columnCount: Int, withKernel f: B, kernelRowCount: Int, kernelColumnCount: Int, result: inout R) where A.Element == T, B.Element == T, R.Element == T { precondition(a.count == rowCount * columnCount && result.count == a.count && f.count == kernelRowCount * kernelColumnCount); f.withUnsafeBufferPointer { f in into(a, &result) { filter($0, rowCount, columnCount, f.baseAddress!, UnsafeMutablePointer($1), kernelRowCount, kernelColumnCount); _ = $2 } } }
  public static func convolve<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, rowCount: Int, columnCount: Int, withKernel f: B, kernelRowCount: Int, kernelColumnCount: Int) -> [T] where A.Element == T, B.Element == T { var r = [T](repeating: 0, count: a.count); convolve(a, rowCount: rowCount, columnCount: columnCount, withKernel: f, kernelRowCount: kernelRowCount, kernelColumnCount: kernelColumnCount, result: &r); return r }
  public static func convolve<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, rowCount: Int, columnCount: Int, with3x3Kernel f: B, result: inout R) where A.Element == T, B.Element == T, R.Element == T { convolve(a, rowCount: rowCount, columnCount: columnCount, withKernel: f, kernelRowCount: 3, kernelColumnCount: 3, result: &result) }
  public static func convolve<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, rowCount: Int, columnCount: Int, with3x3Kernel f: B) -> [T] where A.Element == T, B.Element == T { convolve(a, rowCount: rowCount, columnCount: columnCount, withKernel: f, kernelRowCount: 3, kernelColumnCount: 3) }
  public static func convolve<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, rowCount: Int, columnCount: Int, with5x5Kernel f: B, result: inout R) where A.Element == T, B.Element == T, R.Element == T { convolve(a, rowCount: rowCount, columnCount: columnCount, withKernel: f, kernelRowCount: 5, kernelColumnCount: 5, result: &result) }
  public static func convolve<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, rowCount: Int, columnCount: Int, with5x5Kernel f: B) -> [T] where A.Element == T, B.Element == T { convolve(a, rowCount: rowCount, columnCount: columnCount, withKernel: f, kernelRowCount: 5, kernelColumnCount: 5) }
  public static func downsample<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, decimationFactor: Int, filter f: B, result: inout R) where A.Element == T, B.Element == T, R.Element == T { f.withUnsafeBufferPointer { f in into(a, &result) { vDSP_desamp#($0, decimationFactor, f.baseAddress!, $1, $2, UInt(f.count)) } } }
  public static func downsample<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, decimationFactor: Int, filter f: B) -> [T] where A.Element == T, B.Element == T { var r = [T](repeating: 0, count: (a.count - f.count) / decimationFactor + 1); downsample(a, decimationFactor: decimationFactor, filter: f, result: &r); return r }
  public static func twoPoleTwoZeroFilter<A: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, coefficients c: (T, T, T, T, T), result: inout R) where A.Element == T, R.Element == T { into(a, &result) { vDSP_deq22#($0, 1, [c.0, c.1, c.2, c.3, c.4], $1, 1, $2 - 2) } }
  public static func twoPoleTwoZeroFilter<A: AccelerateBuffer>(_ a: A, coefficients c: (T, T, T, T, T)) -> [T] where A.Element == T { var r = [T](repeating: 0, count: a.count); twoPoleTwoZeroFilter(a, coefficients: c, result: &r); return r }
  public static func linearInterpolate<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer>(elementsOf a: A, using b: B, result: inout R) where A.Element == T, B.Element == T, R.Element == T { a.withUnsafeBufferPointer { a in into(b, &result) { vDSP_vlint#(a.baseAddress!, $0, 1, $1, 1, $2, UInt(a.count)) } } }
  public static func linearInterpolate<A: AccelerateBuffer, B: AccelerateBuffer>(elementsOf a: A, using b: B) -> [T] where A.Element == T, B.Element == T { var r = [T](repeating: 0, count: b.count); linearInterpolate(elementsOf: a, using: b, result: &r); return r }
  public static func linearInterpolate<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer>(lookupTable a: A, withOffsets b: B, scale: T, baseOffset: T, result: inout R) where A.Element == T, B.Element == T, R.Element == T { a.withUnsafeBufferPointer { a in into(b, &result) { var scale = scale, base = baseOffset; vDSP_vtabi#($0, 1, &scale, &base, a.baseAddress!, UInt(a.count), $1, 1, $2) } } }
  public static func linearInterpolate<A: AccelerateBuffer, B: AccelerateBuffer>(lookupTable a: A, withOffsets b: B, scale: T, baseOffset: T) -> [T] where A.Element == T, B.Element == T { var r = [T](repeating: 0, count: b.count); linearInterpolate(lookupTable: a, withOffsets: b, scale: scale, baseOffset: baseOffset, result: &r); return r }
  public static func linearInterpolate<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer>(values a: A, atIndices b: B, result: inout R) where A.Element == T, B.Element == T, R.Element == T { precondition(a.count == b.count); b.withUnsafeBufferPointer { b in into(a, &result) { vDSP_vgenp#($0, 1, b.baseAddress!, 1, $1, 1, $2, UInt(b.count)) } } }
  public static func linearInterpolate<A: AccelerateBuffer, B: AccelerateBuffer>(values a: A, atIndices b: B) -> [T] where A.Element == T, B.Element == T { b.withUnsafeBufferPointer { b in var r = [T](repeating: 0, count: Int(b.last ?? -1) + 1); linearInterpolate(values: a, atIndices: b, result: &r); return r } }
  /// Indices start at one, as in Apple's.
  public static func gather<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, indices b: B, result: inout R) where A.Element == T, B.Element == UInt, R.Element == T { a.withUnsafeBufferPointer { a in b.withUnsafeBufferPointer { b in result.withUnsafeMutableBufferPointer { vDSP_vgathr#(a.baseAddress!, b.baseAddress!, 1, $0.baseAddress!, 1, UInt($0.count)) } } } }
  public static func gather<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, indices b: B) -> [T] where A.Element == T, B.Element == UInt { var r = [T](repeating: 0, count: b.count); gather(a, indices: b, result: &r); return r }
  public static func compress<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, gatingVector b: B, result: inout R) where A.Element == T, B.Element == T, R.Element == T { a.withUnsafeBufferPointer { a in b.withUnsafeBufferPointer { b in result.withUnsafeMutableBufferPointer { vDSP_vcmprs#(a.baseAddress!, 1, b.baseAddress!, 1, $0.baseAddress!, 1, UInt(a.count)) } } } }
  public static func compress<A: AccelerateBuffer, B: AccelerateBuffer>(_ a: A, gatingVector b: B, nonZeroGatingCount: Int?) -> [T] where A.Element == T, B.Element == T { a.withUnsafeBufferPointer { a in b.withUnsafeBufferPointer { b in zip(a, b).filter { $0.1 != 0 }.map(\.0) } } }
  public static func rectangularToPolar<A: AccelerateBuffer>(_ a: A) -> [T] where A.Element == T { var r = [T](repeating: 0, count: a.count); convert(rectangularCoordinates: a, toPolarCoordinates: &r); return r }
  public static func polarToRectangular<A: AccelerateBuffer>(_ a: A) -> [T] where A.Element == T { var r = [T](repeating: 0, count: a.count); convert(polarCoordinates: a, toRectangularCoordinates: &r); return r }
  public static func convert<A: AccelerateBuffer, R: AccelerateMutableBuffer>(rectangularCoordinates a: A, toPolarCoordinates r: inout R) where A.Element == T, R.Element == T { into(a, &r) { vDSP_vpolar#($0, 2, $1, 2, $2 / 2) } }
  public static func convert<A: AccelerateBuffer, R: AccelerateMutableBuffer>(polarCoordinates a: A, toRectangularCoordinates r: inout R) where A.Element == T, R.Element == T { into(a, &r) { vDSP_vrect#($0, 2, $1, 2, $2 / 2) } }
  public static func convert<A: AccelerateBuffer, R: AccelerateMutableBuffer>(power a: A, toDecibels r: inout R, zeroReference: T) where A.Element == T, R.Element == T { powerToDecibels(a, zeroReference: zeroReference, result: &r) }
  public static func convert<A: AccelerateBuffer, R: AccelerateMutableBuffer>(amplitude a: A, toDecibels r: inout R, zeroReference: T) where A.Element == T, R.Element == T { amplitudeToDecibels(a, zeroReference: zeroReference, result: &r) }
  public static func convert(interleavedComplexVector a: [DSP#Complex], toSplitComplexVector z: inout DSP#SplitComplex) { vDSP_ctoz#(a, 2, &z, 1, UInt(a.count)) }
  public static func convert(splitComplexVector z: DSP#SplitComplex, toInterleavedComplexVector r: inout [DSP#Complex]) { var z = z; vDSP_ztoc#(&z, 1, &r, 2, UInt(r.count)) }
  // Split complex vectors
  public static func absolute<R: AccelerateMutableBuffer>(_ z: DSP#SplitComplex, result: inout R) where R.Element == T { var z = z; result.withUnsafeMutableBufferPointer { vDSP_zvabs#(&z, 1, $0.baseAddress!, 1, UInt($0.count)) } }
  public static func squareMagnitudes<R: AccelerateMutableBuffer>(_ z: DSP#SplitComplex, result: inout R) where R.Element == T { var z = z; result.withUnsafeMutableBufferPointer { vDSP_zvmags#(&z, 1, $0.baseAddress!, 1, UInt($0.count)) } }
  public static func phase<R: AccelerateMutableBuffer>(_ z: DSP#SplitComplex, result: inout R) where R.Element == T { var z = z; result.withUnsafeMutableBufferPointer { vDSP_zvphas#(&z, 1, $0.baseAddress!, 1, UInt($0.count)) } }
  public static func copy(_ z: DSP#SplitComplex, to r: inout DSP#SplitComplex, count: Int) { var z = z; vDSP_zvmov#(&z, 1, &r, 1, UInt(count)) }
  public static func conjugate(_ z: DSP#SplitComplex, count: Int, result r: inout DSP#SplitComplex) { var z = z; vDSP_zvconj#(&z, 1, &r, 1, UInt(count)) }
  public static func add(_ a: DSP#SplitComplex, to b: DSP#SplitComplex, count: Int, result r: inout DSP#SplitComplex) { var a = a, b = b; vDSP_zvadd#(&a, 1, &b, 1, &r, 1, UInt(count)) }
  public static func subtract(_ a: DSP#SplitComplex, from b: DSP#SplitComplex, count: Int, result r: inout DSP#SplitComplex) { var a = a, b = b; vDSP_zvsub#(&b, 1, &a, 1, &r, 1, UInt(count)) }
  public static func divide(_ a: DSP#SplitComplex, by b: DSP#SplitComplex, count: Int, result r: inout DSP#SplitComplex) { var a = a, b = b; vDSP_zvdiv#(&b, 1, &a, 1, &r, 1, UInt(count)) }
  public static func multiply(_ a: DSP#SplitComplex, by b: DSP#SplitComplex, count: Int, useConjugate: Bool, result r: inout DSP#SplitComplex) { var a = a, b = b; vDSP_zvmul#(&a, 1, &b, 1, &r, 1, UInt(count), useConjugate ? -1 : 1) }
  public static func multiply<B: AccelerateBuffer>(_ a: DSP#SplitComplex, by b: B, result r: inout DSP#SplitComplex) where B.Element == T { var a = a; b.withUnsafeBufferPointer { vDSP_zrvmul#(&a, 1, $0.baseAddress!, 1, &r, 1, UInt($0.count)) } }
  public static func divide<B: AccelerateBuffer>(_ a: DSP#SplitComplex, by b: B, result r: inout DSP#SplitComplex) where B.Element == T { var a = a; b.withUnsafeBufferPointer { vDSP_zrvdiv#(&a, 1, $0.baseAddress!, 1, &r, 1, UInt($0.count)) } }
  // Whole numbers
  public static func convertElements<A: AccelerateBuffer, R: AccelerateMutableBuffer>(of a: A, to r: inout R) where A.Element: FixedWidthInteger, R.Element == T { a.withUnsafeBufferPointer { a in r.withUnsafeMutableBufferPointer { for i in a.indices { $0[i] = T(a[i]) } } } }
  public static func convertElements<A: AccelerateBuffer, R: AccelerateMutableBuffer>(of a: A, to r: inout R, rounding: RoundingMode) where A.Element == T, R.Element: FixedWidthInteger { a.withUnsafeBufferPointer { a in r.withUnsafeMutableBufferPointer { for i in a.indices { $0[i] = whole(a[i].rounded(rounding == .towardZero ? .towardZero : .toNearestOrEven)) } } } }
  public static func floatingPointToInteger<A: AccelerateBuffer, I: FixedWidthInteger>(_ a: A, integerType: I.Type, rounding: RoundingMode) -> [I] where A.Element == T { var r = [I](repeating: 0, count: a.count); convertElements(of: a, to: &r, rounding: rounding); return r }
  public static func integerToFloatingPoint<A: AccelerateBuffer>(_ a: A, floatingPointType: T.Type) -> [T] where A.Element: FixedWidthInteger { var r = [T](repeating: 0, count: a.count); convertElements(of: a, to: &r); return r }
  @_disfavoredOverload public static func trunc<A: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, fraction r: inout R) where A.Element == T, R.Element == T { into(a, &r) { vDSP_vfrac#($0, 1, $1, 1, $2) } }
}
extension DSP#SplitComplex: vDSP_FourierTransformable {
  public typealias Number = T
  public static func _setup(_ log2n: UInt, _ radix: Int32) -> OpaquePointer? { vDSP_create_fftsetup#(log2n, radix) }
  public static func _end(_ setup: OpaquePointer) { vDSP_destroy_fftsetup#(setup) }
  public static func _run(_ setup: OpaquePointer, _ a: Self, _ c: inout Self, _ log0: UInt, _ log1: UInt?, _ way: Int32) { var a = a; if let log1 { vDSP_fft2d_zrop#(setup, &a, 1, 0, &c, 1, 0, log0, log1, way) } else { vDSP_fft_zrop#(setup, &a, 1, &c, 1, log0, way) } }
}
extension T: vDSP_DiscreteFourierTransformable {
  public static func _setup(_ n: UInt, _ way: vDSP_DFT_Direction, _ kind: vDSP.DFTTransformType) throws -> OpaquePointer { guard let one = kind == .complexComplex ? vDSP_DFT_zop_CreateSetup#(nil, n, way) : vDSP_DFT_zrop_CreateSetup#(nil, n, way) else { throw vDSP.DFTError.invalidSplitComplexCount(count: Int(n), transformType: kind) }; return one }
  public static func _end(_ setup: OpaquePointer) { vDSP_DFT_DestroySetup#(setup) }
}
extension DSP#Complex: vDSP_DiscreteFourierTransformable {
  public static func _setup(_ n: UInt, _ way: vDSP_DFT_Direction, _ kind: vDSP.DFTTransformType) throws -> OpaquePointer { guard let one = vDSP_DFT_Interleaved_CreateSetup#(nil, n, way, kind == .complexComplex ? .interleaved_ComplextoComplex : .interleaved_RealtoComplex) else { throw vDSP.DFTError.invalidInterleavedCount(count: Int(n)) }; return one }
  public static func _end(_ setup: OpaquePointer) { vDSP_DFT_Interleaved_DestroySetup#(setup) }
}
extension vDSP.DiscreteFourierTransform where T == ELEMENT {
  public func transform<A: AccelerateBuffer, B: AccelerateBuffer>(real a: A, imaginary b: B) -> (real: [ELEMENT], imaginary: [ELEMENT]) where A.Element == ELEMENT, B.Element == ELEMENT { var x = [ELEMENT](repeating: 0, count: a.count), y = x; transform(inputReal: a, inputImaginary: b, outputReal: &x, outputImaginary: &y); return (x, y) }
  public func transform<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer, S: AccelerateMutableBuffer>(inputReal a: A, inputImaginary b: B, outputReal x: inout R, outputImaginary y: inout S) where A.Element == ELEMENT, B.Element == ELEMENT, R.Element == ELEMENT, S.Element == ELEMENT {
    a.withUnsafeBufferPointer { a in b.withUnsafeBufferPointer { b in x.withUnsafeMutableBufferPointer { x in y.withUnsafeMutableBufferPointer { vDSP_DFT_Execute#(setup, a.baseAddress!, b.baseAddress!, x.baseAddress!, $0.baseAddress!) } } } }
  }
}
extension vDSP.DiscreteFourierTransform where T == DSP#Complex {
  public func transform<A: AccelerateBuffer>(input a: A) -> [DSP#Complex] where A.Element == DSP#Complex { var r = [DSP#Complex](repeating: .init(), count: a.count); transform(input: a, output: &r); return r }
  public func transform<A: AccelerateBuffer, R: AccelerateMutableBuffer>(input a: A, output r: inout R) where A.Element == DSP#Complex, R.Element == DSP#Complex { a.withUnsafeBufferPointer { a in r.withUnsafeMutableBufferPointer { vDSP_DFT_Interleaved_Execute#(setup, a.baseAddress!, $0.baseAddress!) } } }
}
extension vDSP.DFT where T == ELEMENT {
  public func transform<A: AccelerateBuffer, B: AccelerateBuffer>(inputReal a: A, inputImaginary b: B) -> (real: [ELEMENT], imaginary: [ELEMENT]) where A.Element == ELEMENT, B.Element == ELEMENT { inner.transform(real: a, imaginary: b) }
  public func transform<A: AccelerateBuffer, B: AccelerateBuffer, R: AccelerateMutableBuffer, S: AccelerateMutableBuffer>(inputReal a: A, inputImaginary b: B, outputReal x: inout R, outputImaginary y: inout S) where A.Element == ELEMENT, B.Element == ELEMENT, R.Element == ELEMENT, S.Element == ELEMENT { inner.transform(inputReal: a, inputImaginary: b, outputReal: &x, outputImaginary: &y) }
}
extension T: vDSP_FloatingPointBiquadFilterable {}
extension vDSP.Biquad where T == ELEMENT {
  public mutating func apply<A: AccelerateBuffer>(input a: A) -> [ELEMENT] where A.Element == ELEMENT { var r = [ELEMENT](repeating: 0, count: a.count); apply(input: a, output: &r); return r }
  public mutating func apply<A: AccelerateBuffer, R: AccelerateMutableBuffer>(input a: A, output r: inout R) where A.Element == ELEMENT, R.Element == ELEMENT { a.withUnsafeBufferPointer { a in r.withUnsafeMutableBufferPointer { filter.all(a.baseAddress!, $0.baseAddress!, a.count) } } }
}
'''
def arrays(t):  # Inside extensions of generic classes, T is the class's own parameter.
    head, tail = A2.split('extension vDSP.DiscreteFourierTransform where T == ELEMENT', 1); x = kind(t, head)
    D = 'D' if t == 'Double' else ''; y = 'extension vDSP.DiscreteFourierTransform where T == ELEMENT' + tail
    return x + re.sub(r'(vDSP_\w+)#', lambda m: m[1] + D, y.replace('DSP#', 'DSPDouble' if D else 'DSP')).replace('extension T:', f'extension {t}:').replace('ELEMENT', t)
open('Sources/Accelerate/Operations.swift', 'w').write('// Written by scripts/vdsp.py: the rest of vDSP on arrays.\nimport Foundation\n\n' + '\n'.join(arrays(t) for t in ('Float', 'Double')))
