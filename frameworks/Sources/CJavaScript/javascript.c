#include "javascript.h"
#include "quickjs.h"
#include <stdlib.h>
#include <string.h>

struct js_machine { JSRuntime *runtime; };
struct js_value { JSValue v; };
static JSClassID holder_class, wrapper_class;
static js_calls call_hook;
static void (*release_hook)(void *);
#define C(context) ((JSContext *)(context))

void js_set_hooks(js_calls call, void (*release)(void *)) { call_hook = call; release_hook = release; }
static js_value *box(JSValue v) { js_value *b = malloc(sizeof *b); b->v = v; return b; }
static js_value *result(JSValue v) { return JS_IsException(v) ? NULL : box(v); }
static JSValue unbox(JSContext *c, js_value *b) { JSValue v = b->v; free(b); (void)c; return v; }

static void drop(JSRuntime *rt, JSValueConst v) {
  (void)rt; JSClassID id; void *object = JS_GetAnyOpaque(v, &id);
  if (object) release_hook(object);
}
js_machine *js_machine_new(void) {
  js_machine *m = malloc(sizeof *m); m->runtime = JS_NewRuntime();
  static const JSClassDef holder = {.class_name = "Function", .finalizer = drop}, wrapper = {.class_name = "Object", .finalizer = drop};
  // The numbers are the same in each machine.
  JS_NewClassID(m->runtime, &holder_class); JS_NewClassID(m->runtime, &wrapper_class);
  JS_NewClass(m->runtime, holder_class, &holder); JS_NewClass(m->runtime, wrapper_class, &wrapper);
  JS_SetMaxStackSize(m->runtime, 384 * 1024);  // threads of a dispatch queue have 512 KB or more
  return m;
}
void js_machine_free(js_machine *m) { JS_FreeRuntime(m->runtime); free(m); }
void js_enter(js_machine *m) { JS_UpdateStackTop(m->runtime); }
js_context *js_context_new(js_machine *m, void *owner) {
  JSContext *c = JS_NewContext(m->runtime); JS_SetContextOpaque(c, owner);
  JSValue proto = JS_NewObject(c); JS_SetClassProto(c, wrapper_class, proto);
  return (js_context *)c;
}
void js_context_free(js_context *c) { JS_FreeContext(C(c)); }
void *js_context_owner(js_context *c) { return JS_GetContextOpaque(C(c)); }
void js_run_jobs(js_context *c) { JSContext *other; while (JS_ExecutePendingJob(JS_GetRuntime(C(c)), &other) != 0) {} }

js_value *js_retain(js_context *c, js_value *b) { return box(JS_DupValue(C(c), b->v)); }
void js_release(js_context *c, js_value *b) { JS_FreeValue(C(c), b->v); free(b); }
js_value *js_take_exception(js_context *c) { return box(JS_GetException(C(c))); }
js_value *js_eval(js_context *c, const char *code, size_t length, const char *file) { return result(JS_Eval(C(c), code, length, file, JS_EVAL_TYPE_GLOBAL)); }
js_value *js_get(js_context *c, js_value *b, const char *name, size_t length) {
  JSAtom atom = JS_NewAtomLen(C(c), name, length); JSValue v = JS_GetProperty(C(c), b->v, atom); JS_FreeAtom(C(c), atom); return result(v);
}
js_value *js_get_key(js_context *c, js_value *b, js_value *key) {
  JSAtom atom = JS_ValueToAtom(C(c), key->v); if (atom == JS_ATOM_NULL) return NULL;
  JSValue v = JS_GetProperty(C(c), b->v, atom); JS_FreeAtom(C(c), atom); return result(v);
}
bool js_set_key(js_context *c, js_value *b, js_value *key, js_value *value) {
  JSAtom atom = JS_ValueToAtom(C(c), key->v); if (atom == JS_ATOM_NULL) return false;
  int done = JS_SetProperty(C(c), b->v, atom, JS_DupValue(C(c), value->v)); JS_FreeAtom(C(c), atom); return done >= 0;
}
int js_has_key(js_context *c, js_value *b, js_value *key) {
  JSAtom atom = JS_ValueToAtom(C(c), key->v); if (atom == JS_ATOM_NULL) return -1;
  int has = JS_HasProperty(C(c), b->v, atom); JS_FreeAtom(C(c), atom); return has;
}
int js_delete_key(js_context *c, js_value *b, js_value *key) {
  JSAtom atom = JS_ValueToAtom(C(c), key->v); if (atom == JS_ATOM_NULL) return -1;
  int done = JS_DeleteProperty(C(c), b->v, atom, 0); JS_FreeAtom(C(c), atom); return done;
}
js_value *js_keys(js_context *c, js_value *b) {
  JSPropertyEnum *names; uint32_t count;
  if (JS_GetOwnPropertyNames(C(c), &names, &count, b->v, JS_GPN_STRING_MASK | JS_GPN_ENUM_ONLY) < 0) return NULL;
  JSValue list = JS_NewArray(C(c));
  for (uint32_t i = 0; i < count; i++) JS_SetPropertyUint32(C(c), list, i, JS_AtomToString(C(c), names[i].atom));
  JS_FreePropertyEnum(C(c), names, count);
  return box(list);
}
js_value *js_call(js_context *c, js_value *f, js_value *this_value, js_value **arguments, int count) {
  JSValue *list = malloc(sizeof(JSValue) * (count + 1)); for (int i = 0; i < count; i++) list[i] = arguments[i]->v;
  JSValue v = JS_Call(C(c), f->v, this_value ? this_value->v : JS_UNDEFINED, count, (JSValueConst *)list); free(list); return result(v);
}
js_value *js_construct(js_context *c, js_value *f, js_value **arguments, int count) {
  JSValue *list = malloc(sizeof(JSValue) * (count + 1)); for (int i = 0; i < count; i++) list[i] = arguments[i]->v;
  JSValue v = JS_CallConstructor(C(c), f->v, count, (JSValueConst *)list); free(list); return result(v);
}
int js_instance_of(js_context *c, js_value *b, js_value *constructor) { return JS_IsInstanceOf(C(c), b->v, constructor->v); }
int js_equal(js_context *c, js_value *a, js_value *b, bool strict) { return strict ? JS_IsStrictEqual(C(c), a->v, b->v) : JS_IsEqual(C(c), a->v, b->v); }
js_kind js_kind_of(js_context *c, js_value *b) {
  JSValue v = b->v;
  if (JS_IsUndefined(v)) return js_undefined;
  if (JS_IsNull(v)) return js_null;
  if (JS_IsBool(v)) return js_bool;
  if (JS_IsNumber(v)) return js_number;
  if (JS_IsString(v)) return js_string;
  if (JS_IsSymbol(v)) return js_symbol;
  if (JS_IsBigInt(v)) return js_bigint;
  return JS_IsArray(v) ? js_array : JS_IsDate(v) ? js_date : JS_IsFunction(C(c), v) ? js_function : js_object;
}
bool js_to_bool(js_context *c, js_value *b) { return JS_ToBool(C(c), b->v) > 0; }
bool js_to_double(js_context *c, js_value *b, double *out) { return JS_ToFloat64(C(c), out, b->v) == 0; }
char *js_to_string(js_context *c, js_value *b, size_t *length) {
  const char *text = JS_ToCStringLen(C(c), length, b->v); if (!text) return NULL;
  char *copy = malloc(*length + 1); memcpy(copy, text, *length + 1); JS_FreeCString(C(c), text); return copy;
}

js_value *js_global(js_context *c) { return box(JS_GetGlobalObject(C(c))); }
js_value *js_new_undefined(js_context *c) { (void)c; return box(JS_UNDEFINED); }
js_value *js_new_null(js_context *c) { (void)c; return box(JS_NULL); }
js_value *js_new_bool(js_context *c, bool b) { return box(JS_NewBool(C(c), b)); }
js_value *js_new_number(js_context *c, double d) { return box(JS_NewNumber(C(c), d)); }
js_value *js_new_string(js_context *c, const char *text, size_t length) { return box(JS_NewStringLen(C(c), text, length)); }
js_value *js_new_symbol(js_context *c, const char *name) { return box(JS_NewSymbol(C(c), name, false)); }
js_value *js_new_object(js_context *c) { return box(JS_NewObject(C(c))); }
js_value *js_new_array(js_context *c) { return box(JS_NewArray(C(c))); }
js_value *js_new_date(js_context *c, double ms) { return box(JS_NewDate(C(c), ms)); }
js_value *js_new_promise(js_context *c, js_value **resolve, js_value **reject) {
  JSValue both[2], promise = JS_NewPromiseCapability(C(c), both); if (JS_IsException(promise)) return NULL;
  *resolve = box(both[0]); *reject = box(both[1]); return box(promise);
}
static JSValue call_swift(JSContext *c, JSValueConst this_value, int count, JSValueConst *arguments, int magic, JSValue *data) {
  (void)magic;
  js_value self = {this_value}, *list = malloc(sizeof(js_value) * (count + 1)), **pointers = malloc(sizeof(void *) * (count + 1));
  for (int i = 0; i < count; i++) { list[i].v = arguments[i]; pointers[i] = &list[i]; }
  bool thrown = false;
  JSValue v = unbox(c, call_hook(JS_GetOpaque(data[0], holder_class), (js_context *)c, &self, pointers, count, &thrown));
  free(list); free(pointers);
  return thrown ? JS_Throw(c, v) : v;
}
js_value *js_new_function(js_context *c, void *object) {
  JSValue holder = JS_NewObjectClass(C(c), holder_class); JS_SetOpaque(holder, object);
  JSValue f = JS_NewCFunctionData(C(c), call_swift, 0, 0, 1, (JSValueConst *)&holder); JS_FreeValue(C(c), holder); return result(f);
}
js_value *js_new_wrapper(js_context *c, void *object) { JSValue v = JS_NewObjectClass(C(c), wrapper_class); JS_SetOpaque(v, object); return box(v); }
void *js_wrapped(js_value *b) { return JS_GetOpaque(b->v, wrapper_class); }
