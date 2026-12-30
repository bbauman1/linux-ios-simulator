#pragma once
#include <stdint.h>
// A piece of a path. It is a struct of C, so that C functions and blocks can take it: apps hand such functions to
// CGPath.apply. Path.swift gives it its members.
typedef struct SIMPathElement {
  int32_t _kind;
  void *_Nonnull _corners;
} SIMPathElement;
