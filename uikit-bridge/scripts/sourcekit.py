"""Asks the stock toolchain's sourcekitd how Swift sees a clang module."""
import ctypes as C, json

def module_info(toolchain, module, args):
    """docinfo for `module` as a dict: key.sourcetext, and key.entities with names, USRs and offsets."""
    lib = C.CDLL(f"{toolchain}/lib/libsourcekitdInProc.so")
    P = C.c_void_p
    class Variant(C.Structure): _fields_ = [("data", C.c_uint64 * 3)]
    def fn(name, result, *arguments):
        f = getattr(lib, "sourcekitd_" + name); f.restype = result; f.argtypes = arguments; return f
    uid = fn("uid_get_from_cstr", P, C.c_char_p)
    string = fn("request_string_create", P, C.c_char_p)
    from_uid = fn("request_uid_create", P, P)
    dictionary = fn("request_dictionary_create", P, P, P, C.c_size_t)
    put = fn("request_dictionary_set_value", None, P, P, P)
    array = fn("request_array_create", P, P, C.c_size_t)
    append = fn("request_array_set_value", None, P, C.c_size_t, P)
    send = fn("send_request_sync", P, P)
    is_error = fn("response_is_error", C.c_bool, P)
    describe = fn("response_description_copy", C.c_char_p, P)
    value = fn("response_get_value", Variant, P)
    as_json = fn("variant_json_description_copy", C.c_char_p, Variant)
    fn("initialize", None)()
    flags = array(None, 0)
    for a in args: append(flags, C.c_size_t(-1).value, string(a.encode()))
    request = dictionary(None, None, 0)
    for key, v in {"key.request": from_uid(uid(b"source.request.docinfo")), "key.modulename": string(module.encode()), "key.compilerargs": flags}.items():
        put(request, uid(key.encode()), v)
    response = send(request)
    if is_error(response): raise SystemExit(f"sourcekitd: {describe(response).decode()}")
    return json.loads(as_json(value(response)), strict=False)
