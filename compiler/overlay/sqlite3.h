// As in Apple's SDK, <sqlite3.h> is the module SQLite3, which also brings the library along.
#if __has_feature(modules) && !__building_module(SQLite3)
#pragma clang module import SQLite3
#else
#include_next <sqlite3.h>
#endif
