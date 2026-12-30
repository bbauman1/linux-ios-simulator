// QuickJS without its macros and structs, for Swift. A value is a pointer to a counted QuickJS value.
#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
typedef struct js_machine js_machine;
typedef struct js_context js_context;
typedef struct js_value js_value;
typedef enum { js_undefined, js_null, js_bool, js_number, js_string, js_symbol, js_bigint, js_object, js_array, js_date, js_function } js_kind;

// Swift's side: calls a function that Swift made, and drops an object of Swift's that JavaScript no longer holds.
// A call returns a value to hand over. If it sets *thrown, the value is thrown.
typedef js_value *(*js_calls)(void *object, js_context *context, js_value *this_value, js_value **arguments, int count, bool *thrown);
void js_set_hooks(js_calls call, void (*release)(void *object));

js_machine *js_machine_new(void);
void js_machine_free(js_machine *);
void js_enter(js_machine *);  // before use on any thread: measures the stack from here
js_context *js_context_new(js_machine *, void *owner);
void js_context_free(js_context *);
void *js_context_owner(js_context *);
void js_run_jobs(js_context *);

js_value *js_retain(js_context *, js_value *);
void js_release(js_context *, js_value *);
// These return NULL if JavaScript threw. js_take_exception gives what it threw.
js_value *js_take_exception(js_context *);
js_value *js_eval(js_context *, const char *code, size_t length, const char *file);
js_value *js_get(js_context *, js_value *, const char *name, size_t length);
js_value *js_get_key(js_context *, js_value *, js_value *key);
bool js_set_key(js_context *, js_value *, js_value *key, js_value *value);
int js_has_key(js_context *, js_value *, js_value *key);
int js_delete_key(js_context *, js_value *, js_value *key);
js_value *js_keys(js_context *, js_value *);
js_value *js_call(js_context *, js_value *function, js_value *this_value, js_value **arguments, int count);
js_value *js_construct(js_context *, js_value *function, js_value **arguments, int count);
int js_instance_of(js_context *, js_value *, js_value *constructor);
int js_equal(js_context *, js_value *, js_value *, bool strict);
js_kind js_kind_of(js_context *, js_value *);
bool js_to_bool(js_context *, js_value *);
bool js_to_double(js_context *, js_value *, double *);
char *js_to_string(js_context *, js_value *, size_t *length);  // free() it

js_value *js_global(js_context *);
js_value *js_new_undefined(js_context *);
js_value *js_new_null(js_context *);
js_value *js_new_bool(js_context *, bool);
js_value *js_new_number(js_context *, double);
js_value *js_new_string(js_context *, const char *, size_t length);
js_value *js_new_symbol(js_context *, const char *);
js_value *js_new_object(js_context *);
js_value *js_new_array(js_context *);
js_value *js_new_date(js_context *, double milliseconds);
js_value *js_new_promise(js_context *, js_value **resolve, js_value **reject);
js_value *js_new_function(js_context *, void *object);  // both own the object, until the release hook
js_value *js_new_wrapper(js_context *, void *object);
void *js_wrapped(js_value *);  // the object of a wrapper, or NULL
