// What Apple's <Foundation/Foundation.h> brings with it and GNUstep's doesn't. Compile Objective-C apps with
// `-include SIMFoundation.h`. Plain C and C++ files get the target macros, which Apple's system headers define there too.
#pragma once
#ifdef __OBJC__
#include <dispatch/dispatch.h>  // before the target macros, which would send it to Apple's own headers
#endif
#include <TargetConditionals.h>
#include <sys/stat.h>  // has fields named __unused on some systems, so it goes first
#ifndef __unused
#define __unused __attribute__((__unused__))
#endif
#ifdef __OBJC__
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#include <os/lock.h>
enum { kNilOptions = 0 };
#endif
