// LZFSE and LZ4: formats of whole blocks, each of which can only be read or written at once.
#include <stddef.h>
#include <stdint.h>
typedef struct {
  enum { BLOCKS_LZFSE, BLOCKS_LZ4, BLOCKS_LZ4_RAW } kind;
  int decode, ended;
  uint8_t *in, *out;                    // what came in and isn't a whole block yet, and what is made and not yet handed out
  size_t in_n, in_room, from, to, room;  // out[from..<to] is still to be handed out. What lies before it is history that later blocks may refer to.
} Blocks;
// -1 is an error, 1 the end, and 0 neither
__attribute__((visibility("hidden"))) int blocks_step(Blocks *, const uint8_t **in, size_t *in_size, uint8_t **out, size_t *out_size, int last);
__attribute__((visibility("hidden"))) void blocks_free(Blocks *);
