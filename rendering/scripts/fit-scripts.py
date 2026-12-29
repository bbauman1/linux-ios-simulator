#!/usr/bin/env python3
"""Fits src/system_scripts.inc to the widths of whole strings in test-apps/text-probe.

usage: fit-scripts.py <reference folder> <build folder>

Rebuilds the library a few times. Scale (except where SCALED) and shift stay as they are in the table: they were set by
eye, from the pictures that compare-text.py makes. Only the letter spacing is worked out.
"""
import importlib.util, json, os, re, subprocess, sys, unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
TABLE = os.path.join(HERE, '../src/system_scripts.inc')
SAMPLES = {
    ('HAN', 400): ['chinese', 'traditional', 'shared characters'], ('HIRAGANA', 400): ['japanese'], ('HANGUL', 400): ['korean'], ('HANGUL', 700): ['korean bold'],
    ('ARABIC', 400): ['arabic', 'persian urdu'], ('ARABIC', 700): ['arabic bold'], ('HEBREW', 400): ['hebrew'], ('HEBREW', 700): ['hebrew bold'],
    ('GREEK', 400): ['greek'], ('THAI', 400): ['thai'], ('BENGALI', 400): ['bengali'], ('TAMIL', 400): ['tamil'], ('DEVANAGARI', 400): ['hindi'],
    ('GEORGIAN', 400): ['georgian armenian'], ('ARMENIAN', 400): ['georgian armenian'],
}
SCALED = {'ARABIC', 'THAI', 'BENGALI', 'TAMIL', 'DEVANAGARI'}  # the letters themselves are a different size; joined letters can't be spaced


def main(reference, build):
    spec = importlib.util.spec_from_file_location('compare_text', os.path.join(HERE, 'compare-text.py'))
    compare = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(compare)
    probe = {s['name']: s for p in json.load(open(f'{reference}/text-probe.json'))['pages'] for s in p['samples']}
    head, *lines = open(TABLE).read().splitlines()
    rows = {}
    for l in lines:
        name, *v = re.findall(r'USCRIPT_\w+|-?[\d.]+(?:e-?\d+)?', l)
        rows[name[8:], int(v[0])] = [float(x) for x in v[1:]]
    for turn in range(4):
        subprocess.run(['ninja', '-C', build], check=True, stdout=subprocess.DEVNULL)
        for key, names in SAMPLES.items():
            row, errors = rows[key], []
            for i, size in enumerate((13, 17, 22, 34)):
                ours = compare.run(f'{build}/tests/simrender_text', [compare.fields(dict(probe[n], size=size, available=0, maxLines=0)) for n in names])
                want = sum(next(x[1] for x in probe[n]['natural'] if x[0] == size) for n in names)
                got = sum(ours[n][0] for n in names)
                letters = sum(1 for n in names for c in probe[n]['text'] if ord(c) >= 0x250 and unicodedata.category(c) not in ('Mn', 'Zs', 'Cf'))
                errors.append((want / got, (want - got) / letters / size))
            print(turn, *key, ' '.join(f'{(1 / e[0] - 1) * 100:+.2f}%' for e in errors))
            if key[0] in SCALED and (turn < 2 or key[0] == 'ARABIC'):
                for cut in (0, 1): row[cut] *= (errors[2 * cut][0] + errors[2 * cut + 1][0]) / 2
            else:
                for i in range(4): row[4 + i] += errors[i][1]
        out = [head] + ['    {USCRIPT_%s, %d, {%.4g, %.4g}, {%.4g, %.4g}, {%s}},' % (*k, *v[:4], ', '.join(f'{x:.4f}' for x in v[4:])) for k, v in rows.items()]
        open(TABLE, 'w').write('\n'.join(out) + '\n')
    subprocess.run(['ninja', '-C', build], check=True, stdout=subprocess.DEVNULL)


if __name__ == '__main__':
    if len(sys.argv) != 3: sys.exit(__doc__)
    main(*sys.argv[1:])
