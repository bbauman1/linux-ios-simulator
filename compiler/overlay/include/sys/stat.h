// For Swift, struct stat and its constants have to come from one module. In a second copy, what SimDarwin adds to them is missing:
// st_mtimespec, and sizes as Int64. So a header of an app that asks for this file gets Foundation's.
#if defined(__swift__) && !__building_module(Foundation) && !__building_module(SwiftGlibc) && !__building_module(SimDarwin) && !__building_module(ObjectiveC) && !__building_module(CoreFoundation) && \
    !__building_module(Dispatch) && __has_include(<Foundation/Foundation.h>)
#pragma clang module import Foundation
#else
#include_next <sys/stat.h>
#endif
