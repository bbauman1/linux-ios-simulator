// For Swift, struct stat and its constants have to come from one module. In a second copy, what SimDarwin adds to them is missing:
// st_mtimespec, and sizes as Int64. So a header of an app that asks for this file gets Foundation's. Not the modules that Foundation needs itself.
#if defined(__swift__) && !__building_module(Foundation) && !__building_module(SwiftGlibc) && !__building_module(SwiftOverlayShims) && !__building_module(SimDarwin) && !__building_module(ObjectiveC) && \
    !__building_module(CoreFoundation) && !__building_module(Dispatch) && !__building_module(_DispatchOverlayShims) && !__building_module(_FoundationCShims) && \
    __has_include(<Foundation/Foundation.h>)
#pragma clang module import Foundation
#else
#include_next <sys/stat.h>
#endif
