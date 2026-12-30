#!/usr/bin/env python3
"""Writes Sources/Accelerate/ComplexMatrices.swift: BLAS for complex numbers, and for packed and banded matrices of all four kinds. Blas.swift does the work.
Complex functions come twice: with raw pointers, as Swift sees them by default, and with OpaquePointer, as with ACCELERATE_NEW_LAPACK."""
import os
out = ["// Written by scripts/blas.py: BLAS for complex numbers and for packed and banded matrices. Blas.swift does the work.", "import Foundation", ""]
O, U, T, D, S = "_ order: CBLAS_ORDER", "_ uplo: CBLAS_UPLO", "_ trans: CBLAS_TRANSPOSE", "_ diag: CBLAS_DIAG", "_ side: CBLAS_SIDE"
def make(p):
    R = {"s": "Float", "d": "Double", "c": "Float", "z": "Double"}[p]; cx = p in "cz"; E = f"Pair<{R}>" if cx else R
    def fn(name, args, body, ret="", real=False):
        """args: a string of ints as `n:i`, scalars `alpha:k`, vectors and matrices `x:r` (read) or `y:w` (written), `alpha:f` a real number"""
        sig, sig2, call, pre = [], [], [], []
        for a in args:
            if a.startswith("_"): sig.append(a); sig2.append(a); call.append(a.split()[1][:-1]); continue
            n, k = a.split(":")
            if k == "i": s = s2 = f"_ {n}: Int32"; c = n
            elif k == "f": s = s2 = f"_ {n}: {R}"; c = n
            elif k == "fw": s = s2 = f"_ {n}: UnsafeMutablePointer<{R}>"; c = n
            elif not cx:
                s = s2 = f"_ {n}: " + {"k": R, "r": f"UnsafePointer<{R}>", "w": f"UnsafeMutablePointer<{R}>"}[k]; c = n
            else:
                s = f"_ {n}: " + ("UnsafeMutableRawPointer" if k == "w" else "UnsafeRawPointer"); s2 = f"_ {n}: OpaquePointer" + ("" if k == "k" else "?")
                c = f"Unsafe{'Mutable' if k == 'w' else ''}RawPointer({n}{'' if k == 'k' else '!'})"
                pre.append(f"let {n} = {n}.assumingMemoryBound(to: {E}.self)" + (".pointee" if k == "k" else ""))
            sig.append(s); sig2.append(s2); call.append(c)
        r = f" -> {ret}" if ret else ""
        out.append(f"public func cblas_{name}({', '.join(sig)}){r} {{ {'; '.join(pre + [('return ' if ret else '') + body])} }}")
        if sig2 != sig: out.append(f"public func cblas_{name}({', '.join(sig2)}){r} {{ cblas_{name}({', '.join(call)}) }}")
    if cx:
        q = {"c": "s", "z": "d"}[p]; h = {"c": "sc", "z": "dz"}[p]
        fn(p+"copy", ["n:i","x:r","ix:i","y:w","iy:i"], "each(n, x, ix, y, iy) { _, x in x }")
        fn(p+"swap", ["n:i","x:w","ix:i","y:w","iy:i"], "both(n, x, ix, y, iy) { ($1, $0) }")
        fn(p+"axpy", ["n:i","k:k","x:r","ix:i","y:w","iy:i"], "each(n, x, ix, y, iy) { y, x in y + k * x }")
        fn(p+"scal", ["n:i","k:k","x:w","ix:i"], "alone(n, x, ix) { k * $0 }")
        fn(p+q+"scal", ["n:i","k:f","x:w","ix:i"], "alone(n, x, ix) { Pair(k * $0.re, k * $0.im) }")
        fn(p+q+"rot", ["n:i","x:w","ix:i","y:w","iy:i","c:f","s:f"], "both(n, x, ix, y, iy) { x, y in (Pair(c * x.re + s * y.re, c * x.im + s * y.im), Pair(c * y.re - s * x.re, c * y.im - s * x.im)) }")
        fn(p+"dotu_sub", ["n:i","x:r","ix:i","y:r","iy:i","out:w"], "out.pointee = dot(n, x, ix, y, iy)")
        fn(p+"dotc_sub", ["n:i","x:r","ix:i","y:r","iy:i","out:w"], "out.pointee = dot(n, x, ix, y, iy, conjugate: true)")
        fn(h+"asum", ["n:i","x:r","ix:i"], "ix > 0 ? (0..<Int(max(n, 0))).reduce(0) { $0 + x[$1 * Int(ix)].size } : 0", R)
        fn(h+"nrm2", ["n:i","x:r","ix:i"], "ix > 0 ? " + f"{R}((0..<Int(max(n, 0))).reduce(0.0) {{ let v = x[$1 * Int(ix)]; return $0 + Double(v.re) * Double(v.re) + Double(v.im) * Double(v.im) }}.squareRoot()) : 0", R)
        fn("i"+p+"amax", ["n:i","x:r","ix:i"], "largest(n, x, ix)", "Int32")
        fn(p+"rotg", ["a:w","b:k","c:fw","s:w"], "turn(a, b, c, s)")
        fn(p+"gemv", [O,T,"m:i","n:i","k:k","a:r","lda:i","x:r","ix:i","l:k","y:w","iy:i"], "apply(Grid(general: a, order, m, n, lda).turned(trans), k, x, ix, l, y, iy)")
        fn(p+"geru", [O,"m:i","n:i","k:k","x:r","ix:i","y:r","iy:i","a:w","lda:i"], "outer(order, m, n, k, x, ix, y, iy, a, lda, conjugate: false)")
        fn(p+"gerc", [O,"m:i","n:i","k:k","x:r","ix:i","y:r","iy:i","a:w","lda:i"], "outer(order, m, n, k, x, ix, y, iy, a, lda, conjugate: true)")
        fn(p+"gemm", [O,"_ transA: CBLAS_TRANSPOSE","_ transB: CBLAS_TRANSPOSE","m:i","n:i","p:i","k:k","a:r","lda:i","b:r","ldb:i","l:k","c:w","ldc:i"],
           "store(Grid(general: a, order, flat(transA) ? m : p, flat(transA) ? p : m, lda).turned(transA).times(Grid(general: b, order, flat(transB) ? p : n, flat(transB) ? n : p, ldb).turned(transB)), order, k, l, c, ldc)")
        for kind, f, conj in (("hemm","halves","true"),("symm","halves","false")):
            fn(p+kind, [O,S,U,"m:i","n:i","k:k","a:r","lda:i","b:r","ldb:i","l:k","c:w","ldc:i"],
               f"let full = Grid(mirrored: a, .square(order, lda), uplo, side == CblasLeft ? m : n, conjugate: {conj}), other = Grid(general: b, order, m, n, ldb); store(side == CblasLeft ? full.times(other) : other.times(full), order, k, l, c, ldc)")
        fn(p+"syrk", [O,U,T,"n:i","p:i","k:k","a:r","lda:i","l:k","c:w","ldc:i"], "let g = Grid(general: a, order, flat(trans) ? n : p, flat(trans) ? p : n, lda).turned(trans); store(g.times(g.turned(CblasTrans)), order, k, l, c, ldc, half: uplo)")
        fn(p+"herk", [O,U,T,"n:i","p:i","k:f","a:r","lda:i","l:f","c:w","ldc:i"], "let g = Grid(general: a, order, flat(trans) ? n : p, flat(trans) ? p : n, lda).turned(trans); store(g.times(g.turned(CblasConjTrans)), order, Pair(k, 0), Pair(l, 0), c, ldc, half: uplo, real: true)")
        pair = "let g = Grid(general: a, order, flat(trans) ? n : p, flat(trans) ? p : n, lda).turned(trans), w = Grid(general: b, order, flat(trans) ? n : p, flat(trans) ? p : n, ldb).turned(trans); "
        fn(p+"syr2k", [O,U,T,"n:i","p:i","k:k","a:r","lda:i","b:r","ldb:i","l:k","c:w","ldc:i"], pair + "store(g.times(w.turned(CblasTrans)).plus(w.times(g.turned(CblasTrans))), order, k, l, c, ldc, half: uplo)")
        fn(p+"her2k", [O,U,T,"n:i","p:i","k:k","a:r","lda:i","b:r","ldb:i","l:f","c:w","ldc:i"], pair + "let first = g.times(w.turned(CblasConjTrans)).scaled(k); store(first.plus(first.turned(CblasConjTrans)), order, .one, Pair(l, 0), c, ldc, half: uplo, real: true)")
        fn(p+"hemv", [O,U,"n:i","k:k","a:r","lda:i","x:r","ix:i","l:k","y:w","iy:i"], "apply(Grid(mirrored: a, .square(order, lda), uplo, n, conjugate: true), k, x, ix, l, y, iy)")
        fn(p+"her", [O,U,"n:i","k:f","x:r","ix:i","a:w","lda:i"], "square(.square(order, lda), uplo, n, Pair(k, 0), x, ix, a, conjugate: true)")
        fn(p+"her2", [O,U,"n:i","k:k","x:r","ix:i","y:r","iy:i","a:w","lda:i"], "square(.square(order, lda), uplo, n, k, x, ix, y, iy, a, conjugate: true)")
        fn(p+"trmv", [O,U,T,D,"n:i","a:r","lda:i","x:w","ix:i"], "multiply(Grid(half: a, .square(order, lda), uplo, diag, n), trans, x, ix)")
        fn(p+"trsv", [O,U,T,D,"n:i","a:r","lda:i","x:w","ix:i"], "solve(Grid(half: a, .square(order, lda), uplo, diag, n), uplo, trans, x, ix)")
        for kind, f in (("trmm","multiply"),("trsm","solve")):
            fn(p+kind, [O,S,U,T,D,"m:i","n:i","k:k","a:r","lda:i","b:w","ldb:i"], f"{f}(Grid(half: a, .square(order, lda), uplo, diag, side == CblasLeft ? m : n), uplo, trans, side, order, m, n, k, b, ldb)")
    fn(p+"gbmv", [O,T,"m:i","n:i","kl:i","ku:i","k:k","a:r","lda:i","x:r","ix:i","l:k","y:w","iy:i"], "apply(Grid(band: a, order, m, n, kl, ku, lda).turned(trans), k, x, ix, l, y, iy)")
    h, c = ("h", "true") if cx else ("s", "false"); m = "he" if cx else "s"
    fn(p+h+"bmv", [O,U,"n:i","wide:i","k:k","a:r","lda:i","x:r","ix:i","l:k","y:w","iy:i"], f"apply(Grid(mirrored: a, .band(order, uplo, wide, lda), uplo, n, conjugate: {c}), k, x, ix, l, y, iy)")
    fn(p+h+"pmv", [O,U,"n:i","k:k","a:r","x:r","ix:i","l:k","y:w","iy:i"], f"apply(Grid(mirrored: a, .packed(order, uplo, n), uplo, n, conjugate: {c}), k, x, ix, l, y, iy)")
    fn(p+h+"pr", [O,U,"n:i","k:f","x:r","ix:i","a:w"], f"square(.packed(order, uplo, n), uplo, n, {'Pair(k, 0)' if cx else 'k'}, x, ix, a, conjugate: {c})")
    fn(p+h+"pr2", [O,U,"n:i","k:k","x:r","ix:i","y:r","iy:i","a:w"], f"square(.packed(order, uplo, n), uplo, n, k, x, ix, y, iy, a, conjugate: {c})")
    for kind, f in (("mv","multiply"),("sv","solve")):
        mid = "" if f == "multiply" else "uplo, "
        fn(p+"tb"+kind, [O,U,T,D,"n:i","wide:i","a:r","lda:i","x:w","ix:i"], f"{f}(Grid(half: a, .band(order, uplo, wide, lda), uplo, diag, n), {mid}trans, x, ix)")
        fn(p+"tp"+kind, [O,U,T,D,"n:i","a:r","x:w","ix:i"], f"{f}(Grid(half: a, .packed(order, uplo, n), uplo, diag, n), {mid}trans, x, ix)")
    if not cx:
        fn(p+"rotm", ["n:i","x:w","ix:i","y:w","iy:i","how:r"], f"let h = bend(how); both(n, x, ix, y, iy) {{ (h.0 * $0 + h.1 * $1, h.2 * $0 + h.3 * $1) }}")
        fn(p+"rotmg", ["d1:w","d2:w","x1:w","y1:k","how:w"], "bend(d1, d2, x1, y1, how)")
for p in "sdcz": make(p); out.append("")
out += ["public func cblas_dsdot(_ n: Int32, _ x: UnsafePointer<Float>, _ ix: Int32, _ y: UnsafePointer<Float>, _ iy: Int32) -> Double { let (x, a) = start(x, n, ix), (y, b) = start(y, n, iy); return (0..<Int(max(n, 0))).reduce(0) { $0 + Double(x[$1 * a]) * Double(y[$1 * b]) } }",
        "public func cblas_sdsdot(_ n: Int32, _ plus: Float, _ x: UnsafePointer<Float>, _ ix: Int32, _ y: UnsafePointer<Float>, _ iy: Int32) -> Float { Float(Double(plus) + cblas_dsdot(n, x, ix, y, iy)) }"]
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Sources/Accelerate/ComplexMatrices.swift"), "w").write("\n".join(out) + "\n")
