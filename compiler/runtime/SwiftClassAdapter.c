#include "SwiftClassAdapter.h"
#include <assert.h>
#include <stdlib.h>
#include <string.h>

// libobjc2 v2.3 layouts (class.h, method.h, ivar.h, loader.c).
struct gs_method { IMP imp; SEL sel; const char *types; };
struct gs_method_list { struct gs_method_list *next; int count; size_t size; struct gs_method list[]; };
struct gs_ivar { const char *name, *type; int *offset; uint32_t size, flags; };
struct gs_ivar_list { int count; size_t size; struct gs_ivar list[]; };
struct gs_class {
  void *isa, *super; const char *name; long version; unsigned long info; long instance_size;
  struct gs_ivar_list *ivars; struct gs_method_list *methods; void *dtable; void *subclasses;
  IMP cxx_construct, cxx_destruct; void *sibling, *protocols, *extra; long abi_version; void *properties;
};
_Static_assert(sizeof(struct gs_class) == 17 * sizeof(void *), "libobjc2 class layout");
_Static_assert(offsetof(swift_gs_class, data) == sizeof(struct gs_class), "header layout");

struct gs_init { uint64_t version; void *sel[2]; void **cls_begin, **cls_end; void *rest[12]; };
extern void __objc_load(struct gs_init *);

static const apple_class_ro *ro_of(swift_gs_class *c) { return (void *)(c->data & ~(uintptr_t)7); }

static struct gs_method_list *convert_methods(const apple_method_list *in, struct gs_class *cls) {
  if (!in || !in->count) return NULL;
  struct gs_method_list *out = calloc(1, sizeof *out + in->count * sizeof(struct gs_method));
  out->size = sizeof(struct gs_method);
  for (uint32_t i = 0; i < in->count; i++) {
    const apple_method *m = &in->list[i];
    // libobjc2 calls C++-style constructors and destructors through the class, too.
    if (!strcmp(m->name, ".cxx_construct")) cls->cxx_construct = m->imp;
    if (!strcmp(m->name, ".cxx_destruct")) cls->cxx_destruct = m->imp;
    out->list[out->count++] = (struct gs_method){m->imp, sel_registerTypedName_np(m->name, m->types), m->types};
  }
  return out;
}

static struct gs_ivar_list *convert_ivars(const apple_ivar_list *in, size_t slide) {
  if (!in || !in->count) return NULL;
  struct gs_ivar_list *out = calloc(1, sizeof *out + in->count * sizeof(struct gs_ivar));
  out->size = sizeof(struct gs_ivar);
  for (uint32_t i = 0; i < in->count; i++) {
    const apple_ivar *v = &in->list[i];
    if (!v->offset) continue; // Swift fills these from the field offset vector.
    if (slide) *v->offset += slide; // fixed offsets are read-only
    // Swift offsets are 64-bit and libobjc2's are 32-bit: same address on little endian.
    // flags: unsafe ownership (3), log2 alignment at bit 3; Swift manages the references.
    out->list[out->count++] = (struct gs_ivar){v->name, v->type, (int *)v->offset, v->size, 3 | v->log2align << 3};
  }
  return out;
}

static void add_descriptions(Protocol *p, const apple_method_list *in, BOOL required, BOOL instance) {
  for (uint32_t i = 0; in && i < in->count; i++)
    protocol_addMethodDescription(p, sel_registerTypedName_np(in->list[i].name, in->list[i].types),
                                  in->list[i].types, required, instance);
}

// The registered protocol for a record Swift emitted, creating it if no
// Objective-C code in the process defines it.
static Protocol *protocol_for(const apple_protocol *in) {
  Protocol *p = objc_getProtocol(in->name);
  if (p) return p;
  if (!(p = objc_allocateProtocol(in->name))) return objc_getProtocol(in->name);
  for (uintptr_t i = 0; in->protocols && i < in->protocols->count; i++)
    protocol_addProtocol(p, protocol_for(in->protocols->list[i]));
  add_descriptions(p, in->methods, YES, YES);
  add_descriptions(p, in->classMethods, YES, NO);
  add_descriptions(p, in->optionalMethods, NO, YES);
  add_descriptions(p, in->optionalClassMethods, NO, NO);
  objc_registerProtocol(p);
  return p;
}

static void add_protocols(Class cls, const apple_protocol_list *in) {
  for (uintptr_t i = 0; in && i < in->count; i++) class_addProtocol(cls, protocol_for(in->list[i]));
}

static void add_methods(Class cls, const apple_method_list *in) {
  // A category's method wins over the class's own, as in Objective-C.
  for (uint32_t i = 0; in && i < in->count; i++)
    class_replaceMethod(cls, sel_registerTypedName_np(in->list[i].name, in->list[i].types),
                        in->list[i].imp, in->list[i].types);
}

static void convert(swift_gs_class *c, int meta, size_t swiftFields) {
  struct gs_class *g = (void *)c;
  const apple_class_ro *ro = ro_of(c);
  g->name = ro->name;
  g->info |= meta ? 1 : 0; // keeps the compiler's Swift bit
  g->methods = convert_methods(ro->methods, g);
  // A class object's size, Swift's fields included. libobjc2 keeps the
  // associated objects of an instance's hidden class after that many bytes.
  if (meta) { g->instance_size = sizeof(struct gs_class) + swiftFields; return; }
  // Slide fields if the Objective-C superclass is bigger than Swift assumed.
  size_t super = class_getInstanceSize((Class)c->superclass), slide = 0;
  if (super > ro->instanceStart) {
    size_t align = 1;
    if (ro->ivars)
      for (uint32_t i = 0; i < ro->ivars->count; i++)
        if (((size_t)1 << ro->ivars->list[i].log2align) > align) align = (size_t)1 << ro->ivars->list[i].log2align;
    slide = (super - ro->instanceStart + align - 1) & ~(align - 1);
  }
  g->ivars = convert_ivars(ro->ivars, slide);
  g->instance_size = ro->instanceSize + slide; // positive: offsets are final
}

enum { gs_flag_resolved = 1 << 9, gs_flag_swift = 1 << 30 };

static int is_swift(swift_gs_class *c) { return (((struct gs_class *)c)->info & gs_flag_swift) != 0; }
static int is_loaded(swift_gs_class *c) { return (((struct gs_class *)c)->info & gs_flag_resolved) != 0; }

__attribute__((visibility("default"))) void swift_gnustep_registerClass(swift_gs_class *cls) {
  if (!cls || !is_swift(cls) || is_loaded(cls)) return;
  // Swift superclasses may be later in the same image's list.
  if (cls->superclass && is_swift(cls->superclass)) swift_gnustep_registerClass(cls->superclass);
  // Flags, address point, instance size, alignment, class size, address point.
  const uint32_t *fields = (const uint32_t *)((const uintptr_t *)cls + 18);
  convert(cls->isa, 1, fields[4] - fields[5] - sizeof(struct gs_class));
  convert(cls, 0, 0);
  void *list[1] = {cls};
  struct gs_init init = {.cls_begin = list, .cls_end = list + 1};
  __objc_load(&init);
  add_protocols((Class)cls, ro_of(cls)->protocols);
}

__attribute__((visibility("default"))) void swift_gnustep_registerClasses(swift_gs_class **classes, size_t count) {
  for (size_t i = 0; i < count; i++)
    if (classes[i]) swift_gnustep_registerClass(classes[i]);
}

__attribute__((visibility("default"))) void swift_gnustep_registerImage(void *objcInit, swift_gs_class **begin, swift_gs_class **end,
    const apple_category **categories, const apple_category **categoriesEnd) {
  // Load the image's Clang classes first: Swift classes may inherit from them.
  // libobjc2 ignores the image's own later call for the same record.
  if (objcInit) __objc_load(objcInit);
  swift_gnustep_registerClasses(begin, end - begin);
  for (const apple_category **c = categories; c < categoriesEnd; c++) {
    if (!*c || !(*c)->cls) continue;
    add_methods((*c)->cls, (*c)->methods);
    add_methods(object_getClass((id)(*c)->cls), (*c)->classMethods);
    add_protocols((*c)->cls, (*c)->protocols);
  }
}

// Swift calls super through objc_msgSendSuper2, which libobjc2 doesn't have.
// The second field of the argument is the class whose superclass is searched.
struct super2 { id receiver; Class current; };
extern IMP objc_msg_lookup_super(struct objc_super *, SEL);

__attribute__((used, visibility("hidden")))
IMP swift_gnustep_lookupSuper2(struct super2 *s, SEL sel) {
  struct objc_super up;
  up.receiver = s->receiver;
  ((Class *)&up)[1] = class_getSuperclass(s->current);
  return objc_msg_lookup_super(&up, sel);
}

#if defined(__x86_64__) && defined(__ELF__)
#define SUPER2(NAME, SUPER, SEL, SLOT)                                         \
  __asm__(".text\n.globl " NAME "\n.type " NAME ",@function\n.p2align 4\n"     \
          NAME ":\n.cfi_startproc\n"                                           \
          "endbr64\npushq %rbp\n.cfi_def_cfa_offset 16\n"                      \
          ".cfi_offset %rbp, -16\nmovq %rsp, %rbp\n"                           \
          ".cfi_def_cfa_register %rbp\nsubq $192, %rsp\n"                      \
          "movq %rdi, 0(%rsp)\nmovq %rsi, 8(%rsp)\nmovq %rdx, 16(%rsp)\n"      \
          "movq %rcx, 24(%rsp)\nmovq %r8, 32(%rsp)\nmovq %r9, 40(%rsp)\n"      \
          "movq %rax, 48(%rsp)\n"                                              \
          "movaps %xmm0, 64(%rsp)\nmovaps %xmm1, 80(%rsp)\n"                   \
          "movaps %xmm2, 96(%rsp)\nmovaps %xmm3, 112(%rsp)\n"                  \
          "movaps %xmm4, 128(%rsp)\nmovaps %xmm5, 144(%rsp)\n"                 \
          "movaps %xmm6, 160(%rsp)\nmovaps %xmm7, 176(%rsp)\n"                 \
          "movq " SUPER ", %r10\nmovq " SEL ", %rsi\nmovq %r10, %rdi\n"        \
          "movq (%r10), %r11\nmovq %r11, " SLOT "\n"                           \
          "callq swift_gnustep_lookupSuper2\nmovq %rax, %r11\n"                \
          "movaps 64(%rsp), %xmm0\nmovaps 80(%rsp), %xmm1\n"                   \
          "movaps 96(%rsp), %xmm2\nmovaps 112(%rsp), %xmm3\n"                  \
          "movaps 128(%rsp), %xmm4\nmovaps 144(%rsp), %xmm5\n"                 \
          "movaps 160(%rsp), %xmm6\nmovaps 176(%rsp), %xmm7\n"                 \
          "movq 0(%rsp), %rdi\nmovq 8(%rsp), %rsi\nmovq 16(%rsp), %rdx\n"      \
          "movq 24(%rsp), %rcx\nmovq 32(%rsp), %r8\nmovq 40(%rsp), %r9\n"      \
          "movq 48(%rsp), %rax\nleave\n.cfi_def_cfa %rsp, 8\n"                 \
          "jmpq *%r11\n.cfi_endproc\n.size " NAME ", .-" NAME "\n")
SUPER2("objc_msgSendSuper2", "%rdi", "%rsi", "0(%rsp)");
SUPER2("objc_msgSendSuper2_stret", "%rsi", "%rdx", "8(%rsp)");
#elif defined(__aarch64__) && defined(__ELF__)
__asm__(".text\n.globl objc_msgSendSuper2\n.type objc_msgSendSuper2,%function\n"
        ".p2align 4\nobjc_msgSendSuper2:\n.cfi_startproc\n"
        "stp x29, x30, [sp, #-224]!\n.cfi_def_cfa_offset 224\n"
        ".cfi_offset x29, -224\n.cfi_offset x30, -216\n"
        "ldr x9, [x0]\nstp x9, x1, [sp, #16]\nstp x2, x3, [sp, #32]\n"
        "stp x4, x5, [sp, #48]\nstp x6, x7, [sp, #64]\nstr x8, [sp, #80]\n"
        "stp q0, q1, [sp, #96]\nstp q2, q3, [sp, #128]\n"
        "stp q4, q5, [sp, #160]\nstp q6, q7, [sp, #192]\n"
        "bl swift_gnustep_lookupSuper2\nmov x16, x0\n"
        "ldp q0, q1, [sp, #96]\nldp q2, q3, [sp, #128]\n"
        "ldp q4, q5, [sp, #160]\nldp q6, q7, [sp, #192]\n"
        "ldp x0, x1, [sp, #16]\nldp x2, x3, [sp, #32]\n"
        "ldp x4, x5, [sp, #48]\nldp x6, x7, [sp, #64]\nldr x8, [sp, #80]\n"
        "ldp x29, x30, [sp], #224\n.cfi_def_cfa_offset 0\n"
        "br x16\n.cfi_endproc\n");
#endif
