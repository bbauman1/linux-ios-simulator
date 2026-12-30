#pragma once
#include "internal.h"
#include "include/core/SkPicture.h"

#include <atomic>
#include <chrono>

// Times its own lifetime for SIMRENDER_TRACE. Only for one thread at a time, and the last one made has to end first.
struct Trace {
    using Clock = std::chrono::steady_clock;
    static double limit();  // below zero: off
    static bool with_calls();
    Trace() = default;
    Trace(const Trace &) = delete;
    ~Trace() { if (on_) end(); }
    void begin(const char *format, ...) __attribute__((format(printf, 2, 3)));
    double so_far() const;
    void note(const std::string &s) { if (on_) what_ += s; }
    bool on() const { return on_; }
    std::atomic<int64_t> work = 0, clearing = 0, reading = 0;  // of all cores, in nanoseconds
    void list_calls(SkDrawable *, int width, int height);

private:
    void end();
    bool on_ = false;
    std::string what_, more_;
    size_t at_ = 0;
    double extra_ = 0;
    Clock::time_point began_;
};
