// SimRender: drawing, text and layer tree for tapsim.
//
// Plain C interface, so Swift, Objective-C and C++ can all call it. UIKit,
// Core Graphics, Core Text, Core Animation and SwiftUI shims sit on top.
//
// Conventions
//  * Units are points; the scale factor is applied only by the surface.
//  * The origin is top-left and y points down, as in UIKit. A shim for a raw
//    CGBitmapContext applies its own flip.
//  * SrPoint/SrSize/SrRect/SrAffine/SrTransform3D have the same memory layout
//    as CGPoint/CGSize/CGRect/CGAffineTransform/CATransform3D on 64-bit.
//  * Colours are non-premultiplied sRGB, components 0...1.
//  * Strings are UTF-8 with an explicit byte length. Text *indices* are UTF-16
//    code units, matching NSString/NSRange.
//  * Every object is reference counted. Functions named *_create* or *_copy*
//    return +1; release with sr_release. Setters retain what they are given.
//    All functions accept NULL objects and then do nothing / return zero.
//  * Times are absolute seconds chosen by the caller. The engine never reads
//    the clock, so the same tree at the same time gives the same pixels.
//  * Retain/release, paths, images and text layouts may be used from any
//    thread. A layer tree or a context belongs to one thread at a time.
#ifndef SIMRENDER_H
#define SIMRENDER_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#if defined(__cplusplus)
extern "C" {
#endif
#define SR_API __attribute__((visibility("default")))

#define SR_VERSION 1
SR_API int32_t sr_version(void);

typedef struct { double x, y; } SrPoint;
typedef struct { double width, height; } SrSize;
typedef struct { SrPoint origin; SrSize size; } SrRect;
typedef struct { double a, b, c, d, tx, ty; } SrAffine;
typedef struct { double m[16]; } SrTransform3D;  // m11, m12, m13, m14, m21, ...
typedef struct { double r, g, b, a; } SrColor;
typedef struct { int64_t location, length; } SrRange;  // UTF-16

// ---------------------------------------------------------------- objects
typedef struct SrObject SrObject;
typedef struct SrPath SrPath;          // CGMutablePath
typedef struct SrImage SrImage;        // CGImage plus scale
typedef struct SrPicture SrPicture;    // recorded, resolution-independent drawing
typedef struct SrContext SrContext;    // CGContext
typedef struct SrFont SrFont;          // CTFont / UIFont
typedef struct SrText SrText;          // NSAttributedString being built
typedef struct SrTextLayout SrTextLayout;  // CTFrame / laid-out UILabel or Text
typedef struct SrLayer SrLayer;        // CALayer
typedef struct SrAnimation SrAnimation;    // CAAnimation
typedef struct SrSurface SrSurface;    // the simulated screen
typedef struct SrGlassCache SrGlassCache;  // what glass keeps between frames

SR_API void *sr_retain(void *object);
SR_API void sr_release(void *object);
// What the calling thread draws from now on can wait: it leaves most cores to other threads, such as one that draws frames.
SR_API void sr_thread_yields(bool yields);

// ------------------------------------------------------------------ paths
typedef enum { SR_CAP_BUTT = 0, SR_CAP_ROUND = 1, SR_CAP_SQUARE = 2 } SrLineCap;    // = CGLineCap
typedef enum { SR_JOIN_MITER = 0, SR_JOIN_ROUND = 1, SR_JOIN_BEVEL = 2 } SrLineJoin;  // = CGLineJoin
typedef enum {
    SR_CORNER_CIRCULAR = 0,    // a true quarter circle; SwiftUI's .circular
    SR_CORNER_CONTINUOUS = 1,  // .continuous in SwiftUI and CALayerCornerCurve
    SR_CORNER_UIKIT = 2,       // what a UIView's plain layer.cornerRadius draws on iOS 18
                               // and 27, measured from screenshots. It is not a circle.
    SR_CORNER_BEZIER_PATH = 3  // UIBezierPath(roundedRect:cornerRadius:), with Apple's points in Apple's order. Turns into
                               // half circles once the short side is under about three radii, as on iOS.
} SrCornerCurve;
enum {  // = CACornerMask / UIRectCorner
    SR_CORNER_TOP_LEFT = 1, SR_CORNER_TOP_RIGHT = 2,
    SR_CORNER_BOTTOM_LEFT = 4, SR_CORNER_BOTTOM_RIGHT = 8, SR_CORNER_ALL = 15
};
typedef enum { SR_PATH_MOVE = 0, SR_PATH_LINE = 1, SR_PATH_QUAD = 2, SR_PATH_CUBIC = 3, SR_PATH_CLOSE = 4 } SrPathElement;  // = CGPathElementType
typedef enum { SR_OP_UNION = 0, SR_OP_INTERSECT = 1, SR_OP_SUBTRACT = 2, SR_OP_XOR = 3 } SrPathOp;

SR_API SrPath *sr_path_create(void);
SR_API SrPath *sr_path_copy(const SrPath *);
SR_API SrPath *sr_path_copy_transformed(const SrPath *, SrAffine);
SR_API void sr_path_move(SrPath *, double x, double y);
SR_API void sr_path_line(SrPath *, double x, double y);
SR_API void sr_path_quad(SrPath *, double cx, double cy, double x, double y);
SR_API void sr_path_cubic(SrPath *, double c1x, double c1y, double c2x, double c2y, double x, double y);
SR_API void sr_path_close(SrPath *);
SR_API void sr_path_add_rect(SrPath *, SrRect);
SR_API void sr_path_add_ellipse(SrPath *, SrRect);
SR_API void sr_path_add_rounded_rect(SrPath *, SrRect, double radius_x, double radius_y);
// One radius for the masked corners, circular or iOS "continuous" shape.
SR_API void sr_path_add_corner_rect(SrPath *, SrRect, double radius, uint32_t corner_mask, SrCornerCurve);
// Radians. `clockwise` means clockwise as seen on screen (UIBezierPath's
// meaning; CGPathAddArc's flag is the opposite in y-down coordinates).
// Joins to the current point with a line, if there is one.
SR_API void sr_path_add_arc(SrPath *, SrPoint center, double radius, double start, double end, bool clockwise);
SR_API void sr_path_add_arc_to(SrPath *, SrPoint tangent1, SrPoint tangent2, double radius);
SR_API void sr_path_add_path(SrPath *, const SrPath *other, SrAffine);
SR_API bool sr_path_is_empty(const SrPath *);
SR_API bool sr_path_equal(const SrPath *, const SrPath *);
SR_API bool sr_path_current_point(const SrPath *, SrPoint *out);
SR_API SrRect sr_path_bounds(const SrPath *);         // boundingBoxOfPath (tight)
SR_API SrRect sr_path_control_bounds(const SrPath *); // boundingBox
SR_API bool sr_path_contains(const SrPath *, SrPoint, bool even_odd);
SR_API SrPath *sr_path_copy_stroked(const SrPath *, double width, SrLineCap, SrLineJoin, double miter_limit);
SR_API SrPath *sr_path_copy_dashed(const SrPath *, double phase, const double *lengths, int32_t count);
SR_API SrPath *sr_path_copy_trimmed(const SrPath *, double start, double end);  // 0...1 by length
// The fill rule says what is inside the two. The result fills the same by either rule.
SR_API SrPath *sr_path_copy_op_rule(const SrPath *, const SrPath *, SrPathOp, bool even_odd);
SR_API SrPath *sr_path_copy_op(const SrPath *, const SrPath *, SrPathOp);  // by the winding rule
typedef void (*SrPathVisitor)(void *user, SrPathElement, const SrPoint *points);
SR_API void sr_path_visit(const SrPath *, SrPathVisitor, void *user);

// ----------------------------------------------------------------- images
// RGBA, 8 bits per channel. `scale` is pixels per point.
SR_API SrImage *sr_image_create_rgba(const void *pixels, int32_t width, int32_t height, int64_t bytes_per_row, bool premultiplied, double scale);
typedef enum { SR_PIXELS_RGBA = 0, SR_PIXELS_RGBX, SR_PIXELS_BGRA, SR_PIXELS_BGRX, SR_PIXELS_ALPHA, SR_PIXELS_GRAY,
               SR_PIXELS_DISPLAY_P3 = 16 } SrPixelFormat;  // in memory order; premultiplied. Add the last one for pixels in Display P3 instead of sRGB
// The same for other formats, which are turned into RGBA on all cores. Without SR_PIXELS_DISPLAY_P3.
SR_API SrImage *sr_image_create_pixels(const void *pixels, int32_t width, int32_t height, int64_t bytes_per_row, SrPixelFormat, double scale);
// Triangles in space, three corners each, with four samples a pixel. `x` and `y` count samples, so they go to twice the size. A larger depth is nearer.
// Colors are premultiplied, 0 to 1. Triangles that can be seen through are mixed from the back to the front, after the solid ones.
typedef struct { float x, y, depth, unused, color[4]; } SrCorner;
SR_API SrImage *sr_image_create_triangles(const SrCorner *, size_t count, int32_t width, int32_t height, double scale);
SR_API SrImage *sr_image_create_encoded(const void *data, size_t length, double scale);  // PNG, JPEG, WebP, HEIC, AVIF, TIFF, BMP, ICO; pixels as stored
// The same, and its pixels are worked out on another core until something needs them. Empty if it turns out that the file is broken.
SR_API SrImage *sr_image_create_encoded_soon(const void *data, size_t length, double scale);
// The Exif orientation of encoded data, 1 (upright) to 8. 0 if it is not an image.
SR_API int32_t sr_image_encoded_orientation(const void *data, size_t length);
SR_API SrImage *sr_image_create_subimage(const SrImage *, SrRect pixel_rect);
SR_API SrImage *sr_image_copy_with_scale(const SrImage *, double scale);  // shares the pixels
SR_API SrImage *sr_image_copy_from_display_p3(const SrImage *);  // its pixels were Display P3 values: now the same colours in sRGB
// A mesh gradient, as in SwiftUI: colours at the crossings of a grid whose lines can bend. `points` has ten numbers for each crossing, row by row:
// its place, then the points that its lines leave it towards on the left, up, right and down, all from 0 to 1. `colors` has four numbers each,
// red, green, blue and alpha, or Oklab's three and alpha if `perceptual`, with alpha multiplied in; so has `background`, which shows outside the mesh.
SR_API SrImage *sr_image_create_mesh(int32_t columns, int32_t rows, const float *points, const float *colors, const float *background, bool smooth, bool perceptual, int32_t width, int32_t height);
SR_API SrImage *sr_image_create_from_picture(const SrPicture *, SrSize size, double scale, bool opaque);
SR_API int32_t sr_image_pixel_width(const SrImage *);
SR_API int32_t sr_image_pixel_height(const SrImage *);
SR_API double sr_image_scale(const SrImage *);
SR_API SrSize sr_image_size(const SrImage *);  // points
SR_API bool sr_image_read_rgba(const SrImage *, void *out, int64_t bytes_per_row, bool premultiplied);
// Calls `write` once with the encoded bytes. jpeg_quality < 0 means PNG.
typedef void (*SrDataWriter)(void *user, const void *bytes, size_t length);
SR_API bool sr_image_encode(const SrImage *, double jpeg_quality, SrDataWriter write, void *user);
// Turns pixels that are stored in one of Exif's orientations (1 to 8) upright.
SR_API SrImage *sr_image_copy_upright(const SrImage *, int32_t orientation);

// An image file that may have several frames, or pages: PNG, HEIC and AVIF (first picture only), JPEG, WebP, GIF, TIFF, BMP, ICO, TGA or PSD. Reads as much as there is of a file
// that is still loading; NULL until the size is known. Frames are complete pictures, with earlier frames already drawn under them.
typedef struct SrImageFile SrImageFile;
typedef enum { SR_IMAGE_UNKNOWN = 0, SR_IMAGE_PNG, SR_IMAGE_JPEG, SR_IMAGE_WEBP, SR_IMAGE_GIF, SR_IMAGE_HEIC, SR_IMAGE_AVIF,
               SR_IMAGE_TIFF, SR_IMAGE_BMP, SR_IMAGE_ICO, SR_IMAGE_TGA, SR_IMAGE_PSD } SrImageFormat;
SR_API SrImageFile *sr_image_file_open(const void *data, size_t length);  // copies the data; free with sr_release
SR_API SrImageFormat sr_image_file_format(const SrImageFile *);
SR_API bool sr_image_file_is_complete(const SrImageFile *);
SR_API int32_t sr_image_file_frame_count(const SrImageFile *);
SR_API int32_t sr_image_file_width(const SrImageFile *);   // pixels, as stored
SR_API int32_t sr_image_file_height(const SrImageFile *);
SR_API int32_t sr_image_file_frame_width(const SrImageFile *, int32_t frame);  // the pages of a TIFF and the pictures of an icon differ in size
SR_API int32_t sr_image_file_frame_height(const SrImageFile *, int32_t frame);
SR_API int32_t sr_image_file_orientation(const SrImageFile *);  // Exif, 1 to 8
SR_API bool sr_image_file_has_alpha(const SrImageFile *);
SR_API double sr_image_file_frame_duration(const SrImageFile *, int32_t frame);  // seconds, as written in the file
SR_API int32_t sr_image_file_loop_count(const SrImageFile *);  // how often to play; 0 = forever, -1 = not given
// Shrinks the frame if its longer side is over max_size pixels, which is fast for JPEG. 0 = full size. Safe on any thread.
SR_API SrImage *sr_image_file_copy_frame(SrImageFile *, int32_t frame, int32_t max_size);
// Writes an animation at the size of the first image. `seconds` holds each frame's duration. `loops` as above. At most 255
// colours a frame, without dithering.
SR_API bool sr_gif_encode(const SrImage *const *images, const double *seconds, int32_t count, int32_t loops, SrDataWriter write, void *user);
// The same as an animated PNG, with all colours.
SR_API bool sr_apng_encode(const SrImage *const *images, const double *seconds, int32_t count, int32_t loops, SrDataWriter write, void *user);
// One page for each image. `orientation` as in Exif: how the pixels lie.
SR_API bool sr_tiff_encode(const SrImage *const *images, int32_t count, int32_t orientation, SrDataWriter write, void *user);
// HEIC, or AVIF. False if libheif or its encoder isn't installed. quality is 0 to 1.
// An AVIF is turned upright, a HEIC keeps the orientation beside the pixels.
SR_API bool sr_heif_encode(const SrImage *, bool avif, double quality, int32_t orientation, SrDataWriter write, void *user);

// ---------------------------------------------------------------- drawing
typedef enum {  // same numbering as CGBlendMode
    SR_BLEND_NORMAL = 0, SR_BLEND_MULTIPLY, SR_BLEND_SCREEN, SR_BLEND_OVERLAY, SR_BLEND_DARKEN,
    SR_BLEND_LIGHTEN, SR_BLEND_COLOR_DODGE, SR_BLEND_COLOR_BURN, SR_BLEND_SOFT_LIGHT,
    SR_BLEND_HARD_LIGHT, SR_BLEND_DIFFERENCE, SR_BLEND_EXCLUSION, SR_BLEND_HUE, SR_BLEND_SATURATION,
    SR_BLEND_COLOR, SR_BLEND_LUMINOSITY, SR_BLEND_CLEAR, SR_BLEND_COPY, SR_BLEND_SOURCE_IN,
    SR_BLEND_SOURCE_OUT, SR_BLEND_SOURCE_ATOP, SR_BLEND_DESTINATION_OVER, SR_BLEND_DESTINATION_IN,
    SR_BLEND_DESTINATION_OUT, SR_BLEND_DESTINATION_ATOP, SR_BLEND_XOR, SR_BLEND_PLUS_DARKER,
    SR_BLEND_PLUS_LIGHTER,
    // For what sits on Liquid Glass and lets the light behind through, measured on the tab bar and alerts of iOS 27.2:
    // coloured labels, and the capsule that marks a selection (any opaque colour; only its shape counts).
    SR_BLEND_GLASS_TINT_LIGHT = 100, SR_BLEND_GLASS_TINT_DARK, SR_BLEND_GLASS_FILL_LIGHT, SR_BLEND_GLASS_FILL_DARK,
    // The placeholder of a search field on glass: black in light, white in dark.
    SR_BLEND_GLASS_LABEL_LIGHT, SR_BLEND_GLASS_LABEL_DARK,
    // The same for text in the system's secondary color, which is 60% opaque.
    SR_BLEND_GLASS_SECOND_LIGHT, SR_BLEND_GLASS_SECOND_DARK,
    // The shadow of iOS 18's menus, which changes the colours behind more than black does. For a layer that holds only the
    // shadow, in black, with the panel's own area masked out. Its place and size, also measured: a shadow path of the panel's
    // rectangle grown by 44.4 points on each side, shadow opacity 0.087, radius 37.5, no offset.
    SR_BLEND_MENU_SHADOW = 110,
    // For a layer: cuts its shape out of the siblings below it, and nothing further back (CALayer's compositingFilter
    // "destOut"). SR_BLEND_DESTINATION_OUT cuts everything up to the next group, or the whole screen.
    SR_BLEND_CUT_SIBLINGS = 111,
    // Shapes in the system's grays on a material: .primary at some opacity, .secondary, and .tertiary or .quaternary. Draw them in
    // black; only the coverage counts. Measured on page grays-on-materials of test app 14, the same on iOS 18.0 and 27.2.
    SR_BLEND_MATERIAL_FIRST_LIGHT = 120, SR_BLEND_MATERIAL_FIRST_DARK, SR_BLEND_MATERIAL_SECOND_LIGHT, SR_BLEND_MATERIAL_SECOND_DARK,
    SR_BLEND_MATERIAL_THIRD_LIGHT, SR_BLEND_MATERIAL_THIRD_DARK,
    // Text and symbols there, on page texts-on-materials: .secondary and .tertiary, each on ultra-thin material and on regular and thicker
    // ones, .quaternary, and the first two on thin material. Draw them in the label colors, whose opacity counts.
    SR_BLEND_MATERIAL_TEXT_LIGHT = 126, SR_BLEND_MATERIAL_TEXT_DARK, SR_BLEND_MATERIAL_TEXT_LAST = 139
} SrBlendMode;
// How pictures are scaled. LINEAR and HIGH look at all pixels when they make a picture smaller. BILINEAR is what iOS does with a
// layer's contents and with SwiftUI's images: it looks at the four nearest pixels at any size, which is sharper. For layers,
// LINEAR means that too, and HIGH is the trilinear filter.
typedef enum { SR_FILTER_NONE = 0, SR_FILTER_LINEAR = 1, SR_FILTER_HIGH = 2, SR_FILTER_BILINEAR = 3 } SrImageFilter;
typedef enum { SR_GRADIENT_LINEAR = 0, SR_GRADIENT_RADIAL = 1, SR_GRADIENT_CONIC = 2 } SrGradientType;
enum { SR_GRADIENT_DRAW_BEFORE = 1, SR_GRADIENT_DRAW_AFTER = 2 };  // = CGGradientDrawingOptions
enum { SR_DRAW_FILL = 1, SR_DRAW_EVEN_ODD = 2, SR_DRAW_STROKE = 4 };

// A context that records. Use it for UIView.draw(_:), SwiftUI Canvas and
// UIGraphicsImageRenderer, then finish it to get a picture.
SR_API SrContext *sr_context_create_recording(SrSize size);
// The same for an area that does not start at 0,0, such as the bounds of a
// scrolled view. Drawing outside `rect` may be dropped.
SR_API SrContext *sr_context_create_recording_rect(SrRect rect);
SR_API SrPicture *sr_context_finish_recording(SrContext *);  // +1; the context is then inert

// PDF files. A recording becomes a page with real text, shapes and pictures. Only what a PDF can't describe, such as a blur,
// becomes a picture, at 216 dots per inch. Links and destinations have their origin at the top left, like the
// recording, and belong to the page that is added next.
typedef struct SrPdf SrPdf;
SR_API SrPdf *sr_pdf_create(const char *title, const char *author, const char *subject, const char *keywords, const char *creator);  // each can be null
SR_API void sr_pdf_link(SrPdf *, SrRect, const char *url);
SR_API void sr_pdf_link_to_destination(SrPdf *, SrRect, const char *name);
SR_API void sr_pdf_destination(SrPdf *, SrPoint, const char *name);
// A recording for a page. It differs from others only in what this answers, so that layers are drawn into it as shapes and text.
SR_API SrContext *sr_context_create_page(SrSize);
SR_API bool sr_context_is_page(const SrContext *);
SR_API void sr_pdf_add_page(SrPdf *, const SrPicture *, SrSize);  // a null picture makes an empty page
// Hands out the file and frees the SrPdf. False if it has no page.
SR_API bool sr_pdf_finish(SrPdf *, void (*write)(void *user, const void *bytes, size_t count), void *user);
// A context that owns pixels, transparent at first.
SR_API SrContext *sr_context_create_bitmap(int32_t pixel_width, int32_t pixel_height, double scale);
// For a context over the caller's pixels: the caller also writes them itself, so that an image of them has to look at them anew.
SR_API void sr_context_shares_pixels(SrContext *);
// The context's own pixels for a caller that reads or writes them, which then counts as above. They stay in place from then on.
SR_API void *sr_context_pixels(SrContext *);
SR_API SrImage *sr_context_copy_image(SrContext *);  // bitmap contexts only
// For a whole frame on the caller's memory, such as memory shared with another process: 8 bits each for red, green, blue and
// alpha, premultiplied. Starts transparent, whatever is in the memory. Unlike sr_context_create_bitmap_on, it draws on several
// cores and only when asked: the pixels are there after sr_context_flush. The memory must outlive the context.
SR_API SrContext *sr_context_create_frame_on(void *pixels, int32_t pixel_width, int32_t pixel_height, int64_t bytes_per_row, double scale);
// Called when a drawing that was started is done, on the engine's own thread. Everything that waits, waits for this call too, so it
// should be short, and must not draw. It can be NULL.
typedef void (*SrDone)(void *user);
// The same, but it only notes down what is drawn. sr_context_draw_start then draws it on the engine's own thread, while the app
// goes on with the next frame. Nothing more can be drawn in the context after that, and it may be released at once. The memory
// must stay until the drawing is done: see sr_drawing_wait.
SR_API SrContext *sr_context_create_later_on(void *pixels, int32_t pixel_width, int32_t pixel_height, int64_t bytes_per_row, double scale);
SR_API void sr_context_draw_start(SrContext *, SrDone done, void *user);
SR_API void sr_context_flush(SrContext *);  // bitmap contexts only; does nothing for the others
// The same over the caller's pixels, which it draws on at once and which must outlive it: CGBitmapContextCreate. With NULL they are the
// context's own, transparent at first, and an image of them takes no copy until something else is drawn.
SR_API SrContext *sr_context_create_bitmap_on(void *pixels, int32_t pixel_width, int32_t pixel_height, int64_t bytes_per_row, SrPixelFormat, double scale);

SR_API void sr_context_save(SrContext *);
SR_API void sr_context_restore(SrContext *);
SR_API void sr_context_translate(SrContext *, double x, double y);
SR_API void sr_context_scale(SrContext *, double x, double y);
SR_API void sr_context_rotate(SrContext *, double radians);
SR_API void sr_context_concat(SrContext *, SrAffine);
SR_API SrAffine sr_context_get_ctm(const SrContext *);  // excludes the scale factor
SR_API void sr_context_clip_rect(SrContext *, SrRect);
SR_API void sr_context_clip_path(SrContext *, const SrPath *, bool even_odd);
// Clips by an image's alpha, or by its brightness if it is opaque. `upside_down` for contexts whose y axis points up.
SR_API void sr_context_clip_image(SrContext *, const SrImage *, SrRect, bool upside_down);
SR_API void sr_context_reset_clip(SrContext *);  // until the state is restored; clips by an image stay
SR_API SrRect sr_context_get_clip_bounds(const SrContext *);
// The outline that stroking the path would fill, with the line width, dashes and so on in force.
SR_API SrPath *sr_context_copy_stroke_outline(const SrContext *, const SrPath *);

// Graphics state, saved and restored with the context.
SR_API void sr_context_set_fill_color(SrContext *, SrColor);
SR_API SrColor sr_context_fill_color(const SrContext *);  // the one in force; black in a new context
SR_API void sr_context_set_stroke_color(SrContext *, SrColor);
SR_API void sr_context_set_line_width(SrContext *, double);
SR_API void sr_context_set_line_cap(SrContext *, SrLineCap);
SR_API void sr_context_set_line_join(SrContext *, SrLineJoin);
SR_API void sr_context_set_miter_limit(SrContext *, double);
SR_API void sr_context_set_line_dash(SrContext *, double phase, const double *lengths, int32_t count);
SR_API void sr_context_set_alpha(SrContext *, double);
SR_API void sr_context_set_blend_mode(SrContext *, SrBlendMode);
SR_API void sr_context_set_antialias(SrContext *, bool);
SR_API void sr_context_set_image_filter(SrContext *, SrImageFilter);
// `blur` as in CGContextSetShadow (twice the Gaussian sigma). Alpha 0 turns it off.
SR_API void sr_context_set_shadow(SrContext *, SrSize offset, double blur, SrColor);
// The same, but it turns and scales with what is drawn, as the shadow of a view does.
SR_API void sr_context_set_view_shadow(SrContext *, SrSize offset, double blur, SrColor);

SR_API void sr_context_fill_rect(SrContext *, SrRect);
// CGContextStrokeRect. Dashes start at the top right corner and run along the top edge first.
SR_API void sr_context_stroke_rect(SrContext *, SrRect);
SR_API void sr_context_clear_rect(SrContext *, SrRect);
SR_API void sr_context_draw_path(SrContext *, const SrPath *, uint32_t draw_mode);  // SR_DRAW_*
SR_API void sr_context_draw_image(SrContext *, const SrImage *, SrRect);
// Draws the image's alpha in one colour: UIImage template rendering mode.
SR_API void sr_context_draw_image_tinted(SrContext *, const SrImage *, SrRect, SrColor tint);
// cap insets in points of the image: UIImage.resizableImage(withCapInsets:), stretch mode.
SR_API void sr_context_draw_image_nine(SrContext *, const SrImage *, double top, double left, double bottom, double right, SrRect);
// The same in tile mode, which is what resizableImage(withCapInsets:) does by default.
SR_API void sr_context_draw_image_nine_tiled(SrContext *, const SrImage *, double top, double left, double bottom, double right, SrRect);
SR_API void sr_context_draw_picture(SrContext *, const SrPicture *);
// Fills the current clip. Linear: p0 to p1. Radial: circle p0/r0 to circle
// p1/r1. Conic: centre p0, starting at angle r0 (radians), clockwise on screen.
// `locations` may be NULL for even spacing.
SR_API void sr_context_draw_gradient(SrContext *, SrGradientType, const SrColor *colors, const double *locations, int32_t count, SrPoint p0, double r0, SrPoint p1, double r1, uint32_t options);
SR_API void sr_context_draw_text(SrContext *, const SrTextLayout *, SrPoint origin);
// Positions are baseline points in user space. Uses the fill colour.
SR_API void sr_context_draw_glyphs(SrContext *, const SrFont *, const uint16_t *glyphs, const SrPoint *positions, int32_t count);
// Everything until the matching end is composited as one, with the alpha,
// blend mode and shadow in force at begin.
SR_API void sr_context_begin_layer(SrContext *);
SR_API void sr_context_end_layer(SrContext *);
// Like begin_layer, with a blur and an optional 4x5 row-major colour matrix
// (offsets 0...1) applied to the group. End it with sr_context_end_layer.
SR_API void sr_context_begin_filter_layer(SrContext *, double blur_radius, const double *color_matrix);
// Like begin_layer, for content that gets blurrier and fainter from one side of the area to the other, as under iOS 27's soft bar
// edges. Blur radii and strengths (0...1) are `count` values each, evenly spaced over the first `fade` points and even after that.
// Glows say how much of a second blur, of `glow_radius`, is added; NULL is none. What lies up to twice that radius before the area
// belongs into the layer too. Nothing shows outside the area, and a shadow in force is left out. End it with sr_context_end_layer.
SR_API void sr_context_begin_edge_layer(SrContext *, SrRect area, bool towards_bottom, double fade, const double *blurs, const double *strengths, const double *glows,
                                        double glow_radius, int32_t count);
// Like begin_layer, for content that gets blurrier sideways: sharp at one side of `area`, `radius` wide `fade` points away from it
// and after that. What lies up to three times the radius around the area belongs into the layer too. Clip to the area yourself.
SR_API void sr_context_begin_side_blur_layer(SrContext *, SrRect area, bool towards_right, double fade, double radius);

// Remembers the page as it is now beside the start of an edge layer that comes later with the same area. Call it before drawing
// what continues into the edge. Glass in the edge then sees the page there without that. Otherwise it sees a mirror image of the
// page inside the edge, which can show where the background isn't plain. What is drawn in between may reach up to 60 points into
// the area, so that materials see their surroundings: beginning the edge layer puts the page back there.
SR_API void sr_context_keep_page(SrContext *, SrRect area, bool towards_bottom);

// SwiftUI's shader effects. The library is a default.metallib made by
// objc-frameworks/metal/metalc. NULL if it or the function doesn't exist.
// The arguments are those after the position, and after the color or layer
// that the effect passes itself. They are copied, images included.
typedef enum {
    SR_SHADER_FLOATS,  // one number, a vector, or an array of numbers; count is how many
    SR_SHADER_COLORS,  // four floats each, premultiplied sRGB; count is how many colors
    SR_SHADER_DATA,    // count bytes
    SR_SHADER_IMAGE,   // data is the SrImage
} SrShaderArgumentType;
typedef struct { SrShaderArgumentType type; const void *data; int32_t count; } SrShaderArgument;
typedef struct SrShader SrShader;
SR_API SrShader *sr_shader_create(const char *library_path, const char *name, const SrShaderArgument *arguments, int32_t count);
// Runs the shader on everything until sr_context_end_layer. `bounds` is the
// view, and positions are in user space. Without a fitting shader this is
// sr_context_begin_layer.
typedef enum { SR_SHADER_COLOR, SR_SHADER_DISTORTION, SR_SHADER_LAYER } SrShaderEffect;
SR_API void sr_context_begin_shader_layer(SrContext *, SrShader *, SrShaderEffect, SrRect bounds, SrSize max_sample_offset);
// Fills the current clip with a shader used as a style.
SR_API void sr_context_fill_shader(SrContext *, SrShader *);

// Materials: UIBlurEffect, SwiftUI's Material and the bars. The colours behind
// are remapped, then blurred, using only what lies inside the material's own
// bounds. Luminance goes through `curve`; the colour's distance from grey is
// multiplied by `chroma`. Values are the measured looks of iOS 18.
typedef struct {
    double blur_radius;  // points, as in SR_BLUR_RADIUS
    double chroma;
    double curve[9];     // output luminance for inputs 0, 1/8 ... 1
    double wide_radius;  // a second, wider blur mixed in by `wide_amount`; 0 for none. Only the mix is limited to 0 ... 1 then.
    double wide_amount;
    double tint[3];      // added to red, green and blue, 0 ... 1
} SrMaterial;
typedef enum {
    SR_MATERIAL_ULTRA_THIN = 0, SR_MATERIAL_THIN, SR_MATERIAL_REGULAR, SR_MATERIAL_THICK, SR_MATERIAL_ULTRA_THICK,
    SR_MATERIAL_BAR,        // navigation and tab bars, systemChromeMaterial
    SR_MATERIAL_SCROLL_EDGE,  // content under the navigation bars of iOS 26 and later
    SR_MATERIAL_SIDEBAR       // sidebars on an iPad, iOS 26 and later
} SrMaterialKind;
SR_API SrMaterial sr_material_system(SrMaterialKind, bool dark);
// Fills the path with what is already drawn under it, seen through the
// material. For fades pass `opacity`: inside sr_context_begin_layer only the
// layer's own drawing is visible to it, not what is below the layer.
SR_API void sr_context_fill_material(SrContext *, const SrPath *, bool even_odd, const SrMaterial *, double opacity);

// Liquid Glass (UIGlassEffect, glassEffect(_:in:)): the shapes, over what is already drawn, with rim light, outline and
// shadow. Draw contents on top. As with materials, pass `opacity` for fades instead of using a layer. In a recording it waits
// for the pixels that the picture is drawn on. When that picture is faded or tinted, it is a plain
// translucent fill. The layer tree has the same as SR_GLASS.
typedef enum { SR_GLASS_NONE = 0, SR_GLASS_REGULAR = 1, SR_GLASS_CLEAR = 2,
               SR_GLASS_FROSTED = 3, /* alerts: like regular glass, but nothing behind it stays sharp */
               SR_GLASS_LENS = 4     /* the lifted lens while a tab is dragged: bends its surroundings into the rim, with colour fringes */,
               SR_GLASS_KEYBOARD = 5 /* behind the keys of the on-screen keyboard: frosted and nearly gray */,
               // Draws nothing. Give it the lens's shape and put it right below what lies in the lens, such as the tinted tabs:
               // the lens then stretches those to its rim, and shows its surroundings in the rim as before.
               SR_GLASS_LENS_BELOW = 6 } SrGlass;
typedef enum { SR_GLASS_WITH_LIGHT = 0, SR_GLASS_WITHOUT_LIGHT, SR_GLASS_ONLY_LIGHT } SrGlassLight;
typedef struct {
    SrRect rect;
    double corner_radius;
    // Zeros in the rest give a plain rounded rectangle.
    double bottom_radius;  // of the bottom corners, when they differ. For square ones use a tiny number.
    int32_t arrow_side;    // a popover's arrow: 1 above, 2 below, 4 left, 8 right of the rectangle
    double arrow_at, arrow_height;  // its middle along that side, in the rectangle's coordinates, and how far it sticks out
    // Matters only for capsules that are wider than high: SR_CORNER_CONTINUOUS eases their ends into the long sides, as in the
    // bars of iOS 27. SwiftUI's glassEffect(in: .capsule) has plain round ends. For a layer, SR_CORNER_CURVE says it.
    SrCornerCurve corner_curve;
    // Any other shape, or NULL. The fields above then don't count. Its edge is lit and bends what lies behind it all around, as
    // deep as the shape is thick.
    const SrPath *outline;
} SrGlassShape;
typedef struct {
    SrGlass kind;
    bool dark;       // dark appearance (regular and frosted glass)
    SrColor tint;    // clear for none
    double spacing;  // shapes closer than about half of this flow together
    // SwiftUI draws the light along the edge of glass over what lies in it. Where that reaches the edge, draw the glass
    // with SR_GLASS_WITHOUT_LIGHT, then the contents, then the same shapes with SR_GLASS_ONLY_LIGHT.
    SrGlassLight light;
    double blur;  // SwiftUI's .blur(radius:) around glass: the finished glass gets out of focus, and the page behind it doesn't
} SrGlassStyle;
// Keep one cache for each piece of glass (or group that flows together) from frame to frame, or pass NULL: the picture is
// the same, but slower to make.
SR_API SrGlassCache *sr_glass_cache_create(void);
// Average brightness behind the glass in its last frame, 0...1, or -1 before that. See sr_layer_glass_luminance.
SR_API double sr_glass_cache_luminance(const SrGlassCache *);
SR_API void sr_context_fill_glass(SrContext *, const SrGlassShape *, int32_t count, const SrGlassStyle *, double opacity, SrGlassCache *);

// ------------------------------------------------------------------ fonts
// Family names understood besides the registered ones:
//   "system", "system-rounded", "system-serif", "system-mono"
// and common iOS names (Helvetica Neue, Menlo, Georgia, ...), which map to
// open fonts. No Apple font is included. Unknown families fall back to
// "system"; use sr_font_family_exists to tell.
SR_API int32_t sr_fonts_register_file(const char *path);  // returns the number of faces added
SR_API int32_t sr_fonts_register_directory(const char *path);  // recursive
// The app's language, such as "ja" or "zh-Hant". It decides whether Chinese characters, which Japanese, Korean and Chinese
// draw differently, get Japanese, Korean, traditional or simplified shapes (the default). It also decides how words are hyphenated.
SR_API void sr_fonts_set_language(const char *bcp47);
SR_API int32_t sr_fonts_register_data(const void *data, size_t length);
// Looks through the installed fonts on another thread, which takes about 40 ms with many of them. The first use of a font does it
// otherwise. For hosts, as early as possible.
SR_API void sr_fonts_prepare(void);
SR_API bool sr_font_family_exists(const char *family);
SR_API void sr_fonts_visit_families(void (*visit)(void *user, const char *family), void *user);

// `weight` is 100...900 (regular 400, medium 500, semibold 600, bold 700).
SR_API SrFont *sr_font_create(const char *family, double size, double weight, bool italic);
SR_API SrFont *sr_font_create_postscript(const char *name, double size);  // NULL if not registered
// The same font with digits of equal width (monospacedDigitSystemFont,
// Font.monospacedDigit()). Layouts and sr_font_advances follow it.
SR_API SrFont *sr_font_copy_monospaced_digits(const SrFont *);
// The same font with OpenType features such as "smcp", "onum" or "frac", on top of those it has. 0 turns one off, 1 on, and more chooses
// one of several shapes. The last entry for a tag counts. Layouts follow it, and sr_font_advances for letters that stand alone.
SR_API SrFont *sr_font_copy_with_features(const SrFont *, const char *const *tags, const int32_t *values, int32_t count);
typedef struct {
    double size, ascent, descent, leading, cap_height, x_height, underline_position, underline_thickness;
} SrFontMetrics;  // all positive points; UIFont.lineHeight = ascent + descent
SR_API SrFontMetrics sr_font_metrics(const SrFont *);
SR_API double sr_font_weight(const SrFont *);
SR_API bool sr_font_is_italic(const SrFont *);
SR_API size_t sr_font_family_name(const SrFont *, char *buffer, size_t capacity);  // returns the full length
SR_API size_t sr_font_postscript_name(const SrFont *, char *buffer, size_t capacity);
SR_API bool sr_font_glyphs(const SrFont *, const uint16_t *utf16, uint16_t *glyphs, int32_t count);  // like CTFontGetGlyphsForCharacters
SR_API void sr_font_advances(const SrFont *, const uint16_t *glyphs, double *advances, int32_t count);
SR_API SrPath *sr_font_copy_glyph_path(const SrFont *, uint16_t glyph);

// ------------------------------------------------------------------- text
typedef enum { SR_ALIGN_LEFT = 0, SR_ALIGN_CENTER = 1, SR_ALIGN_RIGHT = 2, SR_ALIGN_JUSTIFIED = 3, SR_ALIGN_NATURAL = 4 } SrTextAlign;  // = NSTextAlignment on iOS
// NATURAL is left, unless the direction is set to RTL. As in UIKit, Arabic or Hebrew letters alone do not move text to the
// right: in an app that runs in such a language, ask for the right.
typedef enum {  // = NSLineBreakMode
    SR_BREAK_WORD_WRAP = 0, SR_BREAK_CHAR_WRAP = 1, SR_BREAK_CLIP = 2,
    SR_BREAK_TRUNCATE_HEAD = 3, SR_BREAK_TRUNCATE_TAIL = 4, SR_BREAK_TRUNCATE_MIDDLE = 5
} SrLineBreak;
typedef enum { SR_DIRECTION_NATURAL = 0, SR_DIRECTION_LTR = 1, SR_DIRECTION_RTL = 2 } SrTextDirection;
enum { SR_LINE_NONE = 0, SR_LINE_SINGLE = 1, SR_LINE_DOUBLE = 2, SR_LINE_DOTTED = 3, SR_LINE_DASHED = 4, SR_LINE_DASH_DOT = 5, SR_LINE_DASH_DOT_DOT = 6 };

typedef struct {
    const SrFont *font;        // NULL: system 17
    SrColor color;
    SrColor background;        // alpha 0: none
    double kern;               // extra points per character
    double baseline_offset;    // positive raises
    int32_t underline, strikethrough;  // SR_LINE_*
    SrColor underline_color, strikethrough_color;  // alpha 0: use `color`
    SrSize shadow_offset;
    double shadow_blur;
    SrColor shadow_color;      // alpha 0: none
    // NSAttributedString's strokeWidth, in percent of the font size, centred on the letters' edges. 0: none, above 0: only the
    // outline, below 0: over the filled letters. Widths and lines stay the same.
    double stroke_width;
    SrColor stroke_color;      // alpha 0: use `color`
} SrTextAttributes;
SR_API SrTextAttributes sr_text_attributes_default(void);  // system 17, black

// Append runs in order.
SR_API SrText *sr_text_create(void);
SR_API void sr_text_append(SrText *, const char *utf8, size_t length, const SrTextAttributes *);
// An inline box (NSTextAttachment, SwiftUI Image in Text). It is one UTF-16
// unit, U+FFFC. bounds.origin.y is the offset below the baseline, so
// -height sits on the baseline. `image` may be NULL.
SR_API void sr_text_append_attachment(SrText *, SrRect bounds, const SrImage *image);
// The same, drawn from a recording at any size without blurring. The recording
// covers `size` points and is stretched to the box. With `tint` (NULL: none) it
// is drawn in that one colour, as template images and symbols are.
SR_API void sr_text_append_picture(SrText *, SrRect bounds, const SrPicture *, SrSize size, const SrColor *tint);
SR_API int64_t sr_text_length(const SrText *);  // UTF-16

typedef struct {
    double max_width;       // <= 0 or infinite: unlimited
    double max_height;      // <= 0 or infinite: unlimited; drops lines that do not fit
    int32_t max_lines;      // 0: unlimited
    SrTextAlign align;
    SrLineBreak line_break; // the truncating modes wrap by word and truncate the last line
    SrTextDirection direction;
    double line_spacing;    // added between lines
    double line_height_multiple;  // 0 or 1: natural
    double min_line_height, max_line_height;  // 0: none
    double paragraph_spacing;     // added after each newline
} SrParagraphStyle;
SR_API SrParagraphStyle sr_paragraph_style_default(void);

// Settings for single paragraphs, as in NSParagraphStyle. A paragraph uses the
// format that covers its first character, and nothing from SrParagraphStyle but
// the limits and the line break mode. Without one it follows SrParagraphStyle.
typedef struct {
    double location;           // points from the leading edge
    SrTextAlign align;         // LEFT or NATURAL: text starts there; CENTER; RIGHT: text ends there
} SrTabStop;
typedef struct {
    SrTextAlign align;
    SrTextDirection direction;
    double line_spacing, line_height_multiple, min_line_height, max_line_height;
    double paragraph_spacing, paragraph_spacing_before;
    double first_line_indent, head_indent;  // from the leading edge
    double tail_indent;        // above 0: from the leading edge; otherwise from the trailing edge
    const SrTabStop *tabs;     // copied
    int32_t tab_count;
    double default_tab_interval;  // after the last stop; 0: every 28 points
} SrParagraphFormat;
SR_API SrParagraphFormat sr_paragraph_format_default(void);
SR_API void sr_text_set_paragraph_format(SrText *, SrRange, const SrParagraphFormat *);  // UTF-16; a later call wins

// Lets lines end inside a word, with a hyphen, as NSParagraphStyle's hyphenationFactor does: when a line broken between words
// would fill less than this share of its width (0: never, the default; 1: whenever a part of the next word fits). Uses the
// language given to sr_fonts_set_language, if /usr/share/hyphen (or SIMRENDER_HYPHEN_PATH) has patterns for it; Ubuntu's
// hyphen-en-us package has the English ones. A soft hyphen (U+00AD) in the text works without this call. The hyphens
// drawn are not part of any range.
SR_API void sr_text_set_hyphenation(SrText *, SrRange, double factor);  // UTF-16; a later call wins

SR_API SrTextLayout *sr_text_layout_create(const SrText *, const SrParagraphStyle *);
// Tight size: longest line and total height, not rounded. UILabel rounds this
// up to whole pixels.
SR_API SrSize sr_text_layout_size(const SrTextLayout *);
// The same width, but counting the space at which a line wraps. SwiftUI's Text
// reports this one.
SR_API double sr_text_layout_width_with_spaces(const SrTextLayout *);
SR_API double sr_text_layout_min_width(const SrTextLayout *);  // longest unbreakable piece
SR_API double sr_text_layout_ideal_width(const SrTextLayout *);  // width without wrapping
SR_API bool sr_text_layout_is_truncated(const SrTextLayout *);
SR_API int32_t sr_text_layout_line_count(const SrTextLayout *);
typedef struct {
    SrRect rect;       // full line box
    double baseline;   // y from the top of the layout
    double ascent, descent;
    SrRange range;     // includes a trailing newline
} SrTextLine;
SR_API bool sr_text_layout_line(const SrTextLayout *, int32_t index, SrTextLine *out);
// Position for a tap, and the caret for a position.
SR_API int64_t sr_text_layout_index_at(const SrTextLayout *, SrPoint);
SR_API SrRect sr_text_layout_caret(const SrTextLayout *, int64_t index);
// Writes up to `capacity` rects and returns the total (selection highlights,
// link hit areas, attachment frames).
SR_API int32_t sr_text_layout_rects(const SrTextLayout *, SrRange, SrRect *out, int32_t capacity);
SR_API SrRange sr_text_layout_word_at(const SrTextLayout *, int64_t index);
// The glyphs of a layout, for text systems like Core Text that place them themselves. Each call hands over neighbouring
// glyphs in one font and direction, from left to right on their line. Pointers are only valid during the call.
// Attachments and tabs come as SR_NO_GLYPH with their width. Text cut off or replaced by an ellipsis is reported at the
// index where the cut begins.
#define SR_NO_GLYPH 0xFFFF
typedef struct {
    int32_t line, count;
    const SrFont *font;         // may be another than the text asked for, when that one lacks the characters
    const uint16_t *glyphs;
    const SrPoint *positions;   // x from the layout's left edge, y down from the line's baseline
    const double *advances;
    const int64_t *indices;     // of each glyph's first character
    bool right_to_left;
} SrGlyphRun;
SR_API void sr_text_layout_visit_glyphs(const SrTextLayout *, void (*visit)(void *user, const SrGlyphRun *), void *user);
// What may happen before each UTF-16 unit of a text. The first unit has none of the line flags.
enum { SR_BREAK_BEFORE_LINE = 1, SR_BREAK_BEFORE_MUST = 2, SR_BREAK_BEFORE_CHARACTER = 4 };  // a line may start here; must; a character starts here
SR_API void sr_text_break_flags(const uint16_t *utf16, int32_t count, uint8_t *flags);

// ----------------------------------------------------------------- layers
typedef enum { SR_LAYER_PLAIN = 0, SR_LAYER_GRADIENT = 1, SR_LAYER_SHAPE = 2 } SrLayerKind;

// Numeric properties. All are set, read and animated the same way, as an array
// of doubles. The comment gives the component count and the default.
typedef enum {
    SR_BOUNDS = 0,          // 4: x y w h = 0
    SR_POSITION,            // 2: 0 0
    SR_ANCHOR_POINT,        // 2: 0.5 0.5
    SR_Z_POSITION,          // 1: 0
    SR_TRANSFORM,           // 16: identity (CATransform3D order)
    SR_SUBLAYER_TRANSFORM,  // 16: identity
    SR_OPACITY,             // 1: 1
    SR_HIDDEN,              // 1: 0
    SR_MASKS_TO_BOUNDS,     // 1: 0
    SR_DOUBLE_SIDED,        // 1: 1
    SR_BACKGROUND_COLOR,    // 4: clear
    SR_CORNER_RADIUS,       // 1: 0
    SR_CORNER_MASK,         // 1: 15 (SR_CORNER_*)
    SR_CORNER_CURVE,        // 1: SR_CORNER_CIRCULAR
    SR_BORDER_WIDTH,        // 1: 0
    SR_BORDER_COLOR,        // 4: opaque black
    SR_SHADOW_COLOR,        // 4: opaque black
    SR_SHADOW_OPACITY,      // 1: 0
    SR_SHADOW_OFFSET,       // 2: 0 -3
    SR_SHADOW_RADIUS,       // 1: 3
    SR_CONTENTS_GRAVITY,    // 1: SR_GRAVITY_RESIZE
    SR_CONTENTS_RECT,       // 4: 0 0 1 1
    SR_CONTENTS_CENTER,     // 4: 0 0 1 1
    SR_CONTENTS_TINT,       // 4: clear (off); draws the contents' alpha in this colour
    SR_CONTENTS_FILTER,     // 1: SR_FILTER_LINEAR
    SR_BLEND_MODE,          // 1: SR_BLEND_NORMAL
    // Effects used by UIVisualEffectView and SwiftUI modifiers.
    SR_BLUR_RADIUS,         // 1: 0, blurs this layer and its sublayers
    SR_COLOR_MATRIX,        // 20: identity, 4x5 row-major, on this layer and its sublayers
    SR_BACKDROP_BLUR_RADIUS,// 1: 0, blurs what is behind this layer's rounded bounds
    SR_BACKDROP_SATURATION, // 1: 1
    // SR_LAYER_GRADIENT
    SR_GRADIENT_TYPE,       // 1: SR_GRADIENT_LINEAR
    SR_GRADIENT_COLORS,     // 4 per stop: none
    SR_GRADIENT_LOCATIONS,  // 1 per stop: none = even
    SR_GRADIENT_START,      // 2: 0.5 0 (unit coordinates)
    SR_GRADIENT_END,        // 2: 0.5 1
    // SR_LAYER_SHAPE
    SR_FILL_COLOR,          // 4: opaque black
    SR_FILL_EVEN_ODD,       // 1: 0
    SR_STROKE_COLOR,        // 4: clear
    SR_STROKE_START,        // 1: 0
    SR_STROKE_END,          // 1: 1
    SR_LINE_WIDTH,          // 1: 1
    SR_LINE_CAP,            // 1: SR_CAP_BUTT
    SR_LINE_JOIN,           // 1: SR_JOIN_MITER
    SR_MITER_LIMIT,         // 1: 10
    SR_LINE_DASH_PHASE,     // 1: 0
    SR_LINE_DASH_PATTERN,   // n: none
    SR_EDGE_ANTIALIASING,   // 1: 1. CALayer.allowsEdgeAntialiasing, for square corners. UIKit's default is 0.
    SR_CONTENTS_TILED,      // 1: 0. SR_CONTENTS_CENTER repeats instead of stretching (UIImage.ResizingMode.tile)
    SR_MATERIAL,            // 16: 0 (off). An SrMaterial, drawn below the background colour in the layer's rounded
                            // bounds. Fades with the layer's opacity, but not with a parent's.
    // Liquid Glass (UIGlassEffect, glassEffect(_:in:)), over whatever is behind this layer's rounded bounds. It draws its own
    // rim light, outline and shadow, and nothing else is needed on the layer. Contents and sublayers go on top.
    // Works under scaling and translation. Under rotation or in a recorded context it falls back to a plain translucent fill.
    // In a layer that is masked, blurred, recoloured or blended as a whole, glass cannot see the screen. Fading one is fine: then
    // the layers in it fade one by one.
    SR_GLASS,               // 1: SR_GLASS_NONE
    SR_GLASS_DARK,          // 1: 0. 1: dark appearance (regular glass). See sr_layer_glass_luminance.
    SR_GLASS_TINT,          // 4: clear (off). UIGlassEffect.tintColor
    // On a plain layer around several glass layers: they are drawn as one, below all of this layer's sublayers, and those
    // closer than about half this distance flow together. UIGlassContainerEffect.spacing, GlassEffectContainer(spacing:).
    SR_GLASS_SPACING,       // 1: 0 (not a container)
    // The layer's clock (CAMediaTiming). Its time is (parent's time - begin) * speed + offset, where the root's parent has
    // the time passed to render, tick and the like. Animations on it and below run on that time. Not animatable.
    // Speed 0 stops the clock; the offset then picks the moment to show.
    SR_SPEED,               // 1: 1
    SR_TIME_OFFSET,         // 1: 0
    SR_BEGIN_TIME,          // 1: 0
    // Glass that is not a plain rounded rectangle.
    SR_GLASS_BOTTOM_RADIUS, // 1: -1 (as the others). Radius of the two bottom corners: sheets of iOS 26 and later
    // A popover's arrow, outside the layer's bounds: side (as UIPopoverArrowDirection: 1 up, 2 down, 4 left, 8 right; 0 for
    // none), where along that side its tip is, in the layer's coordinates, and how far it sticks out.
    SR_GLASS_ARROW,         // 3: 0, 0, 0
    SR_CONTENTS_MULTIPLY,   // 4: opaque white (off). The contents' own colours are multiplied by this one
    // Draws the sublayers several times, the first copy at the bottom (CAReplicatorLayer). Only the first copy is hit tested.
    // Copy i (0, 1, ...) is moved by the transform i times, around the centre of the bounds, and shows
    // its sublayers as they were i * delay seconds before, in the time of this layer. Its drawing is multiplied by the
    // colour plus i times the offsets, each part kept within 0...1. The transform, colour, offsets and count animate.
    SR_INSTANCE_COUNT,      // 1: 1
    SR_INSTANCE_DELAY,      // 1: 0. Not animatable
    SR_INSTANCE_TRANSFORM,  // 16: identity
    SR_INSTANCE_COLOR,      // 4: opaque white
    SR_INSTANCE_COLOR_OFFSETS, // 4: 0, for red, green, blue and alpha
    SR_BACKDROP_COLOR_MATRIX, // 20: identity, 4x5 row-major, on what is behind this layer's rounded bounds, after blur and saturation
    SR_ANCHOR_Z,            // 1: 0. CALayer.anchorPointZ: transforms turn around a point this far in front of the layer
    // With 1, SR_COLOR_MATRIX changes what is behind the layer instead: it shows through the layer and its sublayers, as much as
    // they cover, and their own colours aren't drawn. Nothing is behind the parts of a group that is faded, blurred or masked.
    SR_COLOR_MATRIX_BEHIND, // 1: 0. Not animatable
    SR_BACKGROUND_BLEND_MODE, // 1: SR_BLEND_NORMAL. How the background colour alone mixes with what is behind it
    SR_LAYER_PROPERTY_COUNT,

    // Animation only: parts of the properties above (CAAnimation key paths).
    SR_KEY_POSITION_X = 100, SR_KEY_POSITION_Y, SR_KEY_BOUNDS_ORIGIN, SR_KEY_BOUNDS_SIZE,
    SR_KEY_ROTATION_X, SR_KEY_ROTATION_Y, SR_KEY_ROTATION_Z,   // transform.rotation.*
    SR_KEY_SCALE, SR_KEY_SCALE_X, SR_KEY_SCALE_Y,              // transform.scale.*
    SR_KEY_TRANSLATION_X, SR_KEY_TRANSLATION_Y,                // transform.translation.*
    // The same parts of sublayerTransform, in the same order
    SR_KEY_SUBLAYERS_ROTATION_X = 124, SR_KEY_SUBLAYERS_ROTATION_Y, SR_KEY_SUBLAYERS_ROTATION_Z,
    SR_KEY_SUBLAYERS_SCALE, SR_KEY_SUBLAYERS_SCALE_X, SR_KEY_SUBLAYERS_SCALE_Y,
    SR_KEY_SUBLAYERS_TRANSLATION_X, SR_KEY_SUBLAYERS_TRANSLATION_Y,
    SR_KEY_PATH = 200                                          // shape path (sr_animation_add_path)
} SrLayerProperty;

typedef enum {
    SR_GRAVITY_RESIZE = 0, SR_GRAVITY_RESIZE_ASPECT, SR_GRAVITY_RESIZE_ASPECT_FILL, SR_GRAVITY_CENTER,
    SR_GRAVITY_TOP, SR_GRAVITY_BOTTOM, SR_GRAVITY_LEFT, SR_GRAVITY_RIGHT,
    SR_GRAVITY_TOP_LEFT, SR_GRAVITY_TOP_RIGHT, SR_GRAVITY_BOTTOM_LEFT, SR_GRAVITY_BOTTOM_RIGHT
} SrGravity;  // top is the top of the screen

SR_API SrLayer *sr_layer_create(SrLayerKind);
// How far a transform (16 numbers) turns around x, y or z (0, 1, 2), which is what the rotation keys replace.
SR_API double sr_transform_angle(const double *transform, int axis);
SR_API void sr_layer_set(SrLayer *, SrLayerProperty, const double *values, int32_t count);
// Returns the property's component count and copies up to `capacity` of them.
SR_API int32_t sr_layer_get(const SrLayer *, SrLayerProperty, double *out, int32_t capacity);
// The same, with animations applied at `time`: CALayer.presentation().
SR_API int32_t sr_layer_get_presentation(const SrLayer *, SrLayerProperty, double time, double *out, int32_t capacity);
// Contents: an image, or a picture recorded by draw(_:). A picture is drawn in
// the layer's bounds coordinates (not moved to the bounds origin) and clipped
// to the bounds. Each replaces the other; NULL clears.
SR_API void sr_layer_set_image(SrLayer *, const SrImage *);
SR_API void sr_layer_set_picture(SrLayer *, const SrPicture *);
// Makes SR_BLUR_RADIUS and SR_BACKDROP_BLUR_RADIUS follow this image's alpha, stretched over the bounds: 1 is the whole radius,
// 0 is sharp (CAFilter's variableBlur). Past the bounds, the image's edges go on. NULL: the same blur everywhere.
SR_API void sr_layer_set_blur_mask(SrLayer *, const SrImage *);
SR_API void sr_layer_set_path(SrLayer *, const SrPath *);         // SR_LAYER_SHAPE; copied
SR_API void sr_layer_set_shadow_path(SrLayer *, const SrPath *);  // copied
SR_API void sr_layer_set_mask(SrLayer *, SrLayer *mask);          // mask is in this layer's coordinates
// Draws `source`, with everything in it, a second time as part of this layer, also when the source is faded out.
// It must be in the same tree. It isn't kept alive: when it goes away, so does its copy. NULL: none.
typedef enum {
    SR_PORTAL_MATCHES_POSITION = 1,  // at the source's own place on the screen; else at this layer's corner
    SR_PORTAL_MATCHES_OPACITY = 2,   // with the source's own opacity
    SR_PORTAL_HIDES_SOURCE = 4,      // the source is drawn only here
} SrPortalFlags;
SR_API void sr_layer_set_portal(SrLayer *, SrLayer *source, int flags);
// For the owner's use, for example an unretained UIView pointer.
SR_API void sr_layer_set_user_data(SrLayer *, void *);
SR_API void *sr_layer_get_user_data(const SrLayer *);
SR_API void sr_layer_set_name(SrLayer *, const char *);

// Tree. A parent retains its sublayers; inserting moves a layer from any
// previous parent.
SR_API void sr_layer_insert(SrLayer *parent, SrLayer *child, int32_t index);  // index < 0 or past the end: append
SR_API void sr_layer_remove_from_parent(SrLayer *);
SR_API SrLayer *sr_layer_parent(const SrLayer *);  // not retained
SR_API int32_t sr_layer_child_count(const SrLayer *);
SR_API SrLayer *sr_layer_child(const SrLayer *, int32_t index);  // not retained

// Geometry. With `time`, uses presentation values; pass NAN for model values.
SR_API bool sr_layer_convert_point(const SrLayer *from, const SrLayer *to, SrPoint, double time, SrPoint *out);  // NULL `to`/`from`: the root's superlayer space
// The time on this layer's clock when the root is given `time`: CACurrentMediaTime() to convertTime(_:from: nil).
SR_API double sr_layer_convert_time(const SrLayer *, double time);
SR_API SrLayer *sr_layer_hit_test(SrLayer *, SrPoint in_superlayer, double time);  // deepest layer, not retained

// Brightness behind a glass layer or container when it was last drawn, 0...1, or -1 if it never was. Small glass such as
// bars turns dark over dark content, and so do its labels; the owner decides when, and sets SR_GLASS_DARK.
SR_API double sr_layer_glass_luminance(const SrLayer *);

// ------------------------------------------------------------- picker wheels
// Where iOS draws the rows of a picker wheel. Lay every row out in the middle of its column, vertically centred in the
// picker, with its anchor point at its centre, and give its layer this transform.
typedef struct {
    SrTransform3D transform;  // CATransform3D order, with perspective
    SrPoint center;           // how far it moves the row's centre, for taps and accessibility
    double opacity;           // from 1 at the front down to 0; multiply it with the text's own
} SrWheelRow;
// `rows` is the distance from the front in rows, positive below, with a fraction while the wheel turns. `x` is from the
// middle of the whole picker to the row's centre. `scale` shrinks the row: iOS draws rows outside the band at 0.9 of
// the size of the chosen one. Returns false when the row can't be seen.
SR_API bool sr_wheel_row(double rows, double row_height, double picker_height, double x, double scale, SrWheelRow *out);
// The reverse, for taps: the distance from the front, in rows, of what shows `y` below the middle.
SR_API double sr_wheel_rows_at(double y, double row_height, double picker_height);

// ------------------------------------------------------------- animations
typedef enum { SR_FILL_REMOVED = 0, SR_FILL_FORWARDS = 1, SR_FILL_BACKWARDS = 2, SR_FILL_BOTH = 3 } SrFillMode;
typedef enum { SR_CALC_LINEAR = 0, SR_CALC_DISCRETE = 1, SR_CALC_CUBIC = 2 } SrCalculationMode;

// One keyframe track. Two keyframes make a CABasicAnimation; more make a
// CAKeyframeAnimation. Leave a CABasicAnimation's missing end out by reading
// the model value first.
SR_API SrAnimation *sr_animation_create(SrLayerProperty, double duration);
// `key_time` is 0...1, increasing.
SR_API void sr_animation_add_keyframe(SrAnimation *, double key_time, const double *values, int32_t count);
SR_API void sr_animation_add_path(SrAnimation *, double key_time, const SrPath *);  // SR_KEY_PATH; same element structure to blend
// Cubic Bezier. segment -1: the whole animation; n: between keyframes n and n+1.
SR_API void sr_animation_set_timing(SrAnimation *, int32_t segment, double c1x, double c1y, double c2x, double c2y);
// Replaces the timing curve with a damped spring (CASpringAnimation). The
// duration stays as set; sr_spring_settling_duration gives the natural one.
SR_API void sr_animation_set_spring(SrAnimation *, double mass, double stiffness, double damping, double initial_velocity);
SR_API double sr_spring_settling_duration(double mass, double stiffness, double damping, double initial_velocity);
SR_API void sr_animation_set_calculation_mode(SrAnimation *, SrCalculationMode);
SR_API void sr_animation_set_repeat(SrAnimation *, double count, bool autoreverses);  // INFINITY: forever
SR_API void sr_animation_set_speed(SrAnimation *, double speed, double time_offset);
SR_API void sr_animation_set_fill_mode(SrAnimation *, SrFillMode, bool removed_on_completion);
SR_API void sr_animation_set_additive(SrAnimation *, bool);
// `finished` is false when the animation is removed or replaced early; the call
// then comes from inside the removing or replacing function. Finished
// animations are reported from sr_layer_tick.
typedef void (*SrAnimationCompletion)(void *user, bool finished);
SR_API void sr_animation_set_completion(SrAnimation *, SrAnimationCompletion, void *user);

// Starts at `begin_time` on the layer's clock, so sr_layer_convert_time(layer, now) + delay. That is now + delay unless
// the layer or one above it has its own SR_SPEED, SR_TIME_OFFSET or SR_BEGIN_TIME. An animation belongs to
// one layer; adding with a key already in use replaces that one. NULL key: anonymous.
SR_API void sr_layer_add_animation(SrLayer *, SrAnimation *, const char *key, double begin_time);
// Lets an animation that was added start later than it was told to. For hosts that, like Core Animation, count from the frame that
// shows an animation first, not from when it was added. Before that frame is drawn.
SR_API void sr_animation_delay(SrAnimation *, double seconds);
SR_API void sr_layer_remove_animation(SrLayer *, const char *key);
SR_API void sr_layer_remove_all_animations(SrLayer *);
SR_API bool sr_layer_has_animation(const SrLayer *, const char *key);
// Call once per frame, before rendering. Removes finished animations in the
// tree, then calls their completions. Returns true while any animation remains.
SR_API bool sr_layer_tick(SrLayer *root, double time);

// -------------------------------------------------------------- rendering
// The simulated screen: size in points, scale 2 or 3.
SR_API SrSurface *sr_surface_create(double width, double height, double scale);
// Draws the tree and returns true, or returns false and leaves the pixels when
// nothing has changed since the last frame. `root` is positioned in points.
SR_API bool sr_surface_render(SrSurface *, SrLayer *root, double time, SrColor background);
// The same, but returns as soon as it is known what to draw. The layers can then change for the next frame, while the engine's own
// thread draws this one. If it returns false there is nothing to draw, and `done` isn't called. Functions that look at the
// surface's pixels, and the next call for the same surface, wait until it is done.
SR_API bool sr_surface_render_start(SrSurface *, SrLayer *root, double time, SrColor background, SrDone done, void *user);
// Waits until everything that was started is drawn, and frees what that held. Call it on the thread that owns the layers.
SR_API void sr_drawing_wait(void);
// Goes on with the animations of the last frame while the app is busy, as Apple's render server does. The surface keeps a copy of
// the tree as it was in its last sr_surface_render or sr_surface_render_start, and this draws that copy at a later time. It may be
// called on any thread while others change layers, but never at the same moment as the other functions of this surface: use one
// lock for all of them. False, and nothing is drawn, once nothing moves anymore, and in the first call, which turns this on: make
// that one right after creating the surface. Completions are still called by sr_layer_tick only.
// The copy belongs to the layers: when two surfaces show the same ones, both go on with what was rendered last in either.
SR_API bool sr_surface_carry_on(SrSurface *, double time, SrDone done, void *user);
// Pictures that move are drawn at the nearest quarter of a pixel, or whole pixel if they are enlarged a lot. This counts how
// often that happened. If it went up while drawing the last frame before things come to rest, draw that frame once more, for
// the exact places. sr_surface_render does so by itself, so keep calling it. For drawings that were started, ask after
// sr_drawing_wait, or in `done`.
SR_API uint64_t sr_moved_picture_count(void);
// From the next frame that sr_surface_render really draws, the pixels go to this memory instead of the surface's own: red,
// green, blue, alpha. It must outlive the surface, or the frame that follows the next call. Until then, and as long as
// sr_surface_render returns false, the last frame stays where it is, so a screen with several buffers gives the next one
// before each frame, and shows it if that returned true. NULL: memory of its own again. False: too few bytes_per_row.
SR_API bool sr_surface_set_pixels(SrSurface *, void *pixels, int64_t bytes_per_row);
// Promises that this memory keeps what was last drawn into it until the next drawing, except for alpha, and that it stays there
// until another frame has been drawn. Frames that are started, by sr_surface_render_start or sr_context_draw_start, then draw
// only the rows that changed. Say it before each frame. `life` is any number but 0 that is another one once the memory is new or has
// been used for something else. 0 takes the promise back.
SR_API void sr_pixels_stay(const void *pixels, uint64_t life);
SR_API int32_t sr_surface_pixel_width(const SrSurface *);
SR_API int32_t sr_surface_pixel_height(const SrSurface *);
// Premultiplied RGBA, valid until the next render. For streaming.
SR_API const void *sr_surface_pixels(const SrSurface *, int64_t *bytes_per_row);
SR_API SrImage *sr_surface_copy_image(const SrSurface *);
SR_API bool sr_surface_write_png(const SrSurface *, const char *path);
// Draws a layer and its sublayers, without its position: CALayer.render(in:).
SR_API void sr_layer_render(SrLayer *, SrContext *, double time);
// The tree as JSON (kind, name, frame on screen, opacity) for tests and agents.
SR_API void sr_layer_write_json(const SrLayer *root, double time, SrDataWriter write, void *user);

// ------------------------------------------------------ typed conveniences
static inline SrColor sr_rgba(double r, double g, double b, double a) { SrColor c = {r, g, b, a}; return c; }
static inline SrRect sr_rect(double x, double y, double w, double h) { SrRect r = {{x, y}, {w, h}}; return r; }
static inline SrPoint sr_point(double x, double y) { SrPoint p = {x, y}; return p; }
static inline SrSize sr_size(double w, double h) { SrSize s = {w, h}; return s; }
static inline SrAffine sr_affine_identity(void) { SrAffine t = {1, 0, 0, 1, 0, 0}; return t; }
static inline void sr_layer_set_number(SrLayer *l, SrLayerProperty p, double v) { sr_layer_set(l, p, &v, 1); }
static inline void sr_layer_set_point(SrLayer *l, SrLayerProperty p, double x, double y) { double v[2] = {x, y}; sr_layer_set(l, p, v, 2); }
static inline void sr_layer_set_rect(SrLayer *l, SrLayerProperty p, SrRect r) { double v[4] = {r.origin.x, r.origin.y, r.size.width, r.size.height}; sr_layer_set(l, p, v, 4); }
static inline void sr_layer_set_color(SrLayer *l, SrLayerProperty p, SrColor c) { double v[4] = {c.r, c.g, c.b, c.a}; sr_layer_set(l, p, v, 4); }
static inline void sr_layer_set_transform(SrLayer *l, SrLayerProperty p, SrTransform3D t) { sr_layer_set(l, p, t.m, 16); }
static inline void sr_layer_set_affine_transform(SrLayer *l, SrAffine t) {
    double v[16] = {t.a, t.b, 0, 0, t.c, t.d, 0, 0, 0, 0, 1, 0, t.tx, t.ty, 0, 1};
    sr_layer_set(l, SR_TRANSFORM, v, 16);
}
// Sets bounds size and position for the current anchor point, like UIView.frame
// with an identity transform.
static inline void sr_layer_set_frame(SrLayer *l, SrRect f) {
    double a[2], b[4];
    if (sr_layer_get(l, SR_ANCHOR_POINT, a, 2) != 2 || sr_layer_get(l, SR_BOUNDS, b, 4) != 4) return;
    b[2] = f.size.width; b[3] = f.size.height;
    sr_layer_set(l, SR_BOUNDS, b, 4);
    sr_layer_set_point(l, SR_POSITION, f.origin.x + a[0] * f.size.width, f.origin.y + a[1] * f.size.height);
}

#if defined(__cplusplus)
}
#endif
#endif  // SIMRENDER_H
