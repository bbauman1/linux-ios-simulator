"""Packs the folders that gen.py wrote into networks.bin: models of a few layers, what they are given and what ONNX Runtime or NumPy says they give."""
import json, os, struct, sys, zlib
def data(b): return struct.pack('<I', len(b)) + b
def arrays(all): return struct.pack('<I', len(all)) + b''.join(data(k.encode()) + struct.pack('<I', len(a['shape'])) + struct.pack(f"<{len(a['shape'])}i", *a['shape']) + data(struct.pack(f"<{len(a['data'])}f", *a['data'])) for k, a in all.items())
out = []; limit = int(sys.argv[2])
for folder in sys.argv[3:]:
    for case in sorted(os.listdir(folder)):
        at = f'{folder}/{case}'; package = f'{at}/m.mlpackage/Data/com.apple.CoreML/'; d = json.load(open(at + '/case.json'))
        model = open(package + 'model.mlmodel' if os.path.exists(package) else at + '/m.mlmodel', 'rb').read(); w = package + 'weights/weight.bin'
        weights = open(w, 'rb').read() if os.path.exists(w) else b''
        one = data(f'{folder} {case}'.encode()) + data(model) + data(weights) + arrays(d['in']) + arrays(d['out'])
        if case == 'f16' and folder == 'mil3': continue   # its weights weren't 16 bits; mil4 has the right one
        if len(zlib.compress(one, 9)) > limit: print('left out', folder, case, len(zlib.compress(one, 9))); continue
        out.append(one)
z = zlib.compressobj(9, zlib.DEFLATED, -15); b = z.compress(struct.pack('<I', len(out)) + b''.join(out)) + z.flush(); open(sys.argv[1], 'wb').write(b); print(len(out), 'cases', len(b), 'bytes')
