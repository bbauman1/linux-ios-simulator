"""one-libc.py <SwiftGlibc.h> <folder>: headers for Swift's importer that stand in front of glibc's.

glibc's headers belong to no module, so each module that includes one brings its own copy of stat, timespec, off_t and the like.
Which copy Swift takes depends on the order of the imports. In the wrong one, what SimDarwin adds (st_mtimespec, sizes as Int64) is
missing, or a name is ambiguous. With these headers every module gets them from one place, SimDarwin, which passes on SwiftGlibc.
Only Swift's importer gets the folder (flags.sh). Compiling C and Objective-C isn't affected."""
import glob, os, re, sys
source, out = sys.argv[1:]
# The compiler's own, or needed before anything else
skip = {'stdc-predef.h', 'features.h', 'complex.h', 'float.h', 'inttypes.h', 'iso646.h', 'limits.h', 'stdarg.h', 'stdbool.h', 'stddef.h', 'stdint.h', 'tgmath.h'}
names = [h for h in re.findall(r'^#include <([^>]+)>', open(source).read(), re.M) if h not in skip]
names = [h for h in names if glob.glob('/usr/include/' + h) or glob.glob('/usr/include/*-linux-gnu/' + h)]
if not names: sys.exit(f'{source} names no headers')
for name in names:
    path = os.path.join(out, name); os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, 'w').write(f'''#if defined(__swift__) && !defined(__cplusplus) && !__building_module(SwiftGlibc) && !__building_module(SimDarwin) && !__building_module(SwiftOverlayShims)
#pragma clang module import SimDarwin
#else
#include_next <{name}>
#endif
''')
