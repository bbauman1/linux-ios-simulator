// The drum of a picker wheel, fitted to iOS 18.0's (test-apps/10-calendar-uikit). Rows lie flat against it, one row height
// apart around it, and are seen from a point in front of the picker's middle.
#include "simrender.h"

#include <algorithm>
#include <cmath>

namespace {
const double kEye = 1000;  // from the front of the drum
double radius(double picker) { return std::max(20.0, 20 + 0.348 * picker); }  // 95.2 when 216 high, 79.9 when 172
// Rows fade a little up to the knee, then quickly.
double brightness(double y, double picker) {
    const double at = std::fabs(y) / (picker / 2), front = 0.157, knee = 0.535, gone = 0.91, dim = 0.89;
    if (at <= front) return 1;
    return at <= knee ? 1 - (1 - dim) * (at - front) / (knee - front) : std::max(0.0, dim * (gone - at) / (gone - knee));
}
}  // namespace

bool sr_wheel_row(double rows, double row_height, double picker_height, double x, double scale, SrWheelRow *out) {
    if (!out) return false;
    *out = SrWheelRow{};
    const double r = radius(picker_height), angle = rows * row_height / r;
    if (!(std::fabs(angle) < 1.5)) return false;
    const double s = std::sin(angle), c = std::cos(angle), back = r * (1 - c) / kEye;
    double *m = out->transform.m;
    m[0] = scale;                                                     // m11
    m[4] = -scale * x * s / kEye; m[5] = scale * c; m[7] = scale * s / kEye;  // m21, m22, m24
    m[10] = 1;
    m[12] = -x * back; m[13] = r * s; m[15] = 1 + back;               // m41, m42, m44
    out->center = {m[12] / m[15], m[13] / m[15]};
    out->opacity = brightness(out->center.y, picker_height);
    return out->opacity > 0;
}

double sr_wheel_rows_at(double y, double row_height, double picker_height) {
    const double r = radius(picker_height);
    double low = 0, high = 1.5;  // the angle whose row is centred at y
    for (int i = 0; i < 40; i++) {
        const double a = (low + high) / 2;
        (r * std::sin(a) / (1 + r * (1 - std::cos(a)) / kEye) < std::fabs(y) ? low : high) = a;
    }
    return std::copysign((low + high) / 2 * r / row_height, y);
}
