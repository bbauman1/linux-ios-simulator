// The checks that Apple's sample code uses. Clean room.
#pragma once
#define __Check_Compile_Time(x) _Static_assert(x, #x)
#define __Verify(x) ((void)(x))
#define __Require_Quiet(x, label) __Require(x, label)
#define __Require_noErr_Quiet(e, label) __Require_noErr(e, label)
#define __Require_Action(x, label, action) do { if (!(x)) { { action; } goto label; } } while (0)
#define __Require_Action_Quiet(x, label, action) __Require_Action(x, label, action)
#define __Require_noErr_Action(e, label, action) __Require_Action((e) == 0, label, action)
#define __Require_noErr_Action_Quiet(e, label, action) __Require_Action((e) == 0, label, action)
#define __Require(x, label) do { if (!(x)) goto label; } while (0)
#define __Require_noErr(e, label) do { if ((e) != 0) goto label; } while (0)
