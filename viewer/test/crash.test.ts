import assert from "node:assert/strict";
import { test } from "node:test";
import { explain } from "../src/crash.ts";

const crash = `loading
App/Main.swift:3: Fatal error: Index out of range

*** Signal 4: Backtracing from 0x7f01... done ***

*** Program crashed: Illegal instruction at 0x00007f01 ***

Platform: x86_64 Linux (Ubuntu 24.04.5 LTS)

Thread 0:

  0      0x00007f01 epoll_wait + 82 in libc.so.6

Thread 1 "App" crashed:

  0      0x00007f02 load() + 208 in App at /App/Main.swift:3:9
  1 [ra] 0x00007f03 main + 16 in App

Registers:

rax 0x0000000000000001  1

Images (145 omitted):

0x00007f01–0x00007f02 libc.so.6

The app was ended by SIGILL`.split("\n");

test("a crash is explained by its reason and the thread that crashed", () => {
  assert.deepEqual(explain(crash).map((line) => line.trim()), [
    "loading", "App/Main.swift:3: Fatal error: Index out of range", "*** Program crashed: Illegal instruction at 0x00007f01 ***",
    'Thread 1 "App" crashed:', "0      0x00007f02 load() + 208 in App at /App/Main.swift:3:9", "1 [ra] 0x00007f03 main + 16 in App",
    "The app was ended by SIGILL",
  ]);
});

test("output that was cut off, or has no crash, still says something", () => {
  assert.equal(explain(crash.slice(0, 6)).at(-1), crash[5]);
  assert.deepEqual(explain(["a", "b", "c"], 2), ["b", "c"]);
});
