#!/usr/bin/env python3
"""Writes Sources/Accelerate/MoreImageFunctions.swift: vImage's functions for packed, planar and video formats, curves, tables, shears and more. Formats.swift does the work. usage: scripts/vimage_more.py (from frameworks/)"""
import re
from vimage_kinds import K
# Short names for types that come often
T = {'B': 'UnsafePointer<vImage_Buffer>', 'Tmp': 'UnsafeMutableRawPointer!', 'Px': 'vImagePixelCount', 'Map': 'UnsafePointer<UInt8>!', 'Fs': 'UnsafePointer<Float>', 'Table': 'UnsafeMutablePointer<UnsafePointer<Float>?>', 'Bs': 'UnsafeMutablePointer<UnsafePointer<vImage_Buffer>?>'}
out = ["// Written by scripts/vimage_more.py: more of vImage's functions. Formats.swift and Pictures.swift do the work.", 'import Foundation\n']
def f(name, args, call, temp=False):
    """args: 'name:Type, …'. The flags come last, by themselves."""
    parts = [a.strip().split(':', 1) for a in args.split(',')] if args else []
    def full(t):
        bang = t.endswith('!'); t = T.get(t.rstrip('!'), t.rstrip('!')); return t + ('!' if bang and not t.endswith('!') else '')
    text = ', '.join(f'_ {n}: {full(t)}' for n, t in parts + [['flags', 'vImage_Flags']])
    if temp: call = 'if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }; return ' + call
    out.append(f'@discardableResult public func vImage{name}({text}) -> vImage_Error {{ {call} }}')
SD = 'src:B, dest:B'
def color(k):
    c, n, t = K[k]; return (t, 'tint(back)') if n == 1 else (f'UnsafePointer<{t}>!', f'tint(back, {n})')

# Tables, curves and matrices
for name, a, t in (('PlanarFtoPlanar8', 'Single', 'Pixel_8'), ('Planar8toPlanar16', 'Byte', 'Pixel_16U'), ('Planar8toPlanarF', 'Byte', 'Pixel_F'), ('8to64U', 'Byte', 'UInt64'), ('Planar16', 'Word', 'Pixel_16U'), ('Planar8toPlanar128', 'Byte', 'Pixel_FFFF'), ('Planar8toPlanar24', 'Byte', 'UInt32'), ('Planar8toPlanar48', 'Byte', 'UInt64'), ('Planar8toPlanar96', 'Byte', 'Pixel_FFFF')):
    size = {'Planar8toPlanar24': '3, ', 'Planar8toPlanar48': '6, ', 'Planar8toPlanar96': '12, '}.get(name, '')
    index = 'min(max(near($0 * 4096), 0), 4095)' if a == 'Single' else 'Int($0)'
    f(f'LookupTable_{name}', f'{SD}, table:UnsafePointer<{t}>', f'Accelerate.table({a}.self, src, dest, {size or "MemoryLayout<" + t + ">.size, "}table) {{ {index} }}')
f('InterpolatedLookupTable_PlanarF', f'{SD}, table:UnsafePointer<Pixel_F>, tableEntries:Px, maxFloat:Float, minFloat:Float', 'let top = Float(max(tableEntries, 1) - 1); return samples(Single.self, Single.self, 1, src, dest) { let at = min(max(($0 - minFloat) / (maxFloat - minFloat), 0), 1) * top, i = min(Int(at), max(Int(top) - 1, 0)), next = min(i + 1, Int(top)); return table[i] + (table[next] - table[i]) * (at - Float(i)) }')
for k, c in (('PlanarF', 'Single'), ('Planar16Q12', 'Q12')): f(f'MultiDimensionalInterpolatedLookupTable_{k}', f'srcs:B, dests:B, tempBuffer:Tmp, table:vImage_MultidimensionalTable, method:vImage_InterpolationMethod', f'space({c}.self, srcs, dests, table, method)', temp=True)
for name, a, b, s in (('PiecewisePolynomial_Planar8toPlanarF', 'Byte', 'Single', ''), ('PiecewisePolynomial_PlanarFtoPlanar8', 'Single', 'Byte', ''), ('PiecewisePolynomial_PlanarF', 'Single', 'Single', ''), ('SymmetricPiecewisePolynomial_PlanarF', 'Single', 'Single', ', symmetric: true')):
    f(name, f'{SD}, coefficients:Table, boundaries:Fs, order:UInt32, log2segments:UInt32', f'curve({a}.self, {b}.self, src, dest, coefficients, boundaries, order, log2segments{s})')
f('PiecewiseRational_PlanarF', f'{SD}, topCoefficients:Table, bottomCoefficients:Table, boundaries:Fs, topOrder:UInt32, bottomOrder:UInt32, log2segments:UInt32', 'samples(Single.self, Single.self, 1, src, dest) { let (x, i) = part($0, boundaries, log2segments); guard let top = topCoefficients[i], let bottom = bottomCoefficients[i] else { return 0 }; return polynomial(x, top, topOrder) / polynomial(x, bottom, bottomOrder) }')
for k, c in (('Planar8', 'Byte'), ('Planar16S', 'Signed')): f(f'MatrixMultiply_{k}', 'srcs:Bs, dests:Bs, src_planes:UInt32, dest_planes:UInt32, matrix:UnsafePointer<Int16>, divisor:Int32, pre_bias:UnsafePointer<Int16>!, post_bias:UnsafePointer<Int32>!', f'Accelerate.matrix({c}.self, srcs, dests, src_planes, dest_planes, numbers(matrix, src_planes * dest_planes), Float(divisor == 0 ? 1 : divisor), pre_bias.map {{ numbers($0, src_planes) }}, post_bias.map {{ numbers($0, dest_planes) }})')
f('MatrixMultiply_PlanarF', 'srcs:Bs, dests:Bs, src_planes:UInt32, dest_planes:UInt32, matrix:Fs, pre_bias:Fs!, post_bias:Fs!', 'Accelerate.matrix(Single.self, srcs, dests, src_planes, dest_planes, numbers(matrix, src_planes * dest_planes), 1, pre_bias.map { numbers($0, src_planes) }, post_bias.map { numbers($0, dest_planes) })')
f('MatrixMultiply_ARGBFFFFToPlanarF', f'{SD}, matrix:Fs, pre_bias:Fs!, post_bias:Float', 'let m = tint(matrix, 4), b = pre_bias.map { tint($0, 4) } ?? .zero; return copy(src, dest, 16, 4) { a, d, _ in Single.store(((read(Single.self, 4, a) + b) * m).sum() + post_bias, d) }')
for name, a, b in (('Planar8toPlanarF', 'Byte', 'Single'), ('PlanarFtoPlanar8', 'Single', 'Byte'), ('PlanarF', 'Single', 'Single')): f(f'Gamma_{name}', f'{SD}, gamma:GammaFunction!', f'Accelerate.gamma({a}.self, {b}.self, src, dest, gamma)')
for name, a, b, t, edge, s in (('PiecewiseGamma_Planar8toPlanar16Q12', 'Byte', 'Q12', 'Pixel_8', ' / 255', ''), ('PiecewiseGamma_Planar8toPlanarF', 'Byte', 'Single', 'Pixel_8', ' / 255', ''), ('PiecewiseGamma_Planar16Q12', 'Q12', 'Q12', 'Pixel_16S', ' / 4096', ''), ('PiecewiseGamma_Planar16Q12toPlanar8', 'Q12', 'Byte', 'Pixel_16S', ' / 4096', ''), ('PiecewiseGamma_PlanarFtoPlanar8', 'Single', 'Byte', 'Float', '', ''), ('SymmetricPiecewiseGamma_Planar16Q12', 'Q12', 'Q12', 'Pixel_16S', ' / 4096', ', symmetric: true'), ('SymmetricPiecewiseGamma_PlanarF', 'Single', 'Single', 'Float', '', ', symmetric: true')):
    f(name, f'{SD}, exponentialCoeffs:Fs, gamma:Float, linearCoeffs:Fs, boundary:{t}', f'Accelerate.gamma({a}.self, {b}.self, src, dest, exponentialCoeffs, gamma, linearCoeffs, Float(boundary){edge}{s})')

# Shapes
for k, t, n in (('Planar8', 'Pixel_8', 1), ('Planar16U', 'Pixel_16U', 1), ('ARGB8888', 'UInt8', 4), ('ARGB16U', 'UInt16', 4)):
    f(f'FloodFill_{k}', f'srcDest:B, tempBuffer:Tmp, seedPointX:Px, seedPointY:Px, newValue:{t if n == 1 else f"UnsafeMutablePointer<{t}>!"}, connectivity:Int32', f'flood(srcDest, {n}, seedPointX, seedPointY, {"[newValue]" if n == 1 else "(0..<4).map { newValue[$0] }"}, connectivity)', temp=True)
for k in ('Planar8', 'Planar16F', 'Planar16U', 'ARGB8888', 'ARGB16F', 'ARGB16U'):
    c, n, t = K[k]; ty, v = (t, 'tint(back)') if n == 1 else (f'UnsafeMutablePointer<{t}>!', f'tint(back.map {{ UnsafePointer($0) }}, {n})')
    f(f'PerspectiveWarp_{k}', f'{SD}, tempBuffer:Tmp, transform:UnsafePointer<vImage_PerpsectiveTransform>, interpolation:vImage_WarpInterpolation, back:{ty}', f'perspective({c}.self, {n}, src, dest, transform.pointee, interpolation, {v}, flags)')
both = 'Planar8 ARGB8888 Planar16F CbCr16F ARGB16U ARGB16S ARGB16F CbCr16S CbCr16U PlanarF ARGBFFFF'.split()
for way, across in (('Horizontal', 'true'), ('Vertical', 'false')):
    for D, kinds in (('', both + ['CbCr8', 'Planar16U', 'Planar16S']), ('D', both)):
        num = 'Double' if D else 'Float'
        for k in kinds:
            c, n, t = K[k]; ty, v = color(k)
            f(f'{way}Shear{D}_{k}', f'{SD}, srcOffsetToROI_X:Px, srcOffsetToROI_Y:Px, {"x" if across == "true" else "y"}Translate:{num}, shearSlope:{num}, filter:ResamplingFilter!, back:{ty}', f'shear({c}.self, {n}, src, dest, srcOffsetToROI_X, srcOffsetToROI_Y, Double({"x" if across == "true" else "y"}Translate), Double(shearSlope), filter, {v}, flags, across: {across})')
    m = 'x' if across == 'true' else 'y'
    f(f'{way}Shear_XRGB2101010W', f'{SD}, srcOffsetToROI_X:Px, srcOffsetToROI_Y:Px, {m}Translate:Float, shearSlope:Float, filter:ResamplingFilter!, back:Pixel_32U', f'loosely(src, dest) {{ a, b in withUnsafePointer(to: back) {{ shear(Single.self, 4, a, b, srcOffsetToROI_X, srcOffsetToROI_Y, Double({m}Translate), Double(shearSlope), filter, Tight<BX101010>.get($0), flags, across: {across}) }} }}')
f('Scale_Planar16S', f'{SD}, tempBuffer:Tmp', 'scale(Signed.self, 1, src, dest, flags)')
f('Scale_XRGB2101010W', f'{SD}, tempBuffer:Tmp', 'loosely(src, dest) { scale(Single.self, 4, $0, $1, flags) }', temp=True)

# Histograms
for k, n in (('PlanarF', 1), ('ARGBFFFF', 4)):
    tail = 'histogram_entries:UInt32, minVal:Pixel_F, maxVal:Pixel_F'
    f(f'ContrastStretch_{k}', f'{SD}, tempBuffer:Tmp, {tail}', f'remapped({n}, src, dest, histogram_entries, minVal, maxVal, flags) {{ stretchedEdges($1, 0, 0) }}')
    f(f'Equalization_{k}', f'{SD}, tempBuffer:Tmp, {tail}', f'remapped({n}, src, dest, histogram_entries, minVal, maxVal, flags) {{ equalEdges($1) }}')
    pc, at = ('UInt32', '') if n == 1 else ('UnsafePointer<UInt32>', '[$0]')
    f(f'EndsInContrastStretch_{k}', f'{SD}, tempBuffer:Tmp, percent_low:{pc}, percent_high:{pc}, {tail}', f'remapped({n}, src, dest, histogram_entries, minVal, maxVal, flags) {{ {"stretchedEdges($1, percent_low, percent_high)" if n == 1 else "stretchedEdges($1, percent_low[$0], percent_high[$0])"} }}')
f('HistogramSpecification_PlanarF', f'{SD}, tempBuffer:Tmp, desired_histogram:UnsafePointer<vImagePixelCount>, histogram_entries:UInt32, minVal:Pixel_F, maxVal:Pixel_F', 'remapped(1, src, dest, histogram_entries, minVal, maxVal, flags) { likeEdges($1, (0..<Int(histogram_entries)).map { desired_histogram[$0] }) }')
f('HistogramSpecification_ARGBFFFF', f'{SD}, tempBuffer:Tmp, desired_histogram:UnsafeMutablePointer<UnsafePointer<vImagePixelCount>?>!, histogram_entries:UInt32, minVal:Pixel_F, maxVal:Pixel_F', 'remapped(4, src, dest, histogram_entries, minVal, maxVal, flags) { c, h in desired_histogram[c].map { want in likeEdges(h, (0..<Int(histogram_entries)).map { want[$0] }) } ?? (0...h.count).map { Float($0) / Float(h.count) } }')
def four_tables(name, args, one): f(name, f'{SD}, {args}', f'guard src.pointee.data != nil else {{ return kvImageNullPointerArgument }}; let all = counts(Byte.self, 4, src, 256, 0, 255), tables = (0..<4).map {{ c in c == 0 && flags & UInt32(kvImageLeaveAlphaUnchanged) != 0 ? Array(0...255) : {one} }}; return look(4, src, dest, tables)')
four_tables('EndsInContrastStretch_ARGB8888', 'percent_low:UnsafePointer<UInt32>, percent_high:UnsafePointer<UInt32>', 'stretch(all[c], percent_low[c], percent_high[c])')
four_tables('HistogramSpecification_ARGB8888', 'desired_histogram:UnsafeMutablePointer<UnsafePointer<vImagePixelCount>?>', 'desired_histogram[c].map { want in like(all[c], (0..<256).map { want[$0] }) } ?? Array(0...255)')

# Alpha
for k, c, t in (('Planar8', 'Byte', 'Pixel_8'), ('PlanarF', 'Single', 'Pixel_F')):
    full = '1' if c == 'Single' else '255'
    f(f'AlphaBlend_{k}', 'srcTop:B, srcTopAlpha:B, srcBottom:B, srcBottomAlpha:B, alpha:B, dest:B', f'many({c}.self, [srcTop, srcTopAlpha, srcBottom, srcBottomAlpha, alpha], dest) {{ v in v[4] == 0 ? 0 : (v[0] * v[1] + (1 - v[1]) * v[2] * v[3]) / v[4] }}')
    f(f'PremultipliedAlphaBlend_{k}', 'srcTop:B, srcTopAlpha:B, srcBottom:B, dest:B', f'many({c}.self, [srcTop, srcTopAlpha, srcBottom], dest) {{ v in v[0] + (1 - v[1]) * v[2] }}')
    f(f'AlphaBlend_NonpremultipliedToPremultiplied_{k}', 'srcTop:B, srcTopAlpha:B, srcBottom:B, dest:B', f'many({c}.self, [srcTop, srcTopAlpha, srcBottom], dest) {{ v in v[0] * v[1] + (1 - v[1]) * v[2] }}')
    f(f'PremultipliedConstAlphaBlend_{k}', f'srcTop:B, constAlpha:{t}, srcTopAlpha:B, srcBottom:B, dest:B', f'let k = Float(constAlpha) / {full}; return many({c}.self, [srcTop, srcTopAlpha, srcBottom], dest) {{ v in v[0] * k + (1 - v[1] * k) * v[2] }}')
    f(f'PremultiplyData_{k}', 'src:B, alpha:B, dest:B', f'many({c}.self, [src, alpha], dest) {{ v in v[0] * v[1] }}')
    f(f'UnpremultiplyData_{k}', 'src:B, alpha:B, dest:B', f'many({c}.self, [src, alpha], dest) {{ v in v[1] == 0 ? 0 : v[0] / v[1] }}')
    f(f'ClipToAlpha_{k}', 'src:B, alpha:B, dest:B', f'many({c}.self, [src, alpha], dest) {{ v in min(v[0], v[1]) }}')
for o, spot in (('ARGB', 0), ('RGBA', 3)): f(f'PremultipliedAlphaBlendWithPermute_{o}8888', 'srcTop:B, srcBottom:B, dest:B, permuteMap:Map, makeDestAlphaOpaque:Bool', f'over(srcTop, srcBottom, dest, order(permuteMap), alpha: {spot}, makeDestAlphaOpaque)')
for k, o, c in (('RGBA16F', 'RGBA', 'Half'), ('ARGB16Q12', 'ARGB', 'Q12'), ('RGBA16Q12', 'RGBA', 'Q12')):
    t = f'Chunky<{c}, {o}>.self, Chunky<{c}, {o}>.self'
    f(f'PremultiplyData_{k}', SD, f'recode({t}, src, dest) {{ p in let a = p[0]; p *= a; p[0] = a }}'); f(f'UnpremultiplyData_{k}', SD, f'recode({t}, src, dest) {{ p in let a = p[0]; p = a == 0 ? .zero : p / a; p[0] = a }}')

# Few bits
for n in (1, 2, 4):
    f(f'Convert_Planar{n}toPlanar8', SD, f'unpack({n}, src, dest, nil)'); f(f'Convert_Indexed{n}toPlanar8', f'{SD}, colors:UnsafePointer<Pixel_8>', f'unpack({n}, src, dest, colors)')
    f(f'Convert_Planar8toPlanar{n}', f'{SD}, tempBuffer:Tmp, dither:Int32', f'pack({n}, src, dest, nil, dither, flags)'); f(f'Convert_Planar8toIndexed{n}', f'{SD}, tempBuffer:Tmp, colors:UnsafeMutablePointer<Pixel_8>, dither:Int32', f'pack({n}, src, dest, colors, dither, flags)')
f('Convert_12UTo16U', SD, 'twelve(src, dest, widen: true)'); f('Convert_16UTo12U', SD, 'twelve(src, dest, widen: false)')
# Whole pixels
P = {'RGB565': 'Tight<B565>', 'ARGB1555': 'Tight<B1555>', 'RGBA5551': 'Tight<B5551>', 'RGB888': 'Chunky<Byte, RGB>', 'RGB16U': 'Chunky<Word, RGB>', 'RGB16F': 'Chunky<Half, RGB>', 'RGBFFF': 'Chunky<Single, RGB>'}
for o in ('ARGB', 'RGBA', 'BGRA'):
    for s, c in (('8888', 'Byte'), ('16U', 'Word'), ('16F', 'Half'), ('16Q12', 'Q12'), ('FFFF', 'Single')): P[o + s] = f'Chunky<{c}, {o}>'
tops = {'RGB565': 'Four(0, 31, 63, 31)', 'ARGB1555': 'Four(1, 31, 31, 31)', 'RGBA5551': 'Four(1, 31, 31, 31)', 'RGB888': 'Four(0, 255, 255, 255)', 'ARGB8888': 'Four(255, 255, 255, 255)'}
def re_(a, b): f(f'Convert_{a}to{b}', SD, f'recode({P[a]}.self, {P[b]}.self, src, dest)')
for a, b in (('ARGB8888', 'ARGB1555'), ('RGBA8888', 'RGBA5551'), ('RGB565', 'RGB888'), ('RGBA5551', 'RGBA8888'), ('ARGB1555', 'ARGB8888'), ('ARGB8888', 'RGB565'), ('BGRA8888', 'RGB565'), ('RGBA8888', 'RGB565'), ('ARGB16U', 'RGB16U'), ('BGRA16U', 'RGB16U'), ('RGBA16U', 'RGB16U'), ('ARGB1555', 'RGB565'), ('RGBA5551', 'RGB565')): re_(a, b)
for o in ('ARGB', 'BGRA', 'RGBA'): f(f'Convert_{o}FFFFtoRGBFFF', 'src:B!, dest:B!', f'recode({P[o + "FFFF"]}.self, {P["RGBFFF"]}.self, src, dest)')
for a, b in (('RGB888', 'RGB565'), ('ARGB8888', 'ARGB1555'), ('RGBA8888', 'RGBA5551'), ('ARGB8888', 'RGB565'), ('BGRA8888', 'RGB565'), ('RGBA8888', 'RGB565')): f(f'Convert_{a}to{b}_dithered', f'{SD}, tempBuffer:Tmp, dither:Int32', f'dithered({P[a]}.self, {P[b]}.self, {tops[b]}, src, dest, dither, nil, flags)')
for b in ('ARGB1555', 'RGBA5551'): f(f'Convert_RGB565to{b}', f'{SD}, dither:Int32', f'dithered({P["RGB565"]}.self, {P[b]}.self, {tops[b]}, src, dest, dither, nil, flags)')
f('Convert_RGB16UtoRGB888_dithered', f'{SD}, dither:Int32', f'dithered({P["RGB16U"]}.self, {P["RGB888"]}.self, {tops["RGB888"]}, src, dest, dither, nil, flags)')
f('Convert_ARGB16UtoARGB8888_dithered', f'{SD}, dither:Int32, permuteMap:Map', f'dithered({P["ARGB16U"]}.self, {P["ARGB8888"]}.self, {tops["ARGB8888"]}, src, dest, dither, permuteMap, flags)')
f('Convert_Planar16UtoPlanar8_dithered', f'{SD}, dither:Int32', 'dithered(Word.self, src, dest, dither, 0, 65535)')
f('Convert_PlanarFtoPlanar8_dithered', f'{SD}, maxFloat:Pixel_F, minFloat:Pixel_F, dither:Int32', 'dithered(Single.self, src, dest, dither, minFloat, maxFloat)')
f('Convert_RGBFFFtoRGB888_dithered', f'{SD}, maxFloat:UnsafePointer<Pixel_F>, minFloat:UnsafePointer<Pixel_F>, dither:Int32', f'dithered({P["RGBFFF"]}.self, {P["RGB888"]}.self, {tops["RGB888"]}, src, dest, dither, nil, flags, Four(0, minFloat[0], minFloat[1], minFloat[2]), Four(1, maxFloat[0], maxFloat[1], maxFloat[2]))')
f('Convert_ARGBFFFFtoARGB8888_dithered', f'{SD}, maxFloat:Fs, minFloat:Fs, dither:Int32, permuteMap:Map', f'dithered({P["ARGBFFFF"]}.self, {P["ARGB8888"]}.self, {tops["ARGB8888"]}, src, dest, dither, permuteMap, flags, tint(minFloat, 4), tint(maxFloat, 4))')
C = {'8': 'Byte', '16Q12': 'Q12', '16U': 'Word', '16F': 'Half', 'F': 'Single'}
for name in '8to16Q12 16Uto16F 16Uto16Q12 16Fto16Q12 16Q12to16F 16Q12toF Fto16Q12 16Q12to8 16Q12to16U 16Fto16U'.split():
    a, b = name.split('to'); f(f'Convert_{name}', SD, f'samples({C[a]}.self, {C[b]}.self, 1, src, dest) {{ $0 / {C[a]}.full * {C[b]}.full }}')
# Ten bits
ten = {'ARGB2101010': 'B2101010', 'XRGB2101010': 'BX101010', 'RGBA1010102': 'B1010102'}
R = 'RGB101010RangeMin:Int32, RGB101010RangeMax:Int32'
for a in ('ARGB8888', 'ARGB16U', 'ARGBFFFF'):
    for b in ten:
        if a != 'ARGBFFFF' or b != 'RGBA1010102': f(f'Convert_{a}To{b}', f'{SD}, {R}, permuteMap:Map', f'shrink({P[a]}.self, {ten[b]}.self, src, dest, RGB101010RangeMin, RGB101010RangeMax, permuteMap)')
for b in ten: f(f'Convert_ARGB16Q12To{b}', f'{SD}, RGB101010Min:Int32, RGB101010Max:Int32, RGB101010RangeMin:Int32, RGB101010RangeMax:Int32, permuteMap:Map', f'shrink({P["ARGB16Q12"]}.self, {ten[b]}.self, src, dest, RGB101010RangeMin, RGB101010RangeMax, permuteMap, within: RGB101010Min...max(RGB101010Min, RGB101010Max))')
for b, t, full in (('ARGB16F', 'Pixel_F', ''), ('ARGB16Q12', 'Pixel_16Q12', ' / 4096'), ('ARGBFFFF', 'Pixel_F', ''), ('ARGB8888', 'Pixel_8', ' / 255'), ('ARGB16U', 'UInt16', ' / 65535')):
    f(f'Convert_ARGB2101010To{b}', f'{SD}, {R}, permuteMap:Map', f'grow(B2101010.self, {P[b]}.self, src, dest, RGB101010RangeMin, RGB101010RangeMax, permuteMap)')
    f(f'Convert_XRGB2101010To{b}', f'src:B, alpha:{t}, dest:B, {R}, permuteMap:Map', f'grow(BX101010.self, {P[b]}.self, src, dest, RGB101010RangeMin, RGB101010RangeMax, permuteMap, alpha: Float(alpha){full})')
    if b in ('ARGB16Q12', 'ARGB8888', 'ARGB16U'): f(f'Convert_RGBA1010102To{b}', f'{SD}, {R}, permuteMap:Map', f'grow(B1010102.self, {P[b]}.self, src, dest, RGB101010RangeMin, RGB101010RangeMax, permuteMap)')
# Three channels and four
for s, c, t in (('RGB16U', 'Word', 'Pixel_16U'), ('RGBFFF', 'Single', 'Pixel_F')):
    for o in ('ARGB', 'BGRA', 'RGBA'): f(f'Convert_{s}to{o}{"16U" if c == "Word" else "FFFF"}', f'rgbSrc:B, alphaSrc:B!, alpha:{t}, dest:B, premultiply:Bool', f'opaque({c}.self, {o}.self, rgbSrc, alphaSrc, Float(alpha), dest, premultiply)')
for o in ('ARGB', 'BGRA', 'RGBA'): f(f'Convert_RGB565to{o}8888', 'alpha:Pixel_8, src:B, dest:B', f'recode({P["RGB565"]}.self, {P[o + "8888"]}.self, src, dest) {{ $0[0] = Float(alpha) / 255 }}')
f('Convert_RGB16UToARGB8888', f'{SD}, permuteMap:UnsafePointer<UInt8>, copyMask:UInt8, backgroundColor:UnsafePointer<UInt8>', f'masked({P["RGB16U"]}.self, {P["ARGB8888"]}.self, src, dest, permuteMap, copyMask, tint(backgroundColor, 4))')
f('Convert_ARGB8888ToRGB16U', f'{SD}, permuteMap:UnsafePointer<UInt8>, copyMask:UInt8, backgroundColor:UnsafePointer<Pixel_16U>', 'masked(Chunky<Byte, ARGB>.self, Chunky<Word, RGB>.self, src, dest, permuteMap, copyMask, tint(backgroundColor, 3))')
# Planes
L, H = 'maxFloat:Fs!', 'minFloat:Fs!'
def join(name, planes, b, c, fill=None, limits='', reverse=''):
    """planes: names in the order of the arguments; X stands for a number"""
    t = {'8': 'Pixel_8', 'F': 'Pixel_F'}.get(fill or '', ''); args = ', '.join(f'alpha:{t}' if p == 'X' else f'planar{p}:B' for p in planes); by = {'8': 'Float(alpha) / 255', 'F': 'alpha'}.get(fill or '', '1')
    lim = {'': '', '!': ', maxFloat:Fs!, minFloat:Fs!', ' ': ', maxFloat:Fs, minFloat:Fs'}[limits]; more = '' if not limits else ', minFloat, maxFloat' + reverse
    f(name, f'{args}, dest:B{lim}', f'gather({c}.self, {P[b]}.self, [{"planarA" if "A" in planes else "nil"}, planarR, planarG, planarB], {by}, dest{more})')
join('Convert_Planar8toRGB565', 'RGB', 'RGB565', 'Byte'); join('Convert_Planar8ToXRGB8888', 'XRGB', 'ARGB8888', 'Byte', '8'); join('Convert_Planar8ToBGRX8888', 'BGRX', 'BGRA8888', 'Byte', '8')
join('Convert_Planar8ToXRGBFFFF', 'XRGB', 'ARGBFFFF', 'Byte', 'F', '!'); join('Convert_Planar8ToBGRXFFFF', 'BGRX', 'BGRAFFFF', 'Byte', 'F', '!'); join('Convert_Planar8toARGB1555', 'ARGB', 'ARGB1555', 'Byte'); join('Convert_Planar8ToARGBFFFF', 'ARGB', 'ARGBFFFF', 'Byte', None, '!')
join('Convert_Planar16UtoRGB16U', 'RGB', 'RGB16U', 'Word'); join('Convert_Planar16UtoARGB16U', 'ARGB', 'ARGB16U', 'Word'); join('Convert_Planar16Q12toRGB888', 'RGB', 'RGB888', 'Q12'); join('Convert_Planar16Q12toRGB16F', 'RGB', 'RGB16F', 'Q12'); join('Convert_Planar16Q12toARGB8888', 'ARGB', 'ARGB8888', 'Q12'); join('Convert_Planar16Q12toARGB16F', 'ARGB', 'ARGB16F', 'Q12')
back_ = ', reverse: true'
join('Convert_PlanarFToBGRX8888', 'BGRX', 'BGRA8888', 'Single', '8', ' ', back_); join('Convert_PlanarFToXRGB8888', 'XRGB', 'ARGB8888', 'Single', '8', ' ', back_); join('Convert_PlanarFToARGB8888', 'ARGB', 'ARGB8888', 'Single', None, ' ', back_); join('Convert_PlanarFToXRGBFFFF', 'XRGB', 'ARGBFFFF', 'Single', 'F'); join('Convert_PlanarFToBGRXFFFF', 'BGRX', 'BGRAFFFF', 'Single', 'F')
def split(name, a, c, planes, limits='', bang=''):
    f(name, f'src:B{bang}, ' + ', '.join(f'dest{p}:B{bang}' for p in planes) + (', maxFloat:Fs!, minFloat:Fs!' if limits else ''), f'scatter({P[a]}.self, {c}.self, src, [{"destA" if "A" in planes else "nil"}, destR, destG, destB]{limits})')
split('Convert_RGB888toPlanar16Q12', 'RGB888', 'Q12', 'RGB'); split('Convert_BGRX8888ToPlanar8', 'BGRA8888', 'Byte', 'BGR'); split('Convert_XRGB8888ToPlanar8', 'ARGB8888', 'Byte', 'RGB'); split('Convert_ARGB8888toPlanar16Q12', 'ARGB8888', 'Q12', 'ARGB')
split('Convert_ARGB8888toPlanarF', 'ARGB8888', 'Single', 'ARGB', ', minFloat, maxFloat', '!'); split('Convert_ARGBFFFFtoPlanar8', 'ARGBFFFF', 'Byte', 'ARGB', ', minFloat, maxFloat, reverse: true', '!')
split('Convert_RGB16UtoPlanar16U', 'RGB16U', 'Word', 'RGB'); split('Convert_ARGB16UtoPlanar16U', 'ARGB16U', 'Word', 'ARGB'); split('Convert_RGB565toPlanar8', 'RGB565', 'Byte', 'RGB'); split('Convert_ARGB1555toPlanar8', 'ARGB1555', 'Byte', 'ARGB'); split('Convert_BGRXFFFFToPlanarF', 'BGRAFFFF', 'Single', 'BGR'); split('Convert_XRGBFFFFToPlanarF', 'ARGBFFFF', 'Single', 'RGB')
for k, size in (('8', 1), ('F', 4)):
    f(f'Convert_PlanarToChunky{k}', 'srcPlanarBuffers:Bs, destChannels:UnsafeMutablePointer<UnsafeMutableRawPointer?>, channelCount:UInt32, destStrideBytes:Int, destWidth:Px, destHeight:Px, destRowBytes:Int', f'strided({size}, Int(channelCount), destWidth, destHeight) {{ c, y, x in (srcPlanarBuffers[c]?.pointee.data.map {{ UnsafeRawPointer($0) + y * srcPlanarBuffers[c]!.pointee.rowBytes + x * {size} }}, destChannels[c].map {{ $0 + y * destRowBytes + x * destStrideBytes }}) }}')
    f(f'Convert_ChunkyToPlanar{k}', 'srcChannels:UnsafeMutablePointer<UnsafeRawPointer?>, destPlanarBuffers:Bs, channelCount:UInt32, srcStrideBytes:Int, srcWidth:Px, srcHeight:Px, srcRowBytes:Int', f'strided({size}, Int(channelCount), srcWidth, srcHeight) {{ c, y, x in (srcChannels[c].map {{ $0 + y * srcRowBytes + x * srcStrideBytes }}, destPlanarBuffers[c]?.pointee.data.map {{ $0 + y * destPlanarBuffers[c]!.pointee.rowBytes + x * {size} }}) }}')

# Video
V = {'422YpCbYpCr8': 'ycyc8', '422CbYpCrYp8': 'cycb8', '422CbYpCrYp16': 'cycy16', '422CrYpCbYpCbYpCbYpCrYpCrYp10': 'v210', '444AYpCbCr8': 'aycc8', '444CrYpCb8': 'cyc8', '444CbYpCrA8': 'cyca8', '444CrYpCb10': 'cyc10', '444AYpCbCr16': 'aycc16'}
I, O = 'info:UnsafePointer<vImage_YpCbCrToARGB>, permuteMap:Map', 'info:UnsafePointer<vImage_ARGBToYpCbCr>, permuteMap:Map'
alpha = {'ARGB8888': ('UInt8', ' / 255'), 'ARGB16U': ('UInt16', ' / 65535'), 'ARGB16Q12': ('Pixel_16Q12', ' / 4096')}
for v, b in [(v, 'ARGB8888') for v in V] + [('422CbYpCrYp16', 'ARGB16U'), ('444AYpCbCr16', 'ARGB16U'), ('422CrYpCbYpCbYpCbYpCrYpCrYp10', 'ARGB16Q12'), ('444CrYpCb10', 'ARGB16Q12')]:
    own = v.startswith('444') and 'A' in v; t, full = alpha[b]
    f(f'Convert_{v}To{b}', f'{SD}, {I}' + ('' if own else f', alpha:{t}'), f'seen(.{V[v]}, {P[b]}.self, src, dest, info.pointee, permuteMap, {"1" if own else f"Float(alpha){full}"})')
    f(f'Convert_{b}To{v}', f'{SD}, {O}', f'filmed({P[b]}.self, .{V[v]}, src, dest, info.pointee, permuteMap)')
f('Convert_422CbYpCrYp8_AA8ToARGB8888', f'src:B, srcA:B, dest:B, {I}', f'seen(.cycb8, {P["ARGB8888"]}.self, src, dest, info.pointee, permuteMap, 1, alphas: srcA)')
f('Convert_ARGB8888To422CbYpCrYp8_AA8', f'src:B, dest:B, destA:B, {O}', f'filmed({P["ARGB8888"]}.self, .cycb8, src, dest, info.pointee, permuteMap, alphas: destA)')
f('Convert_ARGB8888To420Yp8_CbCr8', f'src:B, destYp:B, destCbCr:B, {O}', 'quartered(src, destYp, destCbCr, nil, info.pointee, permuteMap)'); f('Convert_ARGB8888To420Yp8_Cb8_Cr8', f'src:B, destYp:B, destCb:B, destCr:B, {O}', 'quartered(src, destYp, destCb, destCr, info.pointee, permuteMap)')
f('Convert_ARGBToYpCbCr_GenerateConversion', 'matrix:UnsafePointer<vImage_ARGBToYpCbCrMatrix>, pixelRange:UnsafePointer<vImage_YpCbCrPixelRange>, outInfo:UnsafeMutablePointer<vImage_ARGBToYpCbCr>, inARGBType:vImageARGBType, outYpCbCrType:vImageYpCbCrType', 'outInfo.pointee.matrix = matrix.pointee; outInfo.pointee.range = pixelRange.pointee; return kvImageNoError')

# Neighbors
ROI = 'src:B, dest:B, tempBuffer:Tmp, srcOffsetToROI_X:Px, srcOffsetToROI_Y:Px'; at = 'src, dest, srcOffsetToROI_X, srcOffsetToROI_Y'
f('ConvolveFloatKernel_ARGB8888', f'{ROI}, kernel:Fs!, kernel_height:UInt32, kernel_width:UInt32, bias:Float, back:UnsafePointer<UInt8>!', f'convolve(Byte.self, 4, {at}, numbers(kernel, kernel_height * kernel_width), kernel_height, kernel_width, 1, bias, tint(back, 4), flags)')
for k, t in (('Planar8', 'Pixel_16U'), ('Planar16U', 'Pixel_16U'), ('Planar16F', 'Pixel_16F'), ('PlanarF', 'Pixel_F'), ('ARGB8888', None)):
    c, n, _ = K[k]; ty, v = ('UnsafePointer<UInt8>!', 'tint(back, 4)') if n == 4 else (t, 'tint(back)')
    if k == 'Planar8': v = 'Four(repeating: Float(back))'
    f(f'SepConvolve_{k}', f'{ROI}, kernelX:Fs!, kernelX_width:UInt32, kernelY:Fs!, kernelY_width:UInt32, bias:Float, back:{ty}', f'separate({c}.self, {c}.self, {n}, {at}, kernelX, kernelX_width, kernelY, kernelY_width, 1, bias, {v}, flags)')
f('SepConvolve_Planar8to16U', f'{ROI}, kernelX:Fs!, kernelX_width:UInt32, kernelY:Fs!, kernelY_width:UInt32, scale:Float, bias:Float, back:Pixel_8', f'separate(Byte.self, Word.self, 1, {at}, kernelX, kernelX_width, kernelY, kernelY_width, scale, bias, tint(back), flags)')
f('ConvolveMultiKernel_ARGB8888', f'{ROI}, kernels:UnsafeMutablePointer<UnsafePointer<Int16>?>!, kernel_height:UInt32, kernel_width:UInt32, divisors:UnsafePointer<Int32>!, biases:UnsafePointer<Int32>!, back:UnsafePointer<UInt8>!', f'guard (0..<4).allSatisfy({{ kernels[$0] != nil }}) else {{ return kvImageNullPointerArgument }}; return convolveEach(Byte.self, {at}, (0..<4).map {{ numbers(kernels[$0]!, kernel_height * kernel_width) }}, kernel_height, kernel_width, Four(numbers(divisors, 4)), Four(numbers(biases, 4)), tint(back, 4), flags)')
f('ConvolveMultiKernel_ARGBFFFF', f'{ROI}, kernels:Table, kernel_height:UInt32, kernel_width:UInt32, biases:Fs, back:Fs', f'guard (0..<4).allSatisfy({{ kernels[$0] != nil }}) else {{ return kvImageNullPointerArgument }}; return convolveEach(Single.self, {at}, (0..<4).map {{ numbers(kernels[$0]!, kernel_height * kernel_width) }}, kernel_height, kernel_width, Four(repeating: 1), Four(numbers(biases, 4)), tint(back, 4), flags)')
for k in ('Planar8', 'PlanarF', 'ARGB8888', 'ARGBFFFF'):
    c, n, t = K[k]; ty, v = color(k); byte = c == 'Byte'; kt = 'UnsafePointer<Int16>!' if byte else 'Fs!'; by = lambda d: f'.map {{ $0 / Float({d} == 0 ? 1 : {d}) }}' if byte else ''
    f(f'RichardsonLucyDeConvolve_{k}', f'{ROI}, kernel:{kt}, kernel2:{kt}, kernel_height:UInt32, kernel_width:UInt32, kernel_height2:UInt32, kernel_width2:UInt32, ' + ('divisor:Int32, divisor2:Int32, ' if byte else '') + f'back:{ty}, iterationCount:UInt32', f'unblur({c}.self, {n}, {at}, numbers(kernel, kernel_height * kernel_width){by("divisor")}, kernel2.map {{ numbers($0, kernel_height2 * kernel_width2){by("divisor2")} }}, kernel_height, kernel_width, kernel_height2, kernel_width2, {v}, iterationCount, flags)')

# Channels
f('ExtractChannel_ARGB16U', f'{SD}, channelIndex:Int', 'guard (0..<4).contains(channelIndex) else { return kvImageInvalidParameter }; return copy(src, dest, 8, 2) { a, b, _ in b.copyMemory(from: a + 2 * channelIndex, byteCount: 2) }')
f('BufferFill_CbCr16S', 'dest:B, color:UnsafePointer<Int16>', 'fill(Signed.self, 2, dest, tint(color, 2))')
flat = '{ p in let a = p[0]; p = (isImagePremultiplied ? p : p * a) + under * (1 - a); p[0] = 1 }'
for o in ('ARGB', 'BGRA', 'RGBA'):
    for s, d, t, c in (('8888', 'RGB888', 'UInt8', 'Byte'), ('FFFF', 'RGBFFF', 'Float', 'Single')): f(f'Flatten_{o}{s}To{d}', f'{SD}, back:UnsafePointer<{t}>, isImagePremultiplied:Bool', f'let under = placed(back, {o}.self) / {c}.full; return recode({P[o + s]}.self, {P[d]}.self, src, dest) {flat}')
    if o != 'BGRA': f(f'Flatten_{o}16Q12', f'{SD}, back:UnsafePointer<Int16>, isImagePremultiplied:Bool', f'let under = placed(back, {o}.self) / 4096; return recode({P[o + "16Q12"]}.self, {P[o + "16Q12"]}.self, src, dest) {flat}')
for k, c in (('ARGB8888', 'Byte'), ('ARGBFFFF', 'Single')): f(f'OverwriteChannels_{k}', 'newSrc:B, origSrc:B, dest:B, copyMask:UInt8', f'overwrite({c}.self, newSrc, origSrc, dest, copyMask)')
f('OverwriteChannelsWithPixel_ARGB16U', 'the_pixel:UnsafePointer<UInt16>!, src:B, dest:B, copyMask:UInt8', 'let new = tint(the_pixel, 4); return copy(src, dest, 8) { a, b, _ in var p = read(Word.self, 4, a); for i in 0..<4 where copyMask & (8 >> UInt8(i)) != 0 { p[i] = new[i] }; write(Word.self, 4, p, b) }')
for k, t, c in (('Planar8', 'Pixel_8', 'Byte'), ('Planar16U', 'Pixel_16U', 'Word'), ('Planar16S', 'Pixel_16S', 'Signed'), ('Planar16F', 'Pixel_16F', 'Half'), ('PlanarF', 'Pixel_F', 'Single')): f(f'OverwriteChannelsWithScalar_{k}', f'scalar:{t}, dest:B', f'fill({c}.self, 1, dest, tint(scalar{"" if c != "Signed" else ""}))')
f('PermuteChannels_ARGB16F', f'{SD}, permuteMap:UnsafePointer<UInt8>', 'let map = order(permuteMap); return copy(src, dest, 8) { a, b, _ in let p = a.loadUnaligned(as: SIMD4<UInt16>.self); b.storeBytes(of: SIMD4(p[map[0]], p[map[1]], p[map[2]], p[map[3]]), as: SIMD4<UInt16>.self) }')
for k, t, c in (('ARGB8888', 'UInt8', 'Byte'), ('ARGB16U', 'UInt16', 'Word'), ('ARGBFFFF', 'Float', 'Single')): f(f'PermuteChannelsWithMaskedInsert_{k}', f'{SD}, permuteMap:UnsafePointer<UInt8>, copyMask:UInt8, backgroundColor:UnsafePointer<{t}>', f'masked({P[k]}.self, {P[k]}.self, src, dest, permuteMap, copyMask, tint(backgroundColor, 4))')
open('Sources/Accelerate/MoreImageFunctions.swift', 'w').write('\n'.join(out) + '\n')
