// Every Swift file imports this module, so C types in it seem to be its own. swift-nio takes this one from the system's <sys/timerfd.h>,
// and may use it in inlined code only if it comes from a module that the file names. So leave it to whoever asks for it.
#define __itimerspec_defined 1
struct itimerspec;
#include <time.h>
#undef __itimerspec_defined
#include <objc/objc.h>
#include <objc/runtime.h>
#include <objc/message.h>
#include <Foundation/NSObject.h>
