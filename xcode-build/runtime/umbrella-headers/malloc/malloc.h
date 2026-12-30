// Apple's name for malloc.h
#pragma once
#include <malloc.h>
#include <stdlib.h>
#define malloc_size(_pointer) malloc_usable_size((void *)(_pointer))
