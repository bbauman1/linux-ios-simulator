// Swift has its own UTType, a structure. Objective-C code gets the class from objc-frameworks/.
#if !defined(__swift__) && __has_include_next(<UniformTypeIdentifiers/UniformTypeIdentifiers.h>)
#include_next <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#endif
