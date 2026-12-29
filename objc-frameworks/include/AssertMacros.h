// The checks that Apple's sample code uses. Clean room.
#pragma once
#define __Check_Compile_Time(x) _Static_assert(x, #x)
#define __Verify(x) ((void)(x))
#define __Require(x, label) do { if (!(x)) goto label; } while (0)
#define __Require_noErr(e, label) do { if ((e) != 0) goto label; } while (0)
