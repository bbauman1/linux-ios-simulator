// New pixels in short form, as the app's side of the link writes them (pack_rows in link/simlink.c).
// Used by the server and by the page.

/**
 * Writes one rectangle of `w` by `h` pixels to `out`, where its first pixel is at `start` and rows are `stride` apart.
 * Reads `packed` from `at`, and returns where the next rectangle begins.
 */
export function unpackRows(packed, at, out, start, stride, w, h) {
  for (let row = 0; row < h; row++) {
    let to = start + row * stride;
    const end = to + w;
    while (to < end) {
      const count = packed[at] >>> 2, kind = packed[at++] & 3;
      if (!count || to + count > end) throw new Error("the packed pixels are damaged");
      if (kind === 0) { // as they are
        if (count < 24) for (let i = 0; i < count; i++) out[to + i] = packed[at + i];
        else out.set(packed.subarray(at, at + count), to);
        at += count;
      } else if (kind === 1) { // one color
        const color = packed[at++];
        if (count < 24) for (let i = 0; i < count; i++) out[to + i] = color;
        else out.fill(color, to, to + count);
      } else { // the same as the row above
        if (!row) throw new Error("the packed pixels are damaged");
        if (count < 24) for (let i = to; i < to + count; i++) out[i] = out[i - stride];
        else out.copyWithin(to, to - stride, to - stride + count);
      }
      to += count;
    }
  }
  return at;
}
