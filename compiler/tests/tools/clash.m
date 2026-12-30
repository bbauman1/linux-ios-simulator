// Lists methods that hide a superclass's method of the same name but with other argument or result types.
// The runtime finds methods by name alone, as Apple's does, so such a pair breaks whoever calls the hidden one.
// usage: clash library...    (build: clang -D_GNU_SOURCE -fobjc-runtime=gnustep-2.0 clash.m -lobjc -ldl)
#import <objc/runtime.h>
#import <stdio.h>
#import <string.h>
#import <dlfcn.h>
static void plain(const char *t, char *o) {   // drop sizes, qualifiers and class names, and treat like-sized integers as one
  for (; *t; t++) {
    if (strchr("0123456789rnNoORVA!", *t)) continue;
    if (*t == '"') { t = strchr(t + 1, '"'); continue; }
    if (*t == '{' ) { *o++ = '{'; while (*t && *t != '=' && *t != '}') { *o++ = *t; t++; } int d = 1; if (*t == '=') while (d && *++t) d += (*t == '{') - (*t == '}'); continue; }
    char c = *t; if (c == 'Q' || c == 'L' || c == 'l') c = 'q'; if (c == 'I') c = 'i'; if (c == 'C' || c == 'c') c = 'B'; if (c == '#') c = '@';
    if (c == '^' ) { *o++ = '^'; if (t[1] && t[1] != '{' && t[1] != '^') t++; continue; } if (c == '*') c = '^';
    if (c == '?' ) continue;
    *o++ = c;
  } *o = 0;
}
int main(int argc, char **argv) {
  for (int i = 1; i < argc; i++) if (!dlopen(argv[i], RTLD_NOW | RTLD_GLOBAL)) printf("%s\n", dlerror());
  unsigned n; Class *all = objc_copyClassList(&n);
  for (unsigned i = 0; i < n; i++) for (int meta = 0; meta < 2; meta++) {
    Class c = meta ? object_getClass(all[i]) : all[i], s = class_getSuperclass(c); if (!s) continue;
    unsigned k; Method *m = class_copyMethodList(c, &k);
    for (unsigned j = 0; j < k; j++) {
      SEL sel = method_getName(m[j]); Method up = class_getInstanceMethod(s, sel); if (!up || sel_getName(sel)[0] == '.') continue;
      char a[4096], b[4096]; const char *x = method_getTypeEncoding(m[j]), *y = method_getTypeEncoding(up); if (!x || !y || strlen(x) > 4000 || strlen(y) > 4000) continue; plain(x, a); plain(y, b);
      if (strcmp(a, b)) { Dl_info d; void *imp = (void *)method_getImplementation(m[j]); const char *lib = dladdr(imp, &d) && d.dli_fname ? strrchr(d.dli_fname, '/') + 1 : "?"; printf("%s %c[%s %s] %s / %s\n", lib, "-+"[meta], class_getName(c), sel_getName(sel), a, b); }
    }
  }
}
