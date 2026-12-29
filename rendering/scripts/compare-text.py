#!/usr/bin/env python3
"""Compares text in many scripts with what UIKit does, from test-apps/text-probe.

usage: compare-text.py <simrender_text> <reference folder> <output folder>

Prints every sample whose size or line breaks differ, and writes <page>-<part>.png with Apple's screen on the left and
ours on the right. Needs Pillow for the pictures.
"""
import json, os, subprocess, sys

WEIGHTS = {-0.8: 100, -0.6: 200, -0.4: 300, 0: 400, 0.23: 500, 0.3: 600, 0.4: 700, 0.56: 800, 0.62: 900}
# What TextProbe.swift sets on each sample's paragraph style.
STYLES = {
    'arabic left': 'align=0', 'hebrew center': 'align=1', 'english forced rtl': 'direction=2', 'arabic justified': 'align=3', 'justified': 'align=3',
    'first line indent': 'first=30', 'hanging indent': 'head=30', 'tail inset': 'tail=-60', 'tail from start': 'tail=250', 'line spacing': 'spacing=8',
    'line height multiple': 'multiple=1.5', 'fixed line height': 'min=28\tmax=28', 'small line height': 'max=16', 'paragraph spacing': 'after=10\tbefore=4',
    'tabs': 'tab=100\ttab=240r', 'by character': 'break=1', 'hyphenated': 'hyphens=1',
}


def fields(sample, frame=None):
    text = sample['text'].replace('\\', '\\\\').replace('\n', '\\n').replace('\t', '\\t')
    weight = min(WEIGHTS, key=lambda w: abs(w - sample['weight']))
    out = [f"name={sample['name']}", f'text={text}', f"size={sample['size']}", f'weight={WEIGHTS[weight]}', f"width={sample['available']}", f"lines={sample['maxLines']}"]
    if sample['maxLines']: out.append('break=4')
    if sample['name'] in STYLES: out.append(STYLES[sample['name']])
    if frame: out.append('at=' + ','.join(map(str, frame)))
    return '\t'.join(out) + '\n'


def run(tool, lines, png=None):
    out = subprocess.run([tool] + ([png] if png else []), input=''.join(lines), text=True, capture_output=True, check=True).stdout
    result = {}
    for row in out.splitlines():
        name, width, height, *rest = row.split('\t')
        result[name] = float(width), float(height), [tuple(map(float, r.split(','))) for r in rest]
    return result


def main(tool, reference, output):
    os.makedirs(output, exist_ok=True)
    probe = json.load(open(f'{reference}/text-probe.json'))
    for page in probe['pages']:
        name = page['page']
        ours = run(tool, [fields(s) for s in page['samples']])
        print(f'== {name}')
        for s in page['samples']:
            w, h, lines = ours[s['name']]
            if 'lines' not in s: continue
            apple = [(l['start'], l['length']) for l in s['lines']]
            mine = [(int(l[0]), int(l[1])) for l in lines]
            note = []
            if apple != mine: note.append(f'lines {[a[1] for a in apple]} ours {[m[1] for m in mine]}')
            aw, ah = s['label']
            if abs(aw - w) > max(1, aw * 0.01) or abs(ah - h) > 0.7: note.append(f'label {aw:.1f} x {ah:.1f} ours {w:.1f} x {h:.1f}')
            print(f"{'  ' if not note else '! '}{s['name']:22} " + '; '.join(note))
        for size in (13, 17, 22, 34):
            rows = [(s, n) for s in page['samples'] for n in s.get('natural', []) if n[0] == size]
            got = run(tool, [fields(dict(s, size=size, available=0, maxLines=0)) for s, _ in rows]) if rows else {}
            bad = [f"{s['name']} {n[1]:.1f}x{n[2]:.1f} ours {got[s['name']][0]:.1f}x{got[s['name']][1]:.1f}" for s, n in rows
                   if abs(got[s['name']][0] - n[1]) > max(1, n[1] * 0.01) or abs(got[s['name']][1] - n[2]) > 0.7]
            if bad: print(f'  one line at {size}: ' + '; '.join(bad))
        frames = json.load(open(f'{reference}/page-{name}.json'))
        for part in range(1, frames['parts'] + 1):
            png = f'{output}/{name}-{part}.png'
            run(tool, [fields(s, frames['frames'][s['name']][1:]) for s in page['samples'] if frames['frames'][s['name']][0] == part], png)
            if os.path.exists(f'{reference}/{name}-{part}.png'):
                from PIL import Image
                a, b = Image.open(f'{reference}/{name}-{part}.png').convert('RGB'), Image.open(png).convert('RGB')
                both = Image.new('RGB', (a.width + b.width, a.height))
                both.paste(a, (0, 0)); both.paste(b, (a.width, 0)); both.save(png)


if __name__ == '__main__':
    if len(sys.argv) != 4: sys.exit(__doc__)
    main(*sys.argv[1:])
