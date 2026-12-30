"""Writes Sources/Accelerate/PixelBufferFunctions.swift: the operations of vImage.PixelBuffer for each pixel format, on top of vImage's C functions.
usage: python3 -B scripts/pixel_buffer.py   (from the frameworks folder)"""
# format: C name, component, pixel, channels
F = {
 'Planar8': ('Planar8', 'UInt8', 'Pixel_8', 1), 'Planar16U': ('Planar16U', 'UInt16', 'Pixel_16U', 1), 'Planar16F': ('Planar16F', 'UInt16', 'Pixel_16F', 1), 'PlanarF': ('PlanarF', 'Float', 'Pixel_F', 1),
 'Interleaved8x2': ('CbCr8', 'UInt8', 'Pixel_88', 2), 'Interleaved8x3': ('RGB888', 'UInt8', None, 3), 'Interleaved8x4': ('ARGB8888', 'UInt8', 'Pixel_8888', 4),
 'Interleaved16Ux2': ('CbCr16U', 'UInt16', 'Pixel_16U16U', 2), 'Interleaved16Ux4': ('ARGB16U', 'UInt16', 'Pixel_ARGB_16U', 4), 'Interleaved16Fx2': ('CbCr16F', 'UInt16', 'Pixel_16F16F', 2), 'Interleaved16Fx4': ('ARGB16F', 'UInt16', 'Pixel_ARGB_16F', 4),
 'InterleavedFx2': (None, 'Float', 'Pixel_FF', 2), 'InterleavedFx3': ('RGBFFF', 'Float', None, 3), 'InterleavedFx4': ('ARGBFFFF', 'Float', 'Pixel_FFFF', 4)}
MULTI = {'Planar8x2': 'Planar8', 'Planar8x3': 'Planar8', 'Planar8x4': 'Planar8', 'PlanarFx2': 'PlanarF', 'PlanarFx3': 'PlanarF', 'PlanarFx4': 'PlanarF'}
COUNT = {k: int(k[-1]) for k in MULTI}
out = ['import CoreGraphics', 'import Foundation', 'import simd', '', '// Written by scripts/pixel_buffer.py. The operations of vImage.PixelBuffer for each pixel format.', '']
body = {f: [] for f in list(F) + list(MULTI)}
P = 'vImage.PixelBuffer'
def add(f, s): body[f].append(s)
def ground(f):
    """background: C argument for a color `c`, given as a wrapper around the call"""
    c, comp, px, n = F[f]
    return n == 1
def colored(f, call, color='color', zero=None):
    """A call with the color's place marked @"""
    c, comp, px, n = F[f]
    if n == 1: return 'let c = %s ?? 0; ' % color + call.replace('@', 'c')
    z = '(' + ', '.join(['0'] * n) + ')'
    return 'let c: %s = %s ?? %s; components(c, %s.self) { back in %s }' % (px, color, z, comp, call.replace('@', 'back'))
HALF = {'Planar16F', 'Interleaved16Fx2', 'Interleaved16Fx4'}
def h(f): return 'useFloat16Accumulator: Bool = false, ' if f in HALF else ''
D = 'destination: ' + P + '<Format>'
geo = ['Planar8', 'Planar16F', 'PlanarF', 'Interleaved8x4', 'Interleaved16Ux4', 'Interleaved16Fx2', 'Interleaved16Fx4', 'InterleavedFx4']
for f in geo:
    c, comp, px, n = F[f]
    add(f, f'  /// Without a background, the edges go on.\n  public func rotate(_ rotation: vImage.Rotation, backgroundColor: {px}? = nil, {h(f)}{D}) {{\n    let (quarter, angle) = rotation.turn, flags: vImage_Flags = backgroundColor == nil ? 8 : 4\n    ' + colored(f, f'if let quarter {{ each(destination, sameSize: false) {{ vImageRotate90_{c}($0, $1, quarter, @, quarter % 2 == 1 || backgroundColor != nil ? 4 : flags) }} }} else {{ each(destination, sameSize: false) {{ vImageRotate_{c}($0, $1, nil, angle, @, flags) }} }}', 'backgroundColor') + '\n  }')
    add(f, f'  public func transform(_ transform: CGAffineTransform, backgroundColor: {px}? = nil, {h(f)}{D}) {{ var t = vImage_AffineTransform_Double(a: Double(transform.a), b: Double(transform.b), c: Double(transform.c), d: Double(transform.d), tx: Double(transform.tx), ty: Double(transform.ty)); let flags: vImage_Flags = backgroundColor == nil ? 8 : 4; ' + colored(f, f'each(destination, sameSize: false) {{ vImageAffineWarpD_{c}($0, $1, nil, &t, @, flags) }}', 'backgroundColor') + ' }')
for f in ['Planar8', 'Planar16U', 'Planar16F', 'PlanarF', 'Interleaved8x2', 'Interleaved8x4', 'Interleaved16Ux2', 'Interleaved16Ux4', 'Interleaved16Fx2', 'Interleaved16Fx4', 'InterleavedFx4']:
    c, comp, px, n = F[f]
    add(f, f'  public func scale({h(f)}{D}) {{ each(destination, sameSize: false) {{ vImageScale_{c}($0, $1, nil, 32) }} }}')
    T = '' if f in ('Planar16U', 'Interleaved8x2') else '<T: BinaryFloatingPoint>'; t = 'T' if T else 'Float'
    add(f, f'  public func shear{T}(direction: vImage.ShearDirection, translate: {t}, slope: {t}, resamplingFilter: ResamplingFilter, backgroundColor: {px}? = nil, {h(f)}{D}) {{\n    let flags: vImage_Flags = backgroundColor == nil ? 8 : 4, move = Float(translate), slope = Float(slope)\n    ' + colored(f, f'each(destination, sameSize: false) {{ direction == .horizontal ? vImageHorizontalShear_{c}($0, $1, 0, 0, move, slope, resamplingFilter, @, flags) : vImageVerticalShear_{c}($0, $1, 0, 0, move, slope, resamplingFilter, @, flags) }}', 'backgroundColor') + '\n  }')
for f in ['Planar8', 'Planar16U', 'Planar16F', 'PlanarF', 'Interleaved8x4', 'Interleaved16Ux4', 'Interleaved16Fx2', 'Interleaved16Fx4', 'InterleavedFx4']:
    c = F[f][0]; add(f, f'  public func reflect(over axis: vImage.ReflectionAxis, {D}) {{ each(destination) {{ axis == .horizontal ? vImageHorizontalReflect_{c}($0, $1, 0) : vImageVerticalReflect_{c}($0, $1, 0) }} }}')
for f in ['Planar8', 'Planar16U', 'Planar16F', 'Interleaved8x4', 'Interleaved16Ux4', 'Interleaved16Fx4']:
    c, comp, px, n = F[f]
    call = f'each(destination, sameSize: false) {{ vImagePerspectiveWarp_{c}($0, $1, nil, &t, interpolation.number, @, 4) }}'
    if n > 1: call = call.replace('@', 'UnsafeMutablePointer(mutating: back)')
    add(f, f'  public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation, backgroundColor: {px}, {D}) {{ var t = transform; let color: {px}? = backgroundColor; ' + colored(f, call) + ' }')
# Convolution
for f, k in [('Planar8', 'Int16'), ('Interleaved8x4', 'Int16'), ('Planar16F', 'Float'), ('PlanarF', 'Float'), ('Interleaved16Fx4', 'Float'), ('InterleavedFx4', 'Float')]:
    c, comp, px, n = F[f]
    if k == 'Int16': a, call = 'divisor: Int32? = nil, bias: Int32? = nil, ', 'divisor ?? max(kernel.values.reduce(0) { $0 + Int32($1) }, 1), bias ?? 0, '
    else: a, call = 'bias: Float? = nil, ', 'bias ?? 0, '
    add(f, f'  public func convolve(with kernel: vImage.ConvolutionKernel2D<{k}>, {a}edgeMode: vImage.EdgeMode<{px}>, {h(f)}{D}) {{ ' + colored(f, f'each(destination) {{ vImageConvolveWithBias_{c}($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), {call}@, edgeMode.flag) }}', 'edgeMode.color') + ' }')
f = 'Interleaved8x4'
add(f, f'  public func convolve(with kernel: vImage.ConvolutionKernel2D<Float>, bias: Float? = nil, edgeMode: vImage.EdgeMode<Pixel_8888>, {D}) {{ ' + colored(f, 'each(destination) { vImageConvolveFloatKernel_ARGB8888($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), bias ?? 0, @, edgeMode.flag) }', 'edgeMode.color') + ' }')
K = 'vImage.ConvolutionKernel2D<Int16>'
add(f, f'''  /// A kernel for each channel. They have to be equally large.
  public func convolve(with kernels: ({K}, {K}, {K}, {K}), divisors: (Int32, Int32, Int32, Int32)? = nil, biases: (Int32, Int32, Int32, Int32) = (0, 0, 0, 0), edgeMode: vImage.EdgeMode<Pixel_8888>, {D}) {{
    let all = [kernels.0, kernels.1, kernels.2, kernels.3], h = all[0].height, w = all[0].width; precondition(all.allSatisfy {{ $0.height == h && $0.width == w }}, "The kernels have different sizes")
    let d = divisors.map {{ [$0.0, $0.1, $0.2, $0.3] }} ?? all.map {{ max($0.values.reduce(0) {{ $0 + Int32($1) }}, 1) }}, b = [biases.0, biases.1, biases.2, biases.3], n = Int(w * h), flat = all.flatMap(\\.values)
    ''' + colored(f, 'flat.withUnsafeBufferPointer { v in var p: [UnsafePointer<Int16>?] = (0..<4).map { v.baseAddress! + $0 * n }; each(destination) { vImageConvolveMultiKernel_ARGB8888($0, $1, nil, 0, 0, &p, UInt32(h), UInt32(w), d, b, @, edgeMode.flag) } }', 'edgeMode.color') + '\n  }')
for f in ['Planar8', 'Interleaved8x4']:
    c, comp, px, n = F[f]
    for w in ['box', 'tent']:
        W = w.capitalize(); add(f, f'  public func {w}Convolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<{px}>, {D}) {{ ' + colored(f, f'each(destination) {{ vImage{W}Convolve_{c}($0, $1, nil, 0, 0, UInt32(kernelSize.height), UInt32(kernelSize.width), @, edgeMode.flag) }}', 'edgeMode.color') + ' }')
        add(f, f'  public func {w}Convolved(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<{px}>) -> {P}<Format> {{ let out = Self(size: size); {w}Convolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: out); return out }}')
for m in ['Planar8x2', 'Planar8x3', 'Planar8x4']:
    for w in ['box', 'tent']: add(m, f'  public func {w}Convolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, {D}) {{ for (a, b) in zip(parts, destination.parts) {{ a.{w}Convolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: b) }} }}')
for f in ['Planar8', 'Planar16U', 'Planar16F', 'PlanarF', 'Interleaved8x4']:
    c, comp, px, n = F[f]; back = 'UInt16(@)' if f == 'Planar8' else '@'
    add(f, f'  public func separableConvolve(horizontalKernel: [Float], verticalKernel: [Float], bias: Float = 0, edgeMode: vImage.EdgeMode<{px}>, {h(f)}{D}) {{ ' + colored(f, f'each(destination) {{ vImageSepConvolve_{c}($0, $1, nil, 0, 0, horizontalKernel, UInt32(horizontalKernel.count), verticalKernel, UInt32(verticalKernel.count), bias, {back}, edgeMode.flag) }}', 'edgeMode.color') + ' }')
for f in ['Planar8', 'PlanarF', 'Interleaved8x4', 'InterleavedFx4']:
    c, comp, px, n = F[f]
    add(f, f'''  public func applyMorphology(operation: vImage.MorphologyOperation<{comp}>, {D}) {{
    let w = operation.width, h = operation.height
    each(destination) {{ switch operation {{ case .dilate(let e): vImageDilate_{c}($0, $1, 0, 0, e.values, h, w, 0); case .erode(let e): vImageErode_{c}($0, $1, 0, 0, e.values, h, w, 0); case .maximize: vImageMax_{c}($0, $1, nil, 0, 0, h, w, 0); case .minimize: vImageMin_{c}($0, $1, nil, 0, 0, h, w, 0) }} }}
  }}''')
for m, p in MULTI.items(): add(m, f'  public func applyMorphology(operation: vImage.MorphologyOperation<{F[p][1]}>, {D}) {{ for (a, b) in zip(parts, destination.parts) {{ a.applyMorphology(operation: operation, destination: b) }} }}')
# Histograms
add('Planar8', '''  func counts() -> [vImagePixelCount] { var h = [vImagePixelCount](repeating: 0, count: 256); own { vImageHistogramCalculation_Planar8($0, &h, 0) }; return h }
  func specify(_ h: [vImagePixelCount], _ d: Self) { each(d) { vImageHistogramSpecification_Planar8($0, $1, h, 0) } }''')
add('PlanarF', '''  func counts(_ n: Int) -> [vImagePixelCount] { var h = [vImagePixelCount](repeating: 0, count: n); own { vImageHistogramCalculation_PlanarF($0, &h, UInt32(n), 0, 1, 0) }; return h }
  func specify(_ h: [vImagePixelCount], _ d: Self) { each(d) { vImageHistogramSpecification_PlanarF($0, $1, nil, h, UInt32(h.count), 0, 1, 0) } }''')
for w, C in [('equalizeHistogram', 'Equalization'), ('contrastStretch', 'ContrastStretch')]:
    for f in ['Planar8', 'Interleaved8x4']: add(f, f'  public func {w}({D}) {{ each(destination) {{ vImage{C}_{F[f][0]}($0, $1, 0) }} }}')
    for f in ['PlanarF', 'InterleavedFx4']: add(f, f'  public func {w}(binCount: Int, {D}) {{ each(destination) {{ vImage{C}_{F[f][0]}($0, $1, nil, UInt32(binCount), 0, 1, 0) }} }}')
    for m, p in MULTI.items():
        a, b = ('binCount: Int, ', 'binCount: binCount, ') if p == 'PlanarF' else ('', '')
        add(m, f'  public func {w}({a}{D}) {{ for (a, b) in zip(parts, destination.parts) {{ a.{w}({b}destination: b) }} }}')
for f, w in [('Interleaved8x4', '8888'), ('Interleaved8x3', '888'), ('Planar8x4', '8888'), ('Planar8x3', '888'), ('InterleavedFx4', 'FFFF'), ('InterleavedFx3', 'FFF'), ('PlanarFx4', 'FFFF'), ('PlanarFx3', 'FFF')]:
    n = len(w); planar = f in MULTI; flt = 'F' in w; src = 'parts' if planar else 'planar()'
    a, b, pre = ('binCount: Int', 'binCount', 'binCount: binCount, ') if flt else ('', '', '')
    vals = ', '.join(f'h[{i}]' for i in range(n)); off = 1 if flt else 0
    add(f, f'  public func histogram({a}) -> Histogram{w} {{ let h = {src}.map {{ $0.counts({b}) }}; return ({pre}{vals}) }}')
    hs = ', '.join(f'histogram.{i + off}' for i in range(n))
    add(f, f'  public func specifyHistogram(_ histogram: Histogram{w}, {D}) {{ let h = [{hs}]; ' + (f'for (i, (a, b)) in zip(parts, destination.parts).enumerated() {{ a.specify(h[i], b) }} }}' if planar else f'let all = planar(); for (a, h) in zip(all, h) {{ a.specify(h, a) }}; destination.join(all) }}'))
for f in ['Interleaved8x3', 'Interleaved8x4', 'InterleavedFx3', 'InterleavedFx4']:
    p = 'Planar8' if '8x' in f else 'PlanarF'; add(f, f'  private func planar() -> [{P}<vImage.{p}>] {{ let out = (0..<{F[f][3]}).map {{ _ in {P}<vImage.{p}>(size: size) }}; split(out); return out }}')
# Channels
for f in F:
    c, comp, px, n = F[f]
    if n == 1: continue
    half = 'F' in f and '16F' in f; p = {'UInt8': 'Planar8', 'Float': 'PlanarF'}.get(comp) or ('Planar16F' if half else 'Planar16U')
    add(f, f'  public func deinterleave(planarDestinationBuffers: [{P}<vImage.{p}>]) {{ split(planarDestinationBuffers) }}')
    add(f, f'  public func interleave(planarSourceBuffers: [{P}<vImage.{p}>]) {{ join(planarSourceBuffers) }}')
    if p != 'Planar16F':
        add(f, f'  public init(planarBuffers: [{P}<vImage.{p}>]) {{ self.init(size: planarBuffers[0].size); join(planarBuffers) }}')
        add(f, f'  public func planarBuffers() -> [{P}<vImage.{p}>] {{ let out = (0..<{n}).map {{ _ in {P}<vImage.{p}>(size: size) }}; split(out); return out }}')
        add(f, f'  public func extractChannel(at channelIndex: Int, destination: {P}<vImage.{p}>) {{ precondition((0..<{n}).contains(channelIndex), "There is no such channel"); pick(destination, [channelIndex], full: 0) }}')
    m = ('Planar8x%d' if comp == 'UInt8' else 'PlanarFx%d') % n
    if comp in ('UInt8', 'Float') and n > 2:
        add(f, f'  public func deinterleave(destination: {P}<vImage.{m}>) {{ split(destination.parts) }}')
        add(m, f'  public func interleave(destination: {P}<vImage.{f}>) {{ destination.join(parts) }}')
        add(m, f'  public init(interleavedBuffer: {P}<vImage.{f}>) {{ self.init(size: interleavedBuffer.size); interleavedBuffer.split(parts) }}')
    if n >= 3:
        args = ', '.join(['UInt8'] * n); full = {'UInt8': '255', 'Float': '1', 'UInt16': '65535'}[comp]
        add(f, f'  public func permuteChannels(to permuteMap: ({args}), {D}) {{ pick(destination, [' + ', '.join(f'Int(permuteMap.{i})' for i in range(n)) + f'], full: {full}) }}')
MASK = 'channels.reduce(UInt8(0)) { $0 | 8 >> $1 }'
for f in ['Interleaved8x4', 'InterleavedFx4', 'Interleaved16Ux4']:
    c, comp, px, n = F[f]; planar = {'UInt8': 'Planar8', 'Float': 'PlanarF', 'UInt16': None}[comp]
    add(f, f'  /// The numbers of the channels to replace, from 0 to 3\n  public func overwriteChannels(_ channels: [UInt8], withPixel pixel: {px}, {D}) {{ let mask = {MASK}; components(pixel, {comp}.self) {{ p in each(destination) {{ vImageOverwriteChannelsWithPixel_{c}(p, $0, $1, mask, 0) }} }} }}')
    if planar:
        add(f, f'  public func overwriteChannels(_ channels: [UInt8], withScalar scalar: {F[planar][2]}, {D}) {{ let mask = {MASK}; each(destination) {{ vImageOverwriteChannelsWithScalar_{c}(scalar, $0, $1, mask, 0) }} }}')
        add(f, f'  public func overwriteChannels(_ channels: [UInt8], withPlanarBuffer planarBuffer: {P}<vImage.{planar}>, {D}) {{ let mask = {MASK}; var new = planarBuffer.planes[0]; each(destination) {{ vImageOverwriteChannels_{c}(&new, $0, $1, mask, 0) }} }}')
        add(f, f'  public func overwriteChannels(_ channels: [UInt8], withInterleavedBuffer interleavedBuffer: {P}<Format>, {D}) {{ let mask = {MASK}; var new = interleavedBuffer.planes[0]; each(destination) {{ vImageSelectChannels_{c}(&new, $0, $1, mask, 0) }} }}')
for f in ['Planar8', 'Planar16F', 'PlanarF', 'Planar16U']: add(f, f'  public func overwriteChannels(withScalar scalar: {F[f][2]}) {{ own {{ vImageOverwriteChannelsWithScalar_{f}(scalar, $0, 0) }} }}')
# Conversions between depths
same = {1: ['Planar8', 'Planar16U', 'Planar16F', 'PlanarF'], 2: ['Interleaved8x2', 'Interleaved16Ux2', 'Interleaved16Fx2', 'InterleavedFx2'], 3: ['Interleaved8x3', 'InterleavedFx3'], 4: ['Interleaved8x4', 'Interleaved16Ux4', 'Interleaved16Fx4', 'InterleavedFx4']}
for fs in same.values():
    for a in fs:
        for b in fs:
            if a != b: add(a, f'  public func convert(to destination: {P}<vImage.{b}>) {{ map(destination) {{ $0 }} }}')
for m, p in MULTI.items():
    q = m.replace('Planar8', 'PlanarF') if p == 'Planar8' else m.replace('PlanarF', 'Planar8')
    add(m, f'  public func convert(to destination: {P}<vImage.{q}>) {{ for (a, b) in zip(parts, destination.parts) {{ a.map(b) {{ $0 }} }} }}')
for a, b in [('Interleaved8x4', 'Interleaved8x3'), ('InterleavedFx4', 'InterleavedFx3')]:
    c, comp, px, n = F[a]; suffix = 'RGB888' if comp == 'UInt8' else 'RGBFFF'; back = {'UInt8': 'ARGB8888', 'Float': 'ARGBFFFF'}[comp]
    add(a, f'  /// Without its alpha\n  public func convert(to destination: {P}<vImage.{b}>, channelOrdering: vImage.ChannelOrdering) {{ pick(destination, channelOrdering == .ARGB ? [1, 2, 3] : [0, 1, 2], full: 0) }}')
    add(b, f'  /// The alpha is full.\n  public func convert(to destination: {P}<vImage.{a}>, channelOrdering: vImage.ChannelOrdering) {{ pick(destination, channelOrdering == .ARGB ? [nil, 0, 1, 2] : [0, 1, 2, nil], full: {"255" if comp == "UInt8" else "1"}) }}')
    r = back.replace('ARGB', 'RGBA')
    add(a, f'  /// Puts the picture on a color. The color has its channels in the picture\'s order.\n  public func flatten(channelOrdering: vImage.ChannelOrdering, backgroundColor: {px}, isPremultiplied: Bool, destination: {P}<vImage.{b}>) {{\n    let c = backgroundColor, color = [c.0, c.1, c.2, c.3]\n    each(destination) {{ channelOrdering == .ARGB ? vImageFlatten_{back}To{suffix}($0, $1, color, isPremultiplied, 0) : vImageFlatten_{r}To{suffix}($0, $1, color, isPremultiplied, 0) }}\n  }}')
add('Interleaved8x4', f'''  /// From video with a plane of brightness and one of colors. The alpha comes first and is full.
  public func convert(lumaSource: {P}<vImage.Planar8>, chromaSource: {P}<vImage.Interleaved8x2>, conversionInfo: vImage_YpCbCrToARGB) {{ var info = conversionInfo, color = chromaSource.planes[0]; lumaSource.each(self) {{ vImageConvert_420Yp8_CbCr8ToARGB8888($0, &color, $1, &info, nil, 255, 0) }} }}
  public init(lumaSource: {P}<vImage.Planar8>, chromaSource: {P}<vImage.Interleaved8x2>, conversionInfo: vImage_YpCbCrToARGB) {{ self.init(size: lumaSource.size); convert(lumaSource: lumaSource, chromaSource: chromaSource, conversionInfo: conversionInfo) }}''')
# Alpha
for f in ['Interleaved8x4', 'InterleavedFx4', 'Interleaved16Ux4']:
    c = F[f][0]
    for w in ['premultiply', 'unpremultiply']:
        W = w[0].upper() + w[1:]; r = c.replace('ARGB', 'RGBA'); add(f, f'  /// In place\n  public func {w}(channelOrdering: vImage.ChannelOrdering) {{ own {{ channelOrdering == .ARGB ? vImage{W}Data_{c}($0, $0, 0) : vImage{W}Data_{r}($0, $0, 0) }} }}')
for w in ['premultiply', 'unpremultiply']:
    W = w[0].upper() + w[1:]; add('Interleaved16Fx4', f'  /// In place, with the alpha last\n  public func {w}() {{ own {{ vImage{W}Data_RGBA16F($0, $0, 0) }} }}')
    for f in ['Planar8', 'PlanarF']: add(f, f'  /// In place\n  public func {w}(alpha: {P}<Format>) {{ var a = alpha.planes[0]; own {{ vImage{W}Data_{f}($0, &a, $0, 0) }} }}')
for f in ['Interleaved8x4', 'InterleavedFx4']:
    c, comp, px, n = F[f]
    add(f, f'''  /// Puts the top layer on this one. The alpha comes first.
  public func alphaComposite(_ mode: vImage.CompositeMode<{F['Planar8' if comp == 'UInt8' else 'PlanarF'][2]}>, topLayer: {P}<Format>, {D}) {{
    var top = topLayer.planes[0]; precondition(topLayer.size == size, "The layers have different sizes")
    each(destination) {{ switch mode {{ case .nonpremultiplied: vImageAlphaBlend_{c}(&top, $0, $1, 0); case .premultiplied: vImagePremultipliedAlphaBlend_{c}(&top, $0, $1, 0); case .nonpremultipliedToPremultiplied: vImageAlphaBlend_NonpremultipliedToPremultiplied_{c}(&top, $0, $1, 0); case .premultipliedWithConstantAlpha(let a): vImagePremultipliedConstAlphaBlend_{c}(&top, a, $0, $1, 0) }} }}
  }}''')
add('Interleaved8x4', f'''  /// The alpha comes last.
  public func premultipliedAlphaBlend(_ mode: vImage.BlendMode, topLayer: {P}<Format>, {D}) {{
    var top = topLayer.planes[0]; precondition(topLayer.size == size, "The layers have different sizes")
    each(destination) {{ switch mode {{ case .darken: vImagePremultipliedAlphaBlendDarken_RGBA8888(&top, $0, $1, 0); case .lighten: vImagePremultipliedAlphaBlendLighten_RGBA8888(&top, $0, $1, 0); case .multiply: vImagePremultipliedAlphaBlendMultiply_RGBA8888(&top, $0, $1, 0); case .screen: vImagePremultipliedAlphaBlendScreen_RGBA8888(&top, $0, $1, 0) }} }}
  }}''')
for f in ['Planar8', 'Planar16U', 'Interleaved8x4', 'Interleaved16Ux4']:
    c, comp, px, n = F[f]
    body_ = f'own {{ vImageFloodFill_{c}($0, nil, x, y, @, connectivity.number, 0) }}'
    if n > 1: body_ = body_.replace('@', 'UnsafeMutablePointer(mutating: back)')
    add(f, f'  public func floodFill(from seed: CGPoint, newColor: {px}, connectivity: vImage.FloodFillConnectivity) {{ let x = UInt(seed.x), y = UInt(seed.y), color: {px}? = newColor; ' + colored(f, body_) + ' }')
# Numbers
flt = ['PlanarF', 'InterleavedFx2', 'InterleavedFx3', 'InterleavedFx4']
bytes_ = {'PlanarF': 'Planar8', 'InterleavedFx2': 'Interleaved8x2', 'InterleavedFx3': 'Interleaved8x3', 'InterleavedFx4': 'Interleaved8x4'}
for f in flt:
    add(f, f'  public func clip(to range: ClosedRange<Float>, {D}) {{ map(destination) {{ min(max($0, range.lowerBound), range.upperBound) }} }}')
    add(f, f'  /// 1 where a value is above the threshold, and 0 elsewhere\n  public func colorThreshold(_ threshold: Float, {D}) {{ map(destination) {{ $0 > threshold ? 1 : 0 }} }}')
    add(f, f'  public func linearInterpolate(bufferB: {P}<Format>, interpolationConstant: Float, {D}) {{ mix(bufferB, interpolationConstant, destination) }}')
    b = bytes_[f]
    for s, d in [(f, f), (b, f), (f, b)]: add(s, f'  public func applyGamma(_ gamma: vImage.Gamma, ' + (f'destination: {P}<vImage.{d}>) {{' if s != b or d != b else '') + ' map(destination) { gamma($0) } }')
    add(b, f'  /// The intermediate buffer isn\'t needed here.\n  public func applyGamma(_ gamma: vImage.Gamma, intermediateBuffer: {P}<vImage.{f}>? = nil, destination: {P}<vImage.{b}>) {{ map(destination) {{ gamma($0) }} }}')
    for s, d in [(f, f), (b, f), (f, b), (b, b)]: add(s, f'  public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: {P}<vImage.{d}>) {{ map(destination, polynomial(coefficientSegments, boundaries)) }}')
for f in ['Planar8', 'Interleaved8x2', 'Interleaved8x3', 'Interleaved8x4']: add(f, f'  public func linearInterpolate(bufferB: {P}<Format>, interpolationConstant: Float, {D}) {{ mix(bufferB, interpolationConstant, destination) }}')
E1 = 'linearParameters: (scale: Float, bias: Float), exponentialParameters: (scale: Float, preBias: Float, gamma: Float, postBias: Float)'
add('PlanarF', f'''  /// scale * value + bias below the boundary, and (scale * value + preBias)^gamma + postBias from there on
  public func applyGamma({E1}, boundary: Float, {D}) {{ let l = linearParameters, e = exponentialParameters; map(destination) {{ $0 < boundary ? l.scale * $0 + l.bias : powf(max(e.scale * $0 + e.preBias, 0), e.gamma) + e.postBias }} }}''')
add('Planar8', f'''  /// scale * value + bias below the boundary, and (scale * value + preBias)^gamma + postBias from there on
  public func applyGamma({E1}, boundary: Pixel_8, {D}) {{ let l = linearParameters, e = exponentialParameters, edge = Float(boundary) / 255; map(destination) {{ $0 < edge ? l.scale * $0 + l.bias : powf(max(e.scale * $0 + e.preBias, 0), e.gamma) + e.postBias }} }}''')
add('Planar8', f'''  public func applyLookup(_ lookupTable: [Pixel_8], destination: {P}<vImage.Planar8>) {{ precondition(lookupTable.count >= 256, "The table needs 256 entries"); each(destination) {{ vImageTableLookUp_Planar8($0, $1, lookupTable, 0) }} }}
  public func applyLookup(_ lookupTable: [Pixel_16U], destination: {P}<vImage.Planar16U>) {{ precondition(lookupTable.count >= 256, "The table needs 256 entries"); each(destination) {{ vImageLookupTable_Planar8toPlanar16($0, $1, lookupTable, 0) }} }}
  public func applyLookup(_ lookupTable: [Pixel_F], destination: {P}<vImage.PlanarF>) {{ precondition(lookupTable.count >= 256, "The table needs 256 entries"); each(destination) {{ vImageLookupTable_Planar8toPlanarF($0, $1, lookupTable, 0) }} }}
  /// Each entry has its color in the last three of its numbers.
  public func applyLookup(_ lookupTable: [Pixel_8888], destination: {P}<vImage.Interleaved8x3>) {{ colors(lookupTable.map {{ ($0.1, $0.2, $0.3) }}, destination) }}
  /// Each entry has its color in the first three of its numbers.
  public func applyLookup(_ lookupTable: [Pixel_FFFF], destination: {P}<vImage.InterleavedFx3>) {{ colors(lookupTable.map {{ ($0.0, $0.1, $0.2) }}, destination) }}
  private func colors<C, D: StaticPixelFormat>(_ table: [(C, C, C)], _ d: {P}<D>) {{ precondition(table.count >= 256, "The table needs 256 entries"); each(d) {{ a, b in for y in 0..<Int(a.pointee.height) {{ let p = a.pointee.data + y * a.pointee.rowBytes, q = (b.pointee.data + y * b.pointee.rowBytes).assumingMemoryBound(to: C.self); for x in 0..<Int(a.pointee.width) {{ let c = table[Int(p.load(fromByteOffset: x, as: UInt8.self))]; q[3 * x] = c.0; q[3 * x + 1] = c.1; q[3 * x + 2] = c.2 }} }}; return 0 }} }}''')
add('Planar16U', f'  public func applyLookup(_ lookupTable: [Pixel_16U], destination: {P}<vImage.Planar16U>) {{ precondition(lookupTable.count >= 65536, "The table needs 65,536 entries"); each(destination) {{ vImageLookupTable_Planar16($0, $1, lookupTable, 0) }} }}')
add('PlanarF', f'''  /// Values between two entries are interpolated.
  public func applyLookup(_ lookupTable: [Pixel_F], destination: {P}<vImage.PlanarF>) {{ each(destination) {{ vImageInterpolatedLookupTable_PlanarF($0, $1, lookupTable, UInt(lookupTable.count), 1, 0, 0) }} }}''')
add('Interleaved8x4', f'''  /// Channels without a table stay.
  public func applyLookup(alphaTable: [Pixel_8]?, redTable: [Pixel_8]?, greenTable: [Pixel_8]?, blueTable: [Pixel_8]?, destination: {P}<vImage.Interleaved8x4>) {{
    let same = (0...255).map(UInt8.init), a = alphaTable ?? same, r = redTable ?? same, g = greenTable ?? same, b = blueTable ?? same; each(destination) {{ vImageTableLookUp_ARGB8888($0, $1, a, r, g, b, 0) }}
  }}''')
# Matrices: rows are the channels of the source, columns those of the destination.
f4, i4 = '(Float, Float, Float, Float)', '(Int, Int, Int, Int)'
list4 = lambda n: f'[{n}.0, {n}.1, {n}.2, {n}.3]'
add('InterleavedFx4', f'''  public func multiply(by matrix: {f4}, preBias: {f4} = (0, 0, 0, 0), postBias: Float = 0, destination: {P}<vImage.PlanarF>) {{ each(destination) {{ vImageMatrixMultiply_ARGBFFFFToPlanarF($0, $1, {list4('matrix')}, {list4('preBias')}, postBias, 0) }} }}
  /// The matrix has a row for each channel of the source, one row after the other.
  public func multiply<Matrix: AccelerateMatrixBuffer>(by matrix: Matrix, preBias: {f4} = (0, 0, 0, 0), postBias: {f4} = (0, 0, 0, 0), destination: {P}<vImage.InterleavedFx4>) where Matrix.Element == Float {{ let m = entries(matrix, 4, 4); each(destination) {{ vImageMatrixMultiply_ARGBFFFF($0, $1, m, {list4('preBias')}, {list4('postBias')}, 0) }} }}
  /// The columns of the matrix are what each channel of the source becomes.
  public func multiply(by matrix: simd_float4x4, preBias: {f4} = (0, 0, 0, 0), postBias: {f4} = (0, 0, 0, 0), destination: {P}<vImage.InterleavedFx4>) {{ let m = (0..<4).flatMap {{ c in (0..<4).map {{ matrix[c][$0] }} }}; each(destination) {{ vImageMatrixMultiply_ARGBFFFF($0, $1, m, {list4('preBias')}, {list4('postBias')}, 0) }} }}''')
add('Interleaved8x4', f'''  public func multiply(by matrix: {i4}, divisor: Int, preBias: {i4} = (0, 0, 0, 0), postBias: Int = 0, destination: {P}<vImage.Planar8>) {{ let m = {list4('matrix')}.map {{ Int16($0) }}, pre = {list4('preBias')}.map {{ Int16($0) }}; each(destination) {{ vImageMatrixMultiply_ARGB8888ToPlanar8($0, $1, m, Int32(divisor), pre, Int32(postBias), 0) }} }}
  public func multiply<Matrix: AccelerateMatrixBuffer>(by matrix: Matrix, divisor: Int, preBias: {i4} = (0, 0, 0, 0), postBias: {i4} = (0, 0, 0, 0), destination: {P}<vImage.Interleaved8x4>) where Matrix.Element == Int16 {{ let m = entries(matrix, 4, 4), pre = {list4('preBias')}.map {{ Int16($0) }}, post = {list4('postBias')}.map {{ Int32($0) }}; each(destination) {{ vImageMatrixMultiply_ARGB8888($0, $1, m, Int32(divisor), pre, post, 0) }} }}''')
add('PlanarF', f'  public func multiply(by value: Float, preBias: Float = 0, postBias: Float = 0, destination: {P}<vImage.PlanarF>) {{ map(destination) {{ ($0 + preBias) * value + postBias }} }}')
add('Planar8', f'  public func multiply(by value: Int, divisor: Int, preBias: Int = 0, postBias: Int = 0, destination: {P}<vImage.Planar8>) {{ let table = (0...255).map {{ v in UInt8(min(max((Double((v + preBias) * value + postBias) / Double(divisor)).rounded(), 0), 255)) }}; applyLookup(table, destination: destination) }}')
helpers = f'''
extension vImage_PerpsectiveTransform {{ public enum Interpolation: Sendable {{ case nearest, linear; var number: vImage_WarpInterpolation {{ self == .nearest ? kvImageInterpolationNearest : kvImageInterpolationLinear }} }} }}
extension {P} {{
  public typealias Histogram888 = ([vImagePixelCount], [vImagePixelCount], [vImagePixelCount])
  public typealias Histogram8888 = ([vImagePixelCount], [vImagePixelCount], [vImagePixelCount], [vImagePixelCount])
  public typealias HistogramFFF = (binCount: Int, [vImagePixelCount], [vImagePixelCount], [vImagePixelCount])
  public typealias HistogramFFFF = (binCount: Int, [vImagePixelCount], [vImagePixelCount], [vImagePixelCount], [vImagePixelCount])
}}
extension {P} where Format: StaticPixelFormat {{
  func mix(_ b: Self, _ t: Float, _ d: Self) {{
    precondition(b.size == size, "The buffers have different sizes"); let n = width * Format.channelCount, s = Format.bitCountPerComponent / 8, o = b.planes[0]
    each(d) {{ a, c in for y in 0..<Int(a.pointee.height) {{ let p = a.pointee.data + y * a.pointee.rowBytes, q = o.data + y * o.rowBytes, r = c.pointee.data + y * c.pointee.rowBytes; for i in 0..<n {{ let v = Format._read(p + i * s); Format._write(v + (Format._read(q + i * s) - v) * t, r + i * s) }} }}; return 0 }}
  }}
}}
extension {P} where Format: MultiplePlanePixelFormat {{
  /// Mixes the planes: the matrix has a row for each plane of the source and a column for each of the destination.
  public func multiply<Matrix: AccelerateMatrixBuffer, DestFormat: MultiplePlanePixelFormat>(by matrix: Matrix, preBias: [Float] = [], postBias: [Float] = [], destination: {P}<DestFormat>) where Matrix.Element == Float, Format.ComponentType == Float, DestFormat.ComponentType == Float {{
    let m = entries(matrix, planes.count, destination.planes.count); mixPlanes(destination.planes) {{ vImageMatrixMultiply_PlanarF($0, $1, UInt32(planes.count), UInt32(destination.planes.count), m, preBias.isEmpty ? nil : preBias, postBias.isEmpty ? nil : postBias, 0) }}
  }}
  public func multiply<Matrix: AccelerateMatrixBuffer, DestFormat: MultiplePlanePixelFormat>(by matrix: Matrix, divisor: Int, preBias: [Int] = [], postBias: [Int] = [], destination: {P}<DestFormat>) where Matrix.Element == Int16, Format.ComponentType == UInt8, DestFormat.ComponentType == UInt8 {{
    let m = entries(matrix, planes.count, destination.planes.count), pre = preBias.map {{ Int16($0) }}, post = postBias.map {{ Int32($0) }}; mixPlanes(destination.planes) {{ vImageMatrixMultiply_Planar8($0, $1, UInt32(planes.count), UInt32(destination.planes.count), m, Int32(divisor), pre.isEmpty ? nil : pre, post.isEmpty ? nil : post, 0) }}
  }}
  private func mixPlanes(_ to: [vImage_Buffer], _ body: (UnsafeMutablePointer<UnsafePointer<vImage_Buffer>?>, UnsafeMutablePointer<UnsafePointer<vImage_Buffer>?>) -> vImage_Error) {{
    precondition(to[0].width == planes[0].width && to[0].height == planes[0].height, "The buffers have different sizes")
    let error = planes.withUnsafeBufferPointer {{ a in to.withUnsafeBufferPointer {{ b in var p: [UnsafePointer<vImage_Buffer>?] = a.indices.map {{ a.baseAddress! + $0 }}, q: [UnsafePointer<vImage_Buffer>?] = b.indices.map {{ b.baseAddress! + $0 }}; return body(&p, &q) }} }}; precondition(error == 0, "vImage error \\(error)")
  }}
}}
/// The entries row after row
private func entries<M: AccelerateMatrixBuffer>(_ m: M, _ rows: Int, _ columns: Int) -> [M.Element] {{
  precondition(m.rowCount == rows && m.columnCount == columns, "The matrix has to have \\(rows) rows and \\(columns) columns"); return m.withUnsafeBufferPointer {{ p in (0..<rows).flatMap {{ r in (0..<columns).map {{ c in M.accelerateMatrixOrder == .rowMajor ? p[r * m.leadingDimension + c] : p[c * m.leadingDimension + r] }} }} }}
}}
/// Segments of polynomials: the first covers what is below the second boundary, the last what is above the one before the last.
private func polynomial(_ parts: [[Float]], _ edges: [Float]) -> (Float) -> Float {{
  precondition(!parts.isEmpty && edges.count == parts.count + 1, "There has to be one boundary more than segments"); return {{ x in let x = min(max(x, edges[0]), edges[edges.count - 1]); var i = 0; while i + 1 < parts.count, x >= edges[i + 1] {{ i += 1 }}; return parts[i].reversed().reduce(0) {{ $0 * x + $1 }} }}
}}

extension vImage {{
  /// Colors to colors, through a table with a dimension for each channel of the source
  public final class MultidimensionalLookupTable: @unchecked Sendable {{
    public enum InterpolationMethod: Sendable {{ case none, full, half; var number: vImage_InterpolationMethod {{ self == .half ? kvImageHalfInterpolation : self == .full ? kvImageFullInterpolation : kvImageNoInterpolation }} }}
    public let entryCountPerSourceChannel: [UInt8], sourceChannelCount: Int, destinationChannelCount: Int; private let table: vImage_MultidimensionalTable
    public init<T: AccelerateBuffer>(entryCountPerSourceChannel: [UInt8], destinationChannelCount: Int, data: T) where T.Element == UInt16 {{
      self.entryCountPerSourceChannel = entryCountPerSourceChannel; sourceChannelCount = entryCountPerSourceChannel.count; self.destinationChannelCount = destinationChannelCount; precondition(data.count >= entryCountPerSourceChannel.reduce(destinationChannelCount) {{ $0 * Int($1) }}, "The table has too few entries")
      var error = 0; table = data.withUnsafeBufferPointer {{ vImageMultidimensionalTable_Create($0.baseAddress!, UInt32(entryCountPerSourceChannel.count), UInt32(destinationChannelCount), entryCountPerSourceChannel, kvImageMDTableHint_Float, 0, &error) }}
    }}
    deinit {{ vImageMultidimensionalTable_Release(table) }}
    public func apply(sources: [{P}<PlanarF>], destinations: [{P}<PlanarF>], interpolation: InterpolationMethod) {{
      precondition(sources.count == sourceChannelCount && destinations.count == destinationChannelCount, "The numbers of buffers don't fit the table"); let a = sources.map {{ $0.planes[0] }}, b = destinations.map {{ $0.planes[0] }}; let error = vImageMultiDimensionalInterpolatedLookupTable_PlanarF(a, b, nil, table, interpolation.number, 0); precondition(error == 0, "vImage error \\(error)")
    }}
    public func apply<SrcFormat: MultiplePlanePixelFormat, DestFormat: MultiplePlanePixelFormat>(source: {P}<SrcFormat>, destination: {P}<DestFormat>, interpolation: InterpolationMethod) where SrcFormat.PlanarPixelFormat == PlanarF, DestFormat.PlanarPixelFormat == PlanarF {{ apply(sources: source.parts, destinations: destination.parts, interpolation: interpolation) }}
  }}
}}'''
for f, lines in body.items():
    out.append(f'extension {P} where Format == vImage.{f} {{'); out += lines; out += ['}', '']
open('Sources/Accelerate/PixelBufferFunctions.swift', 'w').write('\n'.join(out) + helpers + '\n')
print(sum(l.count('public func') for l in out), 'functions')
