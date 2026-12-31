#!/usr/bin/env python3
"""Prints simd's simd_make_ functions, simd_equal and simd_matrix for Swift.

simd_make_float4 and the like put a vector together from numbers and shorter vectors. What is missing is 0, and of a longer
vector only the front counts. The versions that end in _undef leave the rest open; here it is 0 as well.
"""
SCALARS = {"char": "Int8", "uchar": "UInt8", "short": "Int16", "ushort": "UInt16", "int": "Int32", "uint": "UInt32", "long": "Int",
           "ulong": "UInt", "float": "Float", "double": "Double"}
LETTERS = "abcd"


def splits(size):
    """The ways to put a vector of this size together from two or more parts, each at least 1 long."""
    if size == 0:
        yield []
    for first in range(1, size + 1):
        for rest in splits(size - first):
            yield [first] + rest


def main():
    print("// Made by scripts/simd-make.py")
    for name, scalar in SCALARS.items():
        def kind(size): return scalar if size == 1 else f"SIMD{size}<{scalar}>"
        for size in (2, 3, 4):
            made = f"simd_make_{name}{size}"
            for parts in splits(size):
                if len(parts) == 1:
                    continue
                arguments = ", ".join(f"_ {LETTERS[i]}: {kind(part)}" for i, part in enumerate(parts))
                values = [LETTERS[i] if part == 1 else f"{LETTERS[i]}[{k}]" for i, part in enumerate(parts) for k in range(part)]
                print(f"@inlinable public func {made}({arguments}) -> {kind(size)} {{ .init({', '.join(values)}) }}")
            for other in (1, 2, 3, 4, 8, 16):
                values = [("a" if other == 1 else f"a[{k}]") if k < other else "0" for k in range(size)]
                line = f"(_ a: {kind(other)}) -> {kind(size)} {{ " + ("a" if other == size else f".init({', '.join(values)})") + " }"
                print(f"@inlinable public func {made}{line}")
                if other < size:
                    print(f"@inlinable public func {made}_undef{line}")
    print("@inlinable public func simd_equal<V: SIMD>(_ a: V, _ b: V) -> Bool { a == b }")
    for name in ("float", "double"):
        scalar = SCALARS[name]
        for columns in (2, 3, 4):
            for rows in (2, 3, 4):
                matrix = f"simd_{name}{columns}x{rows}"
                arguments = ", ".join(f"_ {LETTERS[i]}: SIMD{rows}<{scalar}>" for i in range(columns))
                print(f"@inlinable public func simd_matrix({arguments}) -> {matrix} {{ .init(columns: ({', '.join(LETTERS[:columns])})) }}")
                same = " && ".join(f"a.columns.{i} == b.columns.{i}" for i in range(columns))
                print(f"@inlinable public func simd_equal(_ a: {matrix}, _ b: {matrix}) -> Bool {{ {same} }}")


main()
