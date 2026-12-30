// Runtime part of the Dispatch module: the source protocols, and the message
// for sources that libdispatch refuses to create.
#import <Foundation/NSObject.h>
#include <dispatch/dispatch.h>
#include <objc/runtime.h>
#include <stdio.h>
#include <stdlib.h>

#define KINDS(X) X(mach_send) X(mach_recv) X(memorypressure) X(proc) X(read) \
  X(signal) X(timer) X(data_add) X(data_or) X(data_replace) X(vnode) X(write)

#define X(kind) @protocol OS_dispatch_source_##kind <OS_dispatch_source> @end
KINDS(X)
#undef X

__attribute__((constructor)) static void addSourceProtocols(void) {
  Class source = objc_lookUpClass("OS_dispatch_source");
  if (!source) return;
  class_addProtocol(source, @protocol(OS_dispatch_source));
#define X(kind) class_addProtocol(source, @protocol(OS_dispatch_source_##kind));
  KINDS(X)
#undef X
}

void _swift_dispatch_source_create_abort(void) {
  fprintf(stderr, "dispatch_source_create returned NULL, invalid parameters passed to dispatch_source_create\n");
  abort();
}
