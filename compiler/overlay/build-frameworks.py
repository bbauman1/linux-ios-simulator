#!/usr/bin/env python3
"""Adds the modules of frameworks/ to an overlay that has UIKit and SwiftUI (build-uikit.sh, build-swiftui.sh).

usage: SWIFTC=path UIKIT_LIB=dir RENDERING=dir overlay/build-frameworks.py OVERLAY_DIR [module...]
Works out the order from the imports, builds four modules at a time (JOBS=n), and goes on past failures: a module that
fails takes only the ones that import it along. Logs are in OVERLAY_DIR/tmp/frameworks. With module names, it builds those again,
and with +AVFoundation that module and everything it needs.
build-uikit.sh calls it with the word uikit, for the modules that `import UIKit` brings along; they are left out afterwards.
MACROS=dir says where the plugins with the macros of SwiftData, TipKit, FoundationModels and AppIntents are, if the compiler doesn't have them.
"""
import concurrent.futures as cf, glob, os, re, shlex, shutil, subprocess, sys
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here); import private, refs, share; root = os.path.dirname(os.path.dirname(here)); fw = root + '/frameworks'
out = os.path.realpath(sys.argv[1]); only = set(sys.argv[2:]); inc = out + '/include'; tmp = out + '/tmp/frameworks'; E = os.environ
flags = open(out + '/flags').read().split('\n')[:-1]
# In other modules of the overlay: Foundation, UIKit and SwiftUI bring these, or a script of their own builds them.
ELSEWHERE = {'MachO', 'CoreFoundation', 'Darwin', 'ObjectiveC', 'FoundationAdditions', 'UniformTypeIdentifiers', 'CoreGraphics', 'QuartzCore',
             'CoreTransferable', 'Symbols', 'Charts', 'Spatial', 'CoreData', '_CoreData_Combine', '_CoreData_SwiftUI'}
CLANG = ['clang', '-O2', '-fPIC', '-Wall', '-Wextra', '-Werror']
def script(name): return subprocess.run([f'{fw}/scripts/{name}.sh'], check=True, capture_output=True, text=True).stdout.strip()
def cobject(name, source, *more):
    subprocess.run([*CLANG, *more, '-c', f'{fw}/Sources/{source}', '-o', f'{tmp}/{name}.o'], check=True); return f'{tmp}/{name}.o'
def cmap(name): return ['-Xcc', f'-fmodule-map-file={fw}/Sources/{name}/module.modulemap']
def hide(): return ['-Xlinker', '-Bsymbolic', '-Xlinker', '--exclude-libs=ALL']
def renderer(): return ['-Xcc', f'-fmodule-map-file={E["RENDERING"]}/include/module.modulemap', '-L', E['RENDERING'] + '/lib', '-lsimrender']
def modules(*names):
    for n in names: shutil.copytree(f'{fw}/modules/{n}', f'{inc}/{n}', dirs_exist_ok=True)
def commoncrypto(crypto):
    modules('CommonCrypto'); d = f'{fw}/Sources/CommonCrypto'
    subprocess.run(['clang', '-O2', '-fPIC', '-shared', '-I', f'{fw}/modules', '-I', crypto + '/include', *(f'{d}/{f}' for f in os.listdir(d) if f.endswith('.c')), '-o',
                    f'{out}/lib/libCommonCrypto.so', '-Wl,-Bsymbolic', '-Wl,--exclude-libs,ALL', crypto + '/libCCryptoBoringSSL.a', '-lstdc++', '-lpthread'], check=True)
def simsound():
    modules('SimSound'); d = f'{fw}/Sources/SimSound'
    subprocess.run([*CLANG, '-shared', '-I', f'{fw}/modules', *(f'{d}/{f}' for f in os.listdir(d) if f.endswith('.c')), '-o', f'{out}/lib/libSimSound.so', '-lm', '-lpthread'], check=True)
def cryptokit():
    crypto = script('crypto'); commoncrypto(crypto)
    return ['@' + crypto + '/swift-flags', *hide(), crypto + '/libCryptoSupport.a', crypto + '/libCCryptoBoringSSL.a', '-lstdc++', *swift_files(crypto + '/CryptoKit')]
def security():
    crypto = script('crypto')
    return [*cmap('CSecurity'), cobject('security', 'CSecurity/security.c', '-fvisibility=hidden', '-I', crypto + '/include'), *hide(), crypto + '/libCCryptoBoringSSL.a', '-lstdc++']
def compression():
    modules('Compression'); link = f'{out}/lib/libCompression.so'; os.path.lexists(link) or os.symlink('libswiftCompression.so', link)
    return ['-import-underlying-module', cobject('compression', 'Compression/compression.c', '-I', fw + '/modules'), cobject('blocks', 'Compression/blocks.c', '-fvisibility=hidden', '-Wno-sign-compare'),
    *(cobject(f, f'Compression/lzfse/{f}.c', '-fvisibility=hidden', '-w') for f in ('lzfse_decode_base', 'lzfse_encode', 'lzfse_encode_base', 'lzfse_fse', 'lzvn_decode_base', 'lzvn_encode_base')), '-lz', '-ldl']
def network(): return [*cmap('CNetwork'), *(cobject(p, f'CNetwork/{p}.c', '-fvisibility=hidden') for p in ('network', 'tls')), '-ldl']
def javascript():
    q = script('quickjs')
    subprocess.run(['clang', '-O2', '-fPIC', '-fvisibility=hidden', '-I', q, '-c', f'{fw}/Sources/CJavaScript/javascript.c', '-o', f'{tmp}/javascript.o'], check=True)
    return [*cmap('CJavaScript'), f'{tmp}/javascript.o', q + '/libquickjs.a', '-Xlinker', '--exclude-libs=ALL', '-lm']
def pdf(): return cmap('CPDF')   # build-uikit.sh makes the library.
def simd():
    os.makedirs(tmp + '/simd-float', exist_ok=True); s = open(f'{fw}/Sources/simd/Double.swift').read()
    for a, b in (('Double', 'Float'), ('double', 'float'), ('simd_quatd', 'simd_quatf')): s = s.replace(a, b)
    open(tmp + '/simd-float/Float.swift', 'w').write(s); modules('simd')
    with open(tmp + '/simd-float/Make.swift', 'w') as made: subprocess.run(['python3', '-I', f'{fw}/scripts/simd-make.py'], stdout=made, check=True)
    return ['-import-underlying-module', tmp + '/simd-float/Float.swift', tmp + '/simd-float/Make.swift']
def coreimage():
    d = f'{fw}/Sources/CoreImage/faces'   # Core Image opens this library when an app looks for faces.
    subprocess.run(['clang++', '-std=c++17', '-O3', '-fPIC', '-shared', '-fvisibility=hidden', '-w', '-I', d, f'{d}/faces.cpp', *glob.glob(d + '/libfacedetection/*.cpp'), '-o', f'{out}/lib/libTapsimFaces.so'], check=True)
    return sameas('CoreImage')()
def coreml():   # Core ML opens this library for models made of networks. Its loops run on the queues of libdispatch.
    subprocess.run(['clang++', '-std=c++17', '-O3', '-ffp-contract=fast', '-fno-math-errno', '-fno-trapping-math', '-fPIC', '-shared', '-fvisibility=hidden', '-Wall', f'{fw}/Sources/CoreML/kernels/kernels.cpp',
                    *(f for a, b in zip(flags, flags[1:]) if a == '-L' for f in (a, b)), '-ldispatch', '-o', f'{out}/lib/libTapsimNeural.so'], check=True)
    return []
def box2d(): b = script('box2d'); return ['-I', b + '/CBox2D', '-L', b, '-lCBox2D', '-Xlinker', '--exclude-libs=ALL']
def bullet():
    b = script('bullet'); subprocess.run(['clang++', '-std=c++17', '-O2', '-DNDEBUG', '-fPIC', '-fvisibility=hidden', '-w', '-I', b + '/src/src', '-c',
                                          f'{fw}/Sources/CBullet/bridge.cpp', '-o', f'{tmp}/bullet.o'], check=True)
    subprocess.run(['clang++', '-std=c++17', '-O3', '-ffast-math', '-fPIC', '-fvisibility=hidden', '-c', f'{fw}/Sources/CBullet/pictures.cpp', '-o', f'{tmp}/pictures.o'], check=True)
    scene = f'{fw}/Sources/SceneKit/Shaders/Scene.metal'   # its shaders become part of the library
    subprocess.run([sys.executable, f'{fw}/../objc-frameworks/metal/metalc', scene, '-o', f'{tmp}/scene.metallib'], check=True)
    subprocess.run(['clang', '-O2', '-fPIC', '-fvisibility=hidden', f'-DSCN_SOURCE="{scene}"', f'-DSCN_LIBRARY="{tmp}/scene.metallib"', '-c', f'{fw}/Sources/CBullet/shaders.c', '-o', f'{tmp}/scene.o'], check=True)
    return ['-I', f'{fw}/Sources/CBullet', f'{tmp}/bullet.o', f'{tmp}/pictures.o', f'{tmp}/scene.o', '-L', b, '-lBullet', '-lstdc++', '-Xlinker', '--exclude-libs=ALL']
def system():   # Apple's own package, with a script that builds it. It puts everything in one folder.
    d = tmp + '/System-out'; os.makedirs(d, exist_ok=True); w = tmp + '/swiftc'
    with open(w, 'w') as f: f.write('#!/bin/bash\nexec ' + ' '.join(map(shlex.quote, [E['SWIFTC'], *flags])) + ' "$@"\n')
    os.chmod(w, 0o755)
    for n in ('CSystemForSystem', 'CSystemStatFSForSystem'): shutil.rmtree(f'{inc}/{n}', ignore_errors=True)   # Or a second build finds both.
    subprocess.run([f'{fw}/scripts/system.sh', d], check=True, capture_output=True, text=True, env={**E, 'SYSTEM_SWIFTC': w})
    for n in os.listdir(d):
        if n.endswith('.so'): shutil.copy(f'{d}/{n}', out + '/lib/')
        elif os.path.isdir(f'{d}/{n}'): shutil.copytree(f'{d}/{n}', f'{inc}/{n}', dirs_exist_ok=True)
        else: shutil.copy(f'{d}/{n}', inc)
def metal():   # draws with the engine that Objective-C apps use too.
    modules('Metal'); o = f'{fw}/../objc-frameworks/src'
    ps = [subprocess.Popen(['clang++', '-std=c++17', '-O2', '-fPIC', '-fvisibility=hidden', *w, '-c', f'{o}/{f}.cpp', '-o', f'{tmp}/{f.split("/")[-1]}.o']) for f, w in (
        ('MetalDraw', ['-fblocks', '-ffast-math', '-I', inc, '-I', E.get('GNUSTEP_PREFIX', '/opt/openswift/gnustep') + '/include']), ('MetalBlocks', ['-fsigned-char', '-Wno-unused-function']), ('../../frameworks/Sources/CMetal/numbers', []))]
    if any([p.wait() for p in ps]): raise RuntimeError('the engine of Metal did not compile')
    return ['-import-underlying-module', *cmap('CMetal'), f'{tmp}/MetalDraw.o', f'{tmp}/MetalBlocks.o', f'{tmp}/numbers.o', '-lstdc++', '-ldl', '-lm']
def mapdata(): return [*cmap('_MapData'), cobject('mapdata', '_MapData/data.S', '-Wno-unused-command-line-argument', '-I', fw + '/Sources/_MapData'), '-lz']
def sameas(n):
    def f(): modules(n); return ['-import-underlying-module', *(renderer() if n == 'ImageIO' else [])]
    return f
def accelerate():   # Objective-C's Accelerate.h brings in the header with the functions.
    modules('Accelerate'); subprocess.run([sys.executable, here + '/c-functions.py', 'Accelerate', root, inc + '/Accelerate/vDSP.h', tmp + '/Accelerate/ForC.swift'], check=True, stdout=subprocess.DEVNULL)
    return ['-import-underlying-module']
def gameplay():
    G = E.get('GNUSTEP_PREFIX', '/opt/openswift/gnustep'); d = here + '/GameplayKit'
    shutil.copytree(d + '/include', inc + '/GameplayKit', dirs_exist_ok=True); shutil.copy(d + '/StateMachine.swift', tmp + '/GameplayKit/StateMachine.swift')
    subprocess.run(['clang', '-O2', '-fPIC', '-fobjc-runtime=gnustep-2.0', '-fblocks', '-fexceptions', '-fobjc-exceptions', '-fobjc-arc', '-w', '-DGNUSTEP', '-DGNUSTEP_BASE_LIBRARY=1', '-D_NATIVE_OBJC_EXCEPTIONS',
                    '-isystem', G + '/include', '-c', d + '/StateMachine.m', '-o', tmp + '/GKState.o'], check=True)
    return ['-import-underlying-module', tmp + '/GKState.o']
def coremidi(): modules('CoreMIDITypes'); return []
def coreaudiotypes(): modules('CoreAudioCTypes', 'CoreMIDITypes'); return []
def audiotoolbox():   # C's functions, and a header for them under each of the names that C code imports
    d = inc + '/AudioToolbox'; os.makedirs(d, exist_ok=True); swift = tmp + '/AudioToolbox/ForC.swift'
    subprocess.run([sys.executable, here + '/c-functions.py', 'AudioToolbox', root, d + '/AudioToolboxC.h', swift], check=True, stdout=subprocess.DEVNULL)
    with open(d + '/AudioToolbox.h', 'w') as f: f.write('#ifdef __swift__\n' + open(own('AudioToolbox')).read() + '#else\n#include <AudioToolbox/AudioToolboxC.h>\n#endif\n#ifdef __OBJC__\n#import <AudioToolbox/SIMAudioUnit.h>\n#endif\n')
    shutil.copy(here + '/objc/AUAudioUnit.h', d + '/SIMAudioUnit.h')
    for n in [f'AudioToolbox/{h}.h' for h in ('AudioServices', 'AudioQueue', 'AudioFile', 'AudioFileStream', 'AudioFormat', 'AudioConverter', 'ExtendedAudioFile', 'AUGraph', 'MusicPlayer', 'MusicDevice',
              'AudioComponent', 'AudioUnit', 'AudioUnitProperties', 'AudioUnitParameters', 'AudioOutputUnit', 'AUComponent', 'AUAudioUnit', 'AUAudioUnitImplementation', 'AUParameters')] + [f'AudioUnit/{h}.h' for h in ('AudioUnit', 'AudioUnitProperties', 'AudioUnitParameters', 'AudioComponent', 'AUComponent',
              'AudioOutputUnit', 'MusicDevice')] + ['CoreAudio/CoreAudioTypes.h', 'CoreAudioTypes/CoreAudioTypes.h', 'CoreAudioTypes/CoreAudioBaseTypes.h']:
        os.makedirs(os.path.dirname(f'{inc}/{n}'), exist_ok=True)
        with open(f'{inc}/{n}', 'w') as f: f.write('#pragma once\n#include <AudioToolbox/AudioToolbox.h>\n')
    for m in ('AudioToolbox', 'AudioUnit'):   # for @import
        with open(f'{inc}/{m}/module.modulemap', 'w') as f: f.write(f'module {m} [system] {{\n  header "{m}.h"\n  export *\n  link "swiftAudioToolbox"\n}}\n')
    return []
# Modules that Objective-C code imports too. The compiler writes a header with their classes, whose Swift side says what
# is in it: /*@objc(name:)*/ becomes the attribute here, which stock Swift on Linux doesn't take.
# compiler/overlay/objc/NAME.h has what such a header can't: structures, sets of choices and delegates, for Swift too. NAME.swift is compiled along.
OBJC = {'AuthenticationServices', 'Contacts', 'DeviceCheck', 'LocalAuthentication', 'MapKit', 'SafariServices', 'StoreKit', 'CoreLocation', 'CoreSpotlight', 'UserNotifications', 'WebKit'}
# Of these, Objective-C gets everything that it can express, under the names in objc/NAME.names. share.py says how. objc/NAME.more.h has what comes after the classes.
SHARED = {'_StoreKit_UIKit': [], 'GameKit': [], 'CoreMotion': [], 'SceneKit': ['SpriteKit', 'CoreImage', 'CoreVideo', 'ModelIO', 'Metal', 'IOSurface'], 'SpriteKit': ['Metal', 'IOSurface'], 'IOSurface': [], 'AVFoundation': ['CoreImage', 'CoreMedia', 'CoreVideo', 'Metal', 'IOSurface'], 'CoreMedia': ['CoreVideo', 'Metal', 'IOSurface'], 'Metal': ['IOSurface'], 'CoreVideo': ['Metal', 'IOSurface'], 'CoreImage': ['CoreVideo', 'Metal', 'IOSurface'], 'ModelIO': [], 'MetalPerformanceShaders': ['Metal'], '_Metal_UIKit': ['Metal'], 'MetalKit': ['_Metal_UIKit', 'Metal', 'ModelIO']}   # with the ones that each builds on
# The same for whole families: these classes with all of their children. share.py's opened() prepares them.
FAMILIES = {'SpriteKit': ['SKNode', 'SKView'], 'SceneKit': ['SCNNode', 'SCNView', 'SCNScene'], 'AVFoundation': ['_AVObject', 'AVAsset', 'AVPlayerLayer', 'AVCaptureVideoPreviewLayer', 'AVAudioPlayer', 'AVVideoCompositionInstruction']}
def shared(n, files=None):
    read = lambda p: open(p).read() if os.path.exists(p) else ''
    s = share.Shared({f: refs.prepare(n, re.sub(r'^#if !canImport\(\w+\)\n(?:(?!#(?:else|if|endif)).*\n)*#endif\n', '', open(f).read(), flags=re.M)) for f in files or swift_files(folder(n))}, read(f'{here}/objc/{n}.names'), read(own(n)), [shared(o) for o in SHARED[n]], n == 'Metal')
    s.roots = FAMILIES.get(n, []); return s
OBJC |= set(SHARED)
# Headers that code also imports by themselves. Each brings the whole framework.
PARTS = {
    'IOSurface': 'IOSurfaceRef IOSurfaceObjC IOSurfaceAPI',
    'Metal': 'MTLArgument MTLBinaryArchive MTLBlitCommandEncoder MTLBuffer MTLCaptureManager MTLCommandBuffer MTLCommandEncoder MTLCommandQueue MTLComputeCommandEncoder MTLComputePipeline MTLDefines MTLDepthStencil '
             'MTLDevice MTLDrawable MTLEvent MTLFence MTLHeap MTLLibrary MTLPixelFormat MTLRenderCommandEncoder MTLRenderPass MTLRenderPipeline MTLResource MTLSampler MTLStageInputOutputDescriptor MTLTexture MTLTypes MTLVertexDescriptor',
    'MetalKit': 'MTKMesh MTKTextureLoader MTKView',
    'CoreVideo': 'CVBase CVBuffer CVHostTime CVImageBuffer CVMetalTexture CVMetalTextureCache CVPixelBuffer CVPixelBufferIOSurface CVPixelBufferPool CVPixelFormatDescription CVReturn',
    'AVFoundation': 'AVAnimation AVAsset AVAssetExportSession AVAssetImageGenerator AVAssetReader AVAssetReaderOutput AVAssetResourceLoader AVAssetTrack AVAssetTrackSegment AVAssetWriter AVAssetWriterInput AVAsynchronousKeyValueLoading '
                    'AVAudioBuffer AVAudioConverter AVAudioEngine AVAudioFile AVAudioFormat AVAudioMix AVAudioNode AVAudioPlayer AVAudioPlayerNode AVAudioProcessingSettings AVAudioRecorder AVAudioSession AVAudioSettings AVAudioTime AVAudioUnit '
                    'AVAudioUnitEQ AVAudioUnitReverb AVAudioUnitSampler AVAudioUnitTimePitch AVBase AVCaptureDevice AVCaptureFileOutput AVCaptureInput AVCaptureOutput AVCapturePhotoOutput AVCaptureSession AVCaptureVideoDataOutput '
                    'AVCaptureVideoPreviewLayer AVComposition AVCompositionTrack AVError AVFAudio AVMediaFormat AVMediaSelectionGroup AVMetadataFormat AVMetadataItem AVMetadataObject AVMIDIPlayer AVPlayer AVPlayerItem AVPlayerItemOutput '
                    'AVPlayerLayer AVPlayerLooper AVSampleBufferAudioRenderer AVSampleBufferDisplayLayer AVSampleBufferRenderSynchronizer AVSpeechSynthesis AVSynchronizedLayer AVTime AVTimedMetadataGroup AVUtilities AVVideoComposition AVVideoSettings',
    'CoreMedia': 'CMAttachment CMAudioClock CMAudioDeviceClock CMBase CMBlockBuffer CMBufferQueue CMFormatDescription CMFormatDescriptionBridge CMMemoryPool CMMetadata CMSampleBuffer CMSimpleQueue CMSync CMTextMarkup CMTime CMTimeRange',
    'CoreImage': 'CIColor CIContext CIDetector CIFeature CIFilter CIFilterBuiltins CIImage CIImageProcessor CIKernel CIRenderDestination CISampler CIVector',
}
# Objective-C has what's in this module in the other one's header. Two modules can't import each other.
INSIDE = {'_Metal_UIKit': 'Metal', '_StoreKit_UIKit': 'StoreKit'}
# Modules that objc-frameworks/ has for Objective-C code. A header that Swift reads through another one gets only objc/NAME.h, because the rest are C's forms
# of what the Swift module has.
IN_C = {'CoreText', 'ImageIO', 'MobileCoreServices'}
# Classes that Objective-C code makes subclasses of. Those lack Swift's table of methods, so each method is found by its Objective-C name
# or can't be overridden.
SUBCLASSED = {'CoreImage': 'CIFilter', 'WebKit': 'WKWebView', 'MetalKit': 'MTKView', '_Metal_UIKit': 'CAMetalLayer', 'AudioToolbox': 'AUAudioUnit',
              'MapKit': 'MKMapView MKShape MKPointAnnotation MKMultiPoint MKPolyline MKGeodesicPolyline MKPolygon MKCircle MKUserLocation MKAnnotationView MKMarkerAnnotationView MKPinAnnotationView MKUserLocationView '
                        'MKTileOverlay MKOverlayRenderer MKOverlayPathRenderer MKPolylineRenderer MKPolygonRenderer MKCircleRenderer MKTileOverlayRenderer MKOverlayView MKOverlayPathView MKPolygonView MKPolylineView MKCircleView'}
NOT_IN_OBJC = re.compile(r'SpatialAudioExperience|AUMessageChannel|static func _|\basync\b|Result<|: FullscreenState|_ javaScript: String, in frame|WKFindConfiguration|completionHandler: \(@MainActor @Sendable \(Result')
def own(n): return f'{here}/objc/{n}.h'
NUMBERS = {'Int': 'NSInteger', 'UInt': 'NSUInteger', 'Int32': 'int32_t', 'OSStatus': 'int32_t', 'UInt32': 'uint32_t', 'Int64': 'int64_t', 'UInt64': 'uint64_t', 'Float': 'float'}
def constants(n, files):
    """The module's strings and numbers as Objective-C's constants: declarations and definitions."""
    head, body = [], []
    for f in files:
        for text in re.findall(r'^(?:nonisolated\(unsafe\) )?public let (.*(?:,\n +.*)*)', open(f).read(), re.M):
            for name, kind, string, cf, number in re.findall(r'\b(k?[A-Z]\w+)(?:: (\w+))? = (?:("[^"\\\n]*")|text\(("[^"\\\n]*")\)|(-?\d[\d.]*))(?=\s*(?:,|$|//))', text, re.M):
                if string: t, v = 'NSString *const', '@' + string
                elif cf: t, v = 'const CFStringRef', '(CFStringRef)@' + cf
                else: t, v = 'const ' + (NUMBERS.get(kind, 'double') if kind else 'double' if '.' in number else 'NSInteger'), number
                head.append(f'extern {t} {name};'); body.append(f'{t} {name} = {v};')
    return head, body
def objc_flags(): return ['-O2', '-fPIC', '-fobjc-runtime=gnustep-2.0', '-fblocks', '-fexceptions', '-fobjc-exceptions', '-w', '-DGNUSTEP', '-DGNUSTEP_BASE_LIBRARY=1', '-D_NATIVE_OBJC_EXCEPTIONS', '-isystem', E.get('GNUSTEP_PREFIX', '/opt/openswift/gnustep') + '/include']
def header(n, files):
    if n not in OBJC | IN_C: return [], lambda: None
    d = f'{inc}/{n}'; os.makedirs(d, exist_ok=True); types = own(n); more = f'{here}/objc/{n}.more.h'
    if n in SHARED:
        s = shared(n, files); s.bridged = n in refs.CLASSES; types = f'{tmp}/{n}/{n}Types.h'
        for f, t in s.marked(s.opened(s.write(), s.roots)).items(): open(f, 'w').write(subclassed(n, t))
        with open(types, 'w') as f: f.write((open(own(n)).read() if os.path.exists(own(n)) else '#import <Foundation/Foundation.h>\n') + '\n'.join(s.header) + '\n')
    has = os.path.exists(types); flags = []; parts = ''; exports = '  export *\n'
    if n in SHARED:   # Only what the Swift module passes on too. Core Video's users don't get all of Metal's operators.
        exports = ''.join(f'  export {m}\n' for m in sorted({'Foundation', *{'MetalKit': ['UIKit'], 'SceneKit': ['Metal', 'SpriteKit', 'UIKit']}.get(n, []), *re.findall(r'^@_exported import (\w+)', '\n'.join(open(f).read() for f in files), re.M)}))
    # Other modules are built at the same time, and clang looks at every map in the folder: at its size first, and at the text later. So the
    # map that others see is written once, in one step. Until then the module has a map of its own.
    own_map = f'{tmp}/{n}/own.modulemap'; seen = f'{d}/module.modulemap'
    def module(*names, to=seen):
        with open(to + '.new', 'w') as f: f.write(f'module {n} [system] {{\n' + ''.join(f'  header "{h}"\n' for h in names) + f'{parts}{exports}  link "swift{n}"\n}}\n')
        os.replace(to + '.new', to)
    old = f'{fw}/modules/{n}/module.modulemap'
    if os.path.exists(old): parts = ''.join(re.findall(r'^  module .*\n', open(old).read(), re.M))
    for h in (f'{n}.h', f'{n}-Swift.h'): os.path.exists(f'{d}/{h}') and os.remove(f'{d}/{h}')
    if n in IN_C:
        with open(f'{d}/{n}.h', 'w') as f: f.write('#ifdef __swift__\n' + (open(own(n)).read() if has else '#import <Foundation/Foundation.h>\n') + f'#else\n#include_next <{n}/{n}.h>\n#endif\n')
        module(f'{n}.h'); return ['-import-underlying-module'] if has and n != 'AVFoundation' else [], lambda: None
    if has: shutil.copy(types, f'{d}/{n}Types.h'); module(f'{d}/{n}Types.h', to=own_map); flags += ['-import-underlying-module', '-Xcc', f'-fmodule-map-file={own_map}']
    head, body = constants(n, files); numbers = []
    if n in SHARED:
        body += s.constants
        for f in files:   # Notification.Name.SomethingDidHappen
            for name, text in re.findall(r'^ *(?:extension (?:NS)?Notification\.Name \{ *)?(?:public )?static let (\w+) = (?:NS)?Notification\.Name\(("[^"]+")\)', open(f).read(), re.M):
                if name[0].isupper(): head.append(f'extern NSString *const {name};'); body.append(f'NSString *const {name} = @{text};')
    if n == 'AVFoundation':
        text = '\n'.join(open(f).read() for f in files)   # Notifications have their own name as text. Swift's AVError is a structure, whose codes are C's.
        for name in sorted(set(re.findall(r'\((?:rawValue: )?"(AV\w+Notification)"\)', text))): head.append(f'extern NSNotificationName const {name};'); body.append(f'NSString *const {name} = @"{name}";')
        codes = re.findall(r'(\w+) = (-\d+)', re.search(r'struct AVError\b.*?enum Code: Int, Sendable \{(.*?)\n  \}', text, re.S)[1])
        head.append('typedef NS_ENUM(NSInteger, AVError) { ' + ', '.join(f'AVError{c[0].upper()}{c[1:]} = {v}' for c, v in codes) + ' };')
    if n in refs.CLASSES:
        texts = [open(f).read() for f in files]; named = s.plain | dict.fromkeys(re.findall(r'NS_ENUM\(\w+, (\w+)\)', '\n'.join(s.header)))
        named |= dict.fromkeys(re.findall(r'typedef struct (\w+) \{', '\n'.join(s.header))); aliases = dict(re.findall(r'^public typealias (\w+) = (.*?)(?: *//.*)?$', '\n'.join(texts), re.M)) if n == 'CoreMedia' else {}
        head, numbers, body = refs.constants(texts, '\n'.join(s.header), n == 'CoreMedia'); body += s.constants; swift, c, left = refs.functions(n, [refs.prepare(n, open(f).read()) for f in swift_files(folder(n))], named, aliases); head += [*refs.typedefs(aliases, named), '#pragma clang arc_cf_code_audited begin', *c, '#pragma clang arc_cf_code_audited end']; s.left += left
        with open(f'{tmp}/{n}/{n}ForC.swift', 'w') as f: f.write('import Foundation\n' + ({'CoreVideo': 'import Metal\n', 'CoreMedia': 'import CoreFoundation\nimport CoreVideo\n'}.get(n, '')) + '\n'.join(swift) + '\n')
        flags += [f'{tmp}/{n}/{n}ForC.swift']
    if body:
        with open(f'{tmp}/{n}/constants.m', 'w') as f: f.write('#import <Foundation/Foundation.h>\n' + '\n'.join(body).replace('const CFStringRef', 'const void *const').replace('(CFStringRef)', '(const void *)') + '\n')
        subprocess.run(['clang', *objc_flags(), '-c', f'{tmp}/{n}/constants.m', '-o', f'{tmp}/{n}/constants.o'], check=True); flags += [f'{tmp}/{n}/constants.o']
    if os.path.exists(f'{here}/objc/{n}.m'):
        subprocess.run(['clang', *objc_flags(), *(['-fobjc-arc'] if '// header' in open(f'{here}/objc/{n}.m').read() else []), '-c', f'{here}/objc/{n}.m', '-o', f'{tmp}/{n}/{n}ForObjC.o'], check=True); flags += [f'{tmp}/{n}/{n}ForObjC.o']
    parents = SUBCLASSED[n].split() if n in SUBCLASSED else sorted(s.family(s.roots)) if n in FAMILIES else []
    if parents:
        subprocess.run([*CLANG, '-c', here + '/objc/allocate.c', '-o', f'{tmp}/{n}/allocate.o'], check=True)
        # Clang looks for a parent class under the first name, which our compiler doesn't give to classes written in Swift.
        flags += [f'{tmp}/{n}/allocate.o', '-Xlinker', '--wrap=objc_allocWithZone', *(w for c in parents for w in ('-Xlinker', f'--defsym=._OBJC_CLASS_{c}=OBJC_CLASS_$_{c}'))]
    if os.path.exists(f'{here}/objc/{n}.swift'): shutil.copy(f'{here}/objc/{n}.swift', f'{tmp}/{n}/{n}ForObjC.swift'); flags += [f'{tmp}/{n}/{n}ForObjC.swift']
    def finish():
        t = open(f'{d}/{n}-Swift.h').read()
        if n in SUBCLASSED: t = re.sub(r'__attribute__\(\(objc_subclassing_restricted\)\) ?', '', t)
        for c in parents: t = re.sub(rf'^SWIFT_CLASS_NAMED\("{c}"\)(?=\n@interface {c} )', f'SWIFT_COMPILE_NAME("{c}")', t, flags=re.M)   # Another module's header can have set the macro.
        if has:  # C functions that the types' header declares with their real types
            real = set(re.findall(r'\b(\w+)\(', '\n'.join([open(f'{d}/{n}Types.h').read(), open(more).read() if os.path.exists(more) else '', *head])))
            t = re.sub(r'^SWIFT_EXTERN [^;\n]*?\b(\w+)\([^;\n]*;\n', lambda m: '' if m[1] in real else m[0], t, flags=re.M)
        if n in SHARED: t = re.sub(r'(?<!baseVertex:\()\bNSInteger\b', 'NSUInteger', t)   # Swift has one kind of whole number for both.
        for m in (*SHARED.get(n, []), n):   # Objective-C code has these objects as Core Foundation's.
            for c in refs.CLASSES.get(m, {}) if n in SHARED and n != 'IOSurface' else []: t = re.sub(rf'^@class {c};\n', '', t, flags=re.M); t = re.sub(rf'\b{c} \*', f'{refs.CLASSES[m][c]} ', t)
        if n == 'CoreMedia':   # All functions in Objective-C. Swift finds its classes through the empty ones.
            own_ = '|'.join(refs.CLASSES[n]); t = re.sub(rf'^@interface (?:{own_}) \(.*?^@end\n', '', t, flags=re.M | re.S); t = re.sub(rf'^(@interface (?:{own_}) : NSObject\n).*?^@end\n', r'\1@end\n', t, flags=re.M | re.S)
        t = re.sub(r'^((?:SWIFT_CLASS_PROPERTY\()?@property \([^)]*), strong\) (\w+Ref )', r'\1) \2', t, flags=re.M)   # Only objects can be strong.
        words = {'Float': 'float', 'Double': 'double', 'Int32': 'int', 'UInt32': 'uint', 'Int16': 'short', 'UInt16': 'ushort', 'Int8': 'char', 'UInt8': 'uchar'}
        t = re.sub(r'/\* SIMD(\d+)<(\w+)> \*/', lambda m: f'simd_{words[m[2]]}{m[1]}' if m[2] in words else m[0], t)
        # For code that isn't compiled with modules
        before = ''.join(f'#if __has_include(<{m}/{m}.h>)\n#import <{m}/{m}.h>\n#endif\n' for m in dict.fromkeys(re.findall(r'^@import (\w+);', t, re.M) + SHARED.get(n, [])) if m not in ('Foundation', 'ObjectiveC')) if n in SHARED else ''
        open(f'{d}/{n}-Swift.h', 'w').write(t)
        with open(f'{d}/{n}.h', 'w') as f:
            f.write(f'// {n} for Objective-C. The classes are Swift ones.\n#import <Foundation/Foundation.h>\n' + (f'#import <{n}/{n}Types.h>\n' if has else '') + before + f'#import <{n}/{n}-Swift.h>\n')
            if numbers: f.write('// Swift has its own. Headers of an app use these.\n#ifdef __swift__\n#define SIM_C __attribute__((swift_private))\n#else\n#define SIM_C\n#endif\n' + '\n'.join(numbers) + '\n#undef SIM_C\n')
            if head: f.write('#ifndef __swift__  // Swift has these from its own module.\n' + '\n'.join(head) + '\n#endif\n')
            if os.path.exists(more): f.write(open(more).read())
            made = open(f'{here}/objc/{n}.m').read().split('\n// header\n') if os.path.exists(f'{here}/objc/{n}.m') else ['']
            if len(made) > 1:   # Categories are declared as they are written there.
                f.write('#ifndef __swift__\nNS_ASSUME_NONNULL_BEGIN\n' + re.sub(r'^([-+] .*?) \{.*\}$', r'\1;', made[1], flags=re.M).replace('@implementation', '@interface').replace('NS_ASSUME_NONNULL_END', '').strip() + '\nNS_ASSUME_NONNULL_END\n#endif\n')
        for h in PARTS.get(n, '').split(): open(f'{d}/{h}.h', 'w').write(f'#import <{n}/{n}.h>\n')
        if n == 'AVFoundation':   # Its sound half has a name of its own, for #import and @import.
            os.makedirs(f'{inc}/AVFAudio', exist_ok=True); open(f'{inc}/AVFAudio/module.modulemap', 'w').write('module AVFAudio [system] {\n  header "AVFAudio.h"\n  export *\n  link "swiftAVFoundation"\n}\n')
            for h in PARTS[n].split():
                if h.startswith('AVAudio') or h in ('AVFAudio', 'AVMIDIPlayer', 'AVSpeechSynthesis'): open(f'{inc}/AVFAudio/{h}.h', 'w').write('#import <AVFoundation/AVFoundation.h>\n')
        if n in INSIDE:
            hs = [f'{n}.h', *([f'{n}Types.h'] if has else []), f'{n}-Swift.h']; o = INSIDE[n]
            whole = ''.join(re.sub(rf'^(@import {o};|#import <({n}|{o})/.*)\n', '', open(f'{d}/{h}').read(), flags=re.M) for h in hs[1:] + hs[:1])
            with open(f'{d}/{n}For{o}.h', 'w') as f: f.write('#pragma once\n' + before.replace(f'#import <{o}/{o}.h>\n', '') + re.sub(r'^#if __has_include.*\n(#import.*\n)?#endif\n', '', whole, flags=re.M))
            for h in hs: t = open(f'{d}/{h}').read(); open(f'{d}/{h}', 'w').write(f'#ifdef __swift__\n{t}\n#else\n#import <{o}/{o}.h>\n#endif\n')
        module(f'{n}.h', *([f'{n}Types.h'] if has else []), f'{n}-Swift.h')
    return [*flags, '-emit-objc-header-path', f'{d}/{n}-Swift.h'], finish
def subclassed(n, text):
    """The classes' open members, each with its Objective-C name or closed."""
    for c in SUBCLASSED.get(n, '').split(): text = opened(c, text)
    return text
def opened(c, text):
    start = text.find(f' class {c}:')
    if start < 0 or text.find('\n', start) == text.find('{}\n', start) + 2: return text
    end = text.find('\n}\n', start); body = text[start:end].split('\n')
    for i, l in enumerate(body):
        m = re.match(r'  (?! )(.*?)\b(?:open|public)\b(?! typealias| enum| struct| override| required| class func| init\?)', l)
        if not m or 'override' in l.split('{')[0] or '@nonobjc' in l or '  dynamic ' in l or l.lstrip().startswith('//'): continue
        if re.match(r'  (@objc\S* )?public (convenience )?init', l) or 'typealias' in l or ' enum ' in l.split('{')[0]: body[i] = re.sub(r'^  (@objc\([^)]*\)) public init', r'  \1 public dynamic init', l); continue
        if NOT_IN_OBJC.search(l.split('{')[0]): body[i] = re.sub(r'\bopen ', 'final public ', re.sub(r'@objc\S* ?', '', l), count=1)
        elif ' let ' not in re.split('[={]', l)[0]: body[i] = '  ' + ('' if '@objc' in l else '@objc ') + re.sub(r'\b(open|public)\b', r'\1 dynamic', l[2:], count=1)
    return text[:start] + '\n'.join(body) + text[end:]
def linked(flags):  # The compiler would take objects and archives for Swift files.
    return [w for f in flags for w in (('-Xlinker', f) if f.endswith(('.o', '.a')) else (f,))]
SPECIAL = {'CryptoKit': cryptokit, 'Security': security, 'Compression': compression, 'Network': network, 'JavaScriptCore': javascript, 'PDFKit': pdf, 'CoreMIDI': coremidi, 'CoreAudioTypes': coreaudiotypes, 'AudioToolbox': audiotoolbox, 'GameplayKit': gameplay, 'simd': simd, 'Metal': metal,
           'SpriteKit': box2d, 'SceneKit': bullet, '_MapData': mapdata, 'System': system, 'CoreText': renderer, 'ImageIO': sameas('ImageIO'), 'CoreImage': coreimage, 'CoreML': coreml, 'Accelerate': accelerate,
           'SwiftData': lambda: swift_files(f'{fw}/Sources/SQLiteFile')}
def swift_files(d): return sorted(os.path.join(p, f) for p, _, fs in os.walk(d) for f in fs if f.endswith('.swift'))

names = {d for d in os.listdir(fw + '/Sources') if swift_files(f'{fw}/Sources/{d}')} - ELSEWHERE - {'SQLiteFile', 'simd-float'}
names = {n for n in names if not n.endswith('Macros') and n != 'XCTestAdditions'} | {'MobileCoreServices'}
folder = lambda n: f'{fw}/Sources/' + ('CoreServices' if n == 'MobileCoreServices' else n)
def imports(n):
    text = '\n'.join(open(f).read() for f in swift_files(folder(n)))
    return set(re.findall(r'^\s*(?:@\S+\s+)*(?:public |internal )?import (?:class |struct |enum |func |protocol )?(\w+)', text, re.M)) & names - {n}
needs = {n: imports(n) for n in names}
with_uikit = {'Accessibility', 'CoreImage', 'CoreText', 'UserNotifications'}
while more := set().union(*(needs[n] for n in with_uikit)) - with_uikit: with_uikit |= more
fresh = not only or any(n.startswith('+') for n in only)
if only == {'uikit'}: only = with_uikit
elif only and fresh:   # with all that they need
    only = {n.lstrip('+') for n in only}
    while more := set().union(*(needs[n] for n in only)) - only: only |= more
    only -= with_uikit
elif not only: names -= with_uikit
if not only: shutil.rmtree(tmp, ignore_errors=True)
os.makedirs(tmp, exist_ok=True)
if fresh or 'UserNotifications' in only: modules('SQLite3', 'zlib')   # C libraries that Swift code imports by name. Notifications know places, which know maps.
if fresh:
    simsound()
    if os.path.isdir('/usr/include/libxml2/libxml'):
        modules('libxml'); shutil.copytree('/usr/include/libxml2/libxml', f'{inc}/libxml', dirs_exist_ok=True)

def build(n):
    d = f'{tmp}/{n}'; shutil.rmtree(d, ignore_errors=True); shutil.copytree(folder(n), d); log = open(f'{tmp}/{n}.log', 'w')
    try: extra = SPECIAL.get(n, list)()
    except subprocess.CalledProcessError as e: log.write(f'{e}: error: {e.stderr or ""}'); return False
    if extra is None: return True
    files = swift_files(d); classes = {c for f in files if n in OBJC for c in re.findall(r'\bclass (\w+)', open(f).read())}
    for f in files:   # Our Foundation has all that stock Swift takes from these.
        s = open(f).read(); t = re.sub(r'^(\s*)(@_exported )?import (FoundationAdditions|FoundationNetworking)$', r'\1', s, flags=re.M)
        t = re.sub(r'canImport\((FoundationAdditions|FoundationNetworking)\)', 'true', t).replace('/*override*/', 'override').replace('/*dynamic*/', 'dynamic')
        t = re.sub(r'/\*(@(?:non)?objc\w*(?:\([\w:]*\))?)\*/', r'\1', t)
        t = t.replace('@IBOutlet ', '')   # Marks properties for the rewriter. Their types are Swift's own.
        t = re.sub(r'^(  (?:open|public)) (?:static|class) func new\(\) -> Self \{', lambda m: '  override ' + m[1][2:] + ' class func new() -> Self {', t, flags=re.M)
        t = re.sub(r'@_specialize\(where T == \w+\) ?', '', t) # The compiler stops on some of these. The optimizer makes the versions that are called by itself.
        t = re.sub(r'\b(FoundationAdditions|FoundationNetworking|Glibc)\.(?=\w)', 'Foundation.', re.sub(r'^import Glibc$', 'import Foundation', t, flags=re.M))
        t = re.sub(r'\b(?:Foundation\.)?(SOCK_(?:STREAM|DGRAM|RAW|SEQPACKET|RDM))\.rawValue\b', r'UInt32(\1)', t)  # numbers in this Foundation, as in Apple's
        t = t if n in SHARED else subclassed(n, t)
        if n in OBJC and f.endswith('/Rest.swift'): t = re.sub(r'^extension (?=(\w+) )', lambda m: '@nonobjc extension ' if m[1] in classes else m[0], t, flags=re.M)  # names for Swift that do nothing
        if t != s: open(f, 'w').write(t)
    try: objc, finish = header(n, files)
    except subprocess.CalledProcessError as e: log.write(f'{e}: error: the constants of {n} did not compile'); return False
    objc = [f for f in objc if f in ('-Xlinker', '-Xcc') or f not in extra]
    common = [E['SWIFTC'], *flags, '-wmo', '-swift-version', '5', '-enable-bare-slash-regex', '-suppress-warnings', '-D', 'SIM_OBJC_RUNTIME', '-parse-as-library', '-emit-module', '-enable-experimental-feature', 'SymbolLinkageMarkers', '-enable-experimental-feature', 'Lifetimes']
    if n in SHARED:   # A quick check first: which of the marked members can't Objective-C have?
        rest = [*objc, *extra]; rest = [w for i, w in enumerate(rest) if not w.endswith(('.o', '.a')) and '-Xlinker' not in rest[max(i - 1, 0):i + 1]]
        check = [*(w for w in common if w != '-emit-module'), '-typecheck', '-module-name', n, '-Xfrontend', '-disable-cross-import-overlays', *(['-plugin-path', E['MACROS']] if 'MACROS' in E else []), *rest, *files]
        for _ in range(3):   # Most are found at once. Some show only after the others are gone.
            if not share.unmarked(subprocess.run(check, capture_output=True, text=True).stderr): break
    r = subprocess.run([*common, E.get('OPT', '-O'), '-emit-library',
        '-module-name', n, '-module-link-name', 'swift' + n, '-emit-module-path', f'{inc}/{n}.swiftmodule', '-o', f'{out}/lib/libswift{n}.so', '-L', E['UIKIT_LIB'],
        '-Xfrontend', '-disable-cross-import-overlays', '-Xfrontend', '-validate-tbd-against-ir=none',   # As in release compilers: it trips over private helpers.
        *(['-plugin-path', E['MACROS']] if 'MACROS' in E else []),
        *linked(objc), *linked(extra), *files], stdout=log, stderr=log)
    if r.returncode == 0 and n == 'MapKit':   # Apps see it without the word required, which Apple's doesn't ask for.
        seen = subprocess.run([f'{fw}/scripts/mapkit-interface.sh', d + '-seen', *files], check=True, capture_output=True, text=True).stdout.split('\n')[:-1]
        r = subprocess.run([*common, '-module-name', n, '-module-link-name', 'swift' + n, '-emit-module-path', f'{inc}/{n}.swiftmodule', '-Xfrontend', '-disable-cross-import-overlays', *(w for w in objc if w in ('-import-underlying-module', '-Xcc') or w.startswith('-fmodule-map-file=') or w.endswith('.swift')), *linked(w for w in extra if not w.endswith(('.o', '.a'))), *seen], stdout=log, stderr=log)
    if r.returncode == 0: finish()
    cross = f'{fw}/modules/{n}.swiftcrossimport'
    if r.returncode == 0 and os.path.isdir(cross): shutil.copytree(cross, f'{inc}/{n}.swiftcrossimport', dirs_exist_ok=True)
    return r.returncode == 0

if os.path.exists(f'{inc}/Foundation'): private.write(f'{here}/../../objc-frameworks/include', inc, f'{fw}/modules/CoreAudioCTypes/CoreAudioCTypes.h')
todo = set(only or names)
for n in todo & (OBJC | IN_C):   # Maps of an earlier build go before the first module starts, see header().
    if os.path.exists(f'{inc}/{n}/module.modulemap'): os.remove(f'{inc}/{n}/module.modulemap')
done, failed, running = set(), {}, {}
with cf.ThreadPoolExecutor(int(E.get('JOBS', 4))) as pool:
    while todo or running:
        for n in sorted(todo):
            bad = needs[n] & set(failed)
            if bad: failed[n] = 'needs ' + ', '.join(sorted(bad)); todo.discard(n)
            elif not needs[n] & (todo | set(running.values())): running[pool.submit(build, n)] = n; todo.discard(n)
        if not running:
            if todo and not any(needs[n] & set(failed) for n in todo): sys.exit(f'modules import each other: {sorted(todo)}')
            continue
        for f in cf.wait(running, return_when=cf.FIRST_COMPLETED).done:
            n = running.pop(f)
            if f.result(): done.add(n)
            else: failed[n] = f'see {tmp}/{n}.log'
print(f'{len(done)} built, {len(failed)} failed'); [print('FAILED', n, w) for n, w in sorted(failed.items())]
sys.exit(bool(failed))
