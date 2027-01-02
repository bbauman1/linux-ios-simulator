// The Objective-C runtime and GNUstep's Foundation as plain C, for Swift built without Objective-C interop.
// Objects, classes, selectors and method pointers are all void *. Functions that return an object return it
// autoreleased unless they say otherwise.
#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#pragma clang assume_nonnull begin

typedef void *_Nullable so_ref;
typedef struct { double a, b; } SO2;            // CGPoint, CGSize, CGVector, UIOffset
typedef struct { double a, b, c, d; } SO4;      // CGRect, UIEdgeInsets, NSDirectionalEdgeInsets
typedef struct { double a, b, c, d, e, f; } SO6;  // CGAffineTransform
typedef struct { double m[16]; } SO16;          // CATransform3D
typedef struct { float a, b, c; } SOF3;           // CAFrameRateRange
typedef struct { long a, b; } SORange;          // NSRange

// Runtime
void *so_sel(const char *name);
const char *so_sel_name(void *sel);
so_ref so_class(const char *name);
void *so_object_class(void *object);
so_ref so_superclass(void *cls);
const char *so_class_name(void *cls);
bool so_is_kind(void *object, void *cls);
bool so_responds(void *object, void *sel);
bool so_instances_respond(void *cls, void *sel);
/// The method that `cls` runs for `sel`; the object's own class when `cls` is NULL.
void *so_lookup(void *object, so_ref cls, void *sel);
bool so_takes_bool(void *object, void *sel);  // a method with one argument, a BOOL
bool so_returns_object(void *object, void *sel);
void *so_class_lookup(void *cls, void *sel);
void *so_alloc(void *cls);                 // +1
void *so_retain(void *object);
void so_release(void *object);
void *so_autorelease(void *object);
void *so_main_run_loop(void);
#define SO_COMPONENTS 14   // era, year, month, day, hour, minute, second, nanosecond, weekday, weekdayOrdinal, quarter, weekOfMonth, weekOfYear, yearForWeekOfYear
void *so_date_components(const long *values, void *_Nullable calendar, void *_Nullable timeZone);
void so_date_components_get(void *components, long *values, void *_Nullable *_Nonnull calendar, void *_Nullable *_Nonnull timeZone);
long so_undefined_component(void);
void *so_date_interval(double start, double duration);
double so_date_interval_start(void *interval);
double so_date_interval_duration(void *interval);
so_ref so_copy(void *object);              // +1
bool so_equal(void *a, void *b);
unsigned long so_hash(void *object);
so_ref so_description(void *object);
void *so_pool_push(void);
void so_pool_pop(void *pool);

// Classes made for Swift classes. An instance keeps a pointer to its Swift object, and retain and release go to
// that object, so the two live and die together.
void *so_peer_class(const char *name, void *superclass);
void so_peer_ready(void *cls);
/// For views whose height depends on their width: `set` takes the width that Auto Layout found and says if the height changes, `size` writes width and height.
void so_fits_width(void *cls, bool (*set)(void *view, double width), void (*size)(void *view, double *out));
/// The types of a method of one of UIKit's protocols, or NULL.
const char *so_protocol_method(const char *protocol, void *sel, bool required, bool instance);
void so_add_method(void *cls, void *sel, void *imp, const char *types, const char *_Nullable protocol);
/// `a` and `b` are the arguments that are objects or whole numbers, `f` four places for those with a point. A result with a point goes into `f` too.
typedef intptr_t (*so_extension)(void *context, void *object, intptr_t a, intptr_t b, double *f);
/// What the method takes, one letter each after one for its result: i for an object or a whole number, d for a double, p for a point or a size, v for nothing. NULL if so_extend can't take its place. To be freed.
char *_Nullable so_shape(void *cls, void *sel);
void so_extend(void *cls, void *sel, so_extension f, void *context);
void so_add_class_method(void *cls, void *sel, void *imp, const char *types);
void so_add_protocol(void *cls, const char *name);
bool so_is_peer(void *object);
bool so_is_peer_class(void *cls);
so_ref so_swift(void *object);             // the Swift object, or NULL
void so_set_swift(void *object, so_ref swift);
/// For an object of an app's class that was in use before it got its Swift half.
void so_move_counts(void *object, void *swift);
void so_safe_area_changed(void *view);
/// How far SwiftUI's bars reach over a view that may hold a scroll view, and the height of the one at the top by itself
void so_veil_bars(void *view, double top, double bottom, double own);
void so_touches_above(void *view, void *_Nullable above);
void so_dismiss_outside(void *controller, bool (*f)(void *), void *context, void (*release)(void *));
// The view takes typed text, but does without UIKit's keyboard on the screen.
void so_keep_keyboard_away(void *view);
/// The numbers in an NSValue: 16 and 6 for transforms, 4 for a rectangle, 3 for a size, 2 for a point, 0 for anything else
int so_value_geometry(void *value, double *out);
void *so_value(const double *numbers, int count);
void *so_geometry_value(int kind, const double *numbers);  // 5 is a range
/// One object from so_box that lives as long as its owner
void so_attach(void *owner, void *_Nullable box);
void *_Nullable so_attached(void *owner);
bool so_share(void *object, void *swift);
bool so_is_shared(void *object);
void *_Nullable so_shared_swift(void *object);
void so_unshare(void *object);
void *so_framework_class(void *object);

// Swift
/// Calls an allocating Swift initializer that takes no arguments, for the class `type`. +1.
void *so_make(void *initializer, void *type);
bool so_swift_is_dead(void *swift);
void so_swift_unowned_retain(void *swift);
void so_swift_unowned_release(void *swift);
/// Code of the app's modules that runs when they are loaded leaves a function here for later.
void so_register(void (*load)(void));
long so_registration_count(void);
void (*so_registration(long i))(void);

// Blocks
void *so_block(void *invoke, void *context, void (*release)(void *context));  // +1
void *so_block_context(void *block);
void *so_block_invoke(void *block);
void *so_block_copy(void *block);          // +1
void so_block_release(void *block);

// Foundation values
typedef enum { SO_OTHER, SO_STRING, SO_NUMBER, SO_ARRAY, SO_DICTIONARY, SO_SET, SO_DATE, SO_URL, SO_DATA, SO_INDEX_PATH, SO_INDEX_SET,
  SO_ATTRIBUTED, SO_BOX, SO_NULL, SO_VALUE, SO_NSERROR, SO_DATE_COMPONENTS, SO_DATE_INTERVAL, SO_TIME_ZONE, SO_LOCALE, SO_CALENDAR, SO_BUNDLE, SO_CGCOLOR, SO_CGPATH, SO_CGIMAGE, SO_CGCONTEXT, SO_BLOCK, SO_CLASS } SOKind;
SOKind so_kind(void *object);
void *so_string(const char *utf8, long length);
char *so_string_utf8(void *string, long *length);  // malloced
void *so_number_int(long long v);
void *so_number_double(double v);
void *so_number_bool(bool v);
double so_number_double_value(void *n);
long long so_number_int_value(void *n);
char so_number_type(void *n);                      // 'd', 'q' or 'B'
void *so_array(void *_Nonnull const *_Nullable objects, long count);
long so_count(void *collection);
long so_length(void *data);
long so_count_indexes(void *path);
void *so_array_get(void *array, long i);
void *so_dictionary(void *_Nonnull const *_Nullable keys, void *_Nonnull const *_Nullable values, long count);
void *so_dictionary_keys(void *dictionary);        // an array
void *so_dictionary_get(void *dictionary, void *key);
void *so_set(void *_Nonnull const *_Nullable objects, long count);
void *so_set_array(void *set);
void *so_date(double sinceReference);
double so_date_value(void *date);
/// Calls `receive` for each notification of UIKit, while it is posted.
void so_forward_notifications(void (*receive)(void *name, void *_Nullable object, void *_Nullable userInfo));
void *so_uuid(void *string);
void *so_uuid_string(void *uuid);
void *so_url(void *string);
void *so_url_string(void *url);
void *so_data(const void *_Nullable bytes, long count);
const void *_Nullable so_data_bytes(void *data);
void *so_index_path(const long *_Nullable indexes, long count);
long so_index_path_get(void *path, long i);
void *so_index_set(const long *_Nullable indexes, long count);
void so_index_set_get(void *set, long *out);
void *so_attributed(void *string);                 // mutable
void so_attributed_set(void *attributed, void *dictionary, SORange range);
void so_attributed_replace(void *attributed, SORange range, void *string);
void so_attributed_replace_attributed(void *attributed, SORange range, void *other);
void so_attributed_add(void *attributed, void *dictionary, SORange range);
void so_attributed_remove(void *attributed, void *name, SORange range);
void so_attributed_editing(void *attributed, int begins);
/// Opens a PDF context that hands the file to `done` when it ends.
void so_begin_pdf(void *data, void (*done)(void *data, const void *_Nullable bytes, long length), SO4 bounds, void *_Nullable info);
long so_attributed_length(void *attributed);
/// How often a text storage was edited, and how many of these edits its own processing made.
SORange so_storage_edits(void *storage);
/// Gives a paragraph style, also one that can't be changed, the values of another.
void so_style_take(void *style, void *from);
void *so_attributed_string(void *attributed);
void *so_attributed_at(void *attributed, long i, SORange *range);
void *so_box(void *context, void (*release)(void *context));
void *so_box_context(void *box);
/// A box with a rectangle, size, point or transform works as an NSValue too
void so_box_set_geometry(void *box, int kind, const double *numbers);
void *so_null(void);
void *so_error(void *domain, long code, so_ref message);
void *so_error_domain(void *error);
long so_error_code(void *error);
void *so_error_message(void *error);
void *so_identified(SOKind kind, void *name);      // a time zone, locale, calendar or bundle
void *so_identifier(SOKind kind, void *object);

// CoreGraphics objects. The renderer's objects inside them are shared, not copied.
void *so_cgcolor(double r, double g, double b, double a);
void so_cgcolor_get(void *color, double *rgba);
void *so_cgpath(void *srPath);                     // takes over one reference
so_ref so_cgpath_sr(void *path);
void *so_cgimage(void *srImage);                   // takes over one reference
so_ref so_cgimage_sr(void *image);
int so_cgimage_kind(void *image);                 // 1: made without an alpha channel, 2: drawn by UIGraphics
so_ref so_cgcontext_sr(void *context);
// For a bitmap context of Swift's: `swift` is released with it.
void *so_cgcontext(void *srContext, double height, void *swift, void (*release)(void *_Nullable));
so_ref so_cgcontext_swift(void *context);          // nil for UIKit's own

// Written by scripts/generate.py
const void *so_global(long i);
void *so_function(long i);
void *_Nullable const *_Nonnull so_selectors(void);
extern const char *_Nonnull const so_selector_names[];
extern const int so_selector_count;

/// The app starts with this delegate instead of a new one, and calls `launched` before it becomes active.
void so_launch_with(void *delegate, void (*launched)(void));
int so_application_main(int argc, char *_Nullable *_Nonnull argv, const char *_Nullable principal, const char *_Nullable delegate);
// The app's run loop and the simulator's side
/// `busy` says whether something moves that comes to an end. Who waits for the app to settle waits for that.
void so_each_frame(void (*frame)(void), bool (*busy)(void));
void so_host_device(double width, double height, double scale, double top, double bottom);
#pragma clang assume_nonnull end
