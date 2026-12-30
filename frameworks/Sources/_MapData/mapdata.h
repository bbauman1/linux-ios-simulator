#pragma once
// world.bin and places.bin, which data.S puts into the library. Swift can't read arrays of unknown length.
extern const unsigned char tapsim_world[], tapsim_world_end[], tapsim_places[], tapsim_places_end[];
static inline const unsigned char *world_start(void) { return tapsim_world; }
static inline const unsigned char *world_end(void) { return tapsim_world_end; }
static inline const unsigned char *places_start(void) { return tapsim_places; }
static inline const unsigned char *places_end(void) { return tapsim_places_end; }
