#include "SimSound/simsound.h"

// Swift's own way to call: the class goes where a method finds its object, and an error comes back in a register.
typedef __attribute__((swiftcall)) void *Make(SimSoundUnitKind, uint32_t, __attribute__((swift_context)) const void *, __attribute__((swift_error_result)) void **);
void *simsound_make_unit(const void *make, const void *type, SimSoundUnitKind kind, uint32_t options, void **error) {
    void *failed = 0, *made = ((Make *)make)(kind, options, type, &failed);
    *error = failed;
    return failed ? 0 : made;
}
