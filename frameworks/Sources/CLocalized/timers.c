// Foundation's Timer on Linux keeps itself: it takes a hold of itself for Core Foundation and gives it no way to let go, so every timer,
// and what its block holds, stays in memory for good. An app that repeats an effect makes many a second.
// Foundation makes the timer with CFRunLoopTimerCreate through its own jump table. This puts a function there that says how to let go,
// which Core Foundation then does when the timer has fired or is invalidated, as on iOS.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <elf.h>
#include <link.h>
#include <string.h>
#include <unistd.h>
#include <sys/mman.h>

typedef struct { long version; void *info; const void *(*retain)(const void *); void (*release)(const void *); void *describe; } Context;
typedef void *(*Create)(void *, double, double, unsigned long, long, void *, Context *);
extern void *swift_retain(void *);
extern void swift_release(void *);
static Create original;
static uintptr_t start, end;  // of Foundation

static const void *keep(const void *timer) { return swift_retain((void *)timer); }
static void let_go(const void *timer) { swift_release((void *)timer); }

static void *create(void *allocator, double date, double interval, unsigned long flags, long order, void *call, Context *context) {
  // Only Foundation's own Timer has its function inside of Foundation and neither of the two.
  if (!context || !context->info || context->retain || context->release || (uintptr_t)call < start || (uintptr_t)call >= end)
    return original(allocator, date, interval, flags, order, call, context);
  Context with = *context;
  with.retain = keep;
  with.release = let_go;
  void *timer = original(allocator, date, interval, flags, order, call, &with);
  if (timer) swift_release(context->info);  // Core Foundation has its own hold now
  return timer;
}

static int patch(struct dl_phdr_info *info, size_t size, void *unused) {
  (void)size; (void)unused;
  if (!info->dlpi_name || !strstr(info->dlpi_name, "/libFoundation.so")) return 0;
  const ElfW(Dyn) *dynamic = 0;
  for (int i = 0; i < info->dlpi_phnum; i++) {
    const ElfW(Phdr) *p = &info->dlpi_phdr[i];
    if (p->p_type == PT_DYNAMIC) dynamic = (const void *)(info->dlpi_addr + p->p_vaddr);
    if (p->p_type == PT_LOAD && p->p_flags & PF_X) { start = info->dlpi_addr + p->p_vaddr; end = start + p->p_memsz; }
  }
  const ElfW(Rela) *calls = 0; size_t length = 0; const ElfW(Sym) *symbols = 0; const char *names = 0;
  for (; dynamic && dynamic->d_tag != DT_NULL; dynamic++) switch (dynamic->d_tag) {  // glibc has made the addresses absolute
    case DT_JMPREL: calls = (const void *)dynamic->d_un.d_ptr; break;
    case DT_PLTRELSZ: length = dynamic->d_un.d_val; break;
    case DT_SYMTAB: symbols = (const void *)dynamic->d_un.d_ptr; break;
    case DT_STRTAB: names = (const void *)dynamic->d_un.d_ptr; break;
  }
  if (!calls || !symbols || !names) return 1;
  for (size_t i = 0; i < length / sizeof *calls; i++) {
    if (strcmp(names + symbols[ELF64_R_SYM(calls[i].r_info)].st_name, "CFRunLoopTimerCreate")) continue;
    void **slot = (void **)(info->dlpi_addr + calls[i].r_offset);
    uintptr_t page = (uintptr_t)slot & ~((uintptr_t)getpagesize() - 1);
    if (!mprotect((void *)page, getpagesize(), PROT_READ | PROT_WRITE)) *slot = (void *)create;
    break;
  }
  return 1;
}

__attribute__((constructor)) static void release_timers(void) {
  original = (Create)dlsym(RTLD_DEFAULT, "CFRunLoopTimerCreate");
  if (original) dl_iterate_phdr(patch, 0);
}
