# Viewer and agent controls (track G)

Runs one app process and lets coding agents and people use it:

- **Agents** get an accessibility tree, screenshots, taps, text input, simulated
  services and logs, through MCP, HTTP or the command line.
- **People** get a live, touchable screen in the browser, with an element inspector
  and the app's output.

`fake-app/` is a stand-in app for tests: a small grocery list in C,
drawn with Cairo. An app joins in by speaking the protocol in [PROTOCOL.md](PROTOCOL.md),
most easily through `link/simlink.h`.

## Set up and try it (Ubuntu 24.04)

Needs Node 22.18 or later. The fake app also needs a C compiler and Cairo.

```sh
sudo apt install build-essential pkg-config libcairo2-dev fonts-inter
npm ci
make                              # builds build/fake-app
bin/simview run -- build/fake-app # prints the viewer link
```

Then, in another terminal:

```sh
bin/simview tree
bin/simview tap label=Settings
bin/simview screenshot out=screen.png
bin/simview tap label=Go frames=8 interval=60 out=frames.png   # eight pictures of what the tap starts, on one sheet
bin/simview start_recording
bin/simview stop_recording out=demo.mp4
bin/simview --help                # every action and option
```

More than taps:

```sh
bin/simview drag from="Row 1" to="Row 3" hold=600             # moves a row. Places are names or points: from=100,200
bin/simview draw points="100,300 150,340 200,300; 120,260"    # strokes, with a semicolon between them
bin/simview touches fingers='[{"at":"C4","hold":800},{"at":"E4","start":100,"hold":700}]'
bin/simview press_key key=n modifiers=command
bin/simview type_text identifier=name value="New name" replace=true
bin/simview steps steps='[{"action":"tap","label":"Jump"},{"wait":300},{"action":"tap","label":"Jump"}]'
bin/simview tap label=Add tree=changes                        # answers with what changed. tree=none says nothing
bin/simview performance                                       # pictures a second, longest pause, processor use
cp song.wav "$(bin/simview data)/Documents/"                  # the app's files
```

With `run --background` the command returns once the app is on screen, and `simview stop` ends it. `simview help tap` lists
the inputs of `tap`. Recordings need `ffmpeg`. They show touches as dots, have the app's sound, and cut still and quiet periods to one second.

`simview run` without an app waits for one started elsewhere, such as in a debugger.

UIKit apps join by themselves when `uikit/` is built with `-DSIMLINK_DIR=<this folder>/link`.

`render-app/` shows the real renderer in the viewer. Put `simrender.h` and `libsimrender.so`
from the `rendering/` track in `build/simrender/`, run `make build/render-app`, and start it the
same way. Its main loop is the pattern for UIKit to follow.

## Agents over MCP

```json
{ "mcpServers": { "ios-simulator": {
    "command": "/path/to/viewer/bin/simview", "args": ["mcp", "--", "/path/to/app"] } } }
```

Leave out `--` and the app to control one that `simview run` already started. Then a
person can watch in the browser while the agent works. Its touches show up as a dot.

Every action first resolves its target in the accessibility tree, sends real touches,
waits until the app is idle and returns the new tree. If an app stays busy, the result
says it had not settled. On a screen that turns out never to rest, such as a game, later
actions wait only 0.7 seconds, or as long as `settle_timeout` says.

## Playing test scripts

`simview play <flow.json> --out <folder> -- <app>` plays a script from `test-apps/` with real touches. It saves every
`shot` as `<name>-<light|dark>.png` and `.json`, named like the references there. Each scenario starts with an empty home
folder, which `{home}` in the app's command stands for. It exits with 1 if a step failed.

## UI tests

`simview uitest [options] -- <program>` starts a simulator without an app, and then the program. The program finds a Unix
socket in `SIMVIEW_DRIVER`, over which it starts apps, reads their elements and touches them: one line of JSON for each request
and one for each answer, see [`src/uitest.ts`](src/uitest.ts). `simview` ends with the program's exit code. `XCTestAdditions` in
`frameworks/` is the other side, and `./tapsim test <app folder>` puts it all together.

## HTTP

`POST /api/<action>` with a JSON body and `Authorization: Bearer <token>`. The token is in
the viewer link. Results are `{ "text", "data", "settled" }`, and `screenshot` returns a PNG. With `frames`, the result also has the sheet as `image`, in base64.
Status 400 means the request is wrong, 409 that the app could not do it.

The server listens on 127.0.0.1 only, unless `--host` says otherwise. Anyone with the token
controls the app, so use HTTPS or an SSH tunnel beyond your own machine.

## Tests

```sh
npm run check   # types
npm test        # needs Chromium for the viewer tests, which are skipped without it
```

## How it fits together

| File | Job |
| --- | --- |
| `link/simlink.[ch]` | App side of the link, plain C with no dependencies |
| `src/link.ts`, `src/simulator.ts` | Server side of the link, and the app process |
| `src/actions.ts` | The table of actions that HTTP, MCP and the command line share |
| `src/play.ts` | Plays the `flow.json` scripts of `test-apps/` |
| `src/tree.ts`, `src/framebuffer.ts` | Finding elements; PNG and stream encoding |
| `src/server.ts`, `src/mcp.ts`, `src/cli.ts` | The three ways in |
| `web/` | The viewer page, with no build step |

The viewer gets lossless screen changes, compressed with deflate, over a WebSocket. Scrolled parts are sent as moves, so only new pixels travel. When a connection takes too long to
deliver them, the viewer gets VP8 video of the whole screen while it moves, and the exact screen again once it is still for
0.2 s. That needs `ffmpeg`, and a page opened from the same computer, through a tunnel to it, or over HTTPS, because browsers
decode video only there. Otherwise a slow connection skips frames instead of lagging.

Scrolling the UIKit store app (`06-store-uikit`), middle time between two frames:

| Connection | Lossless only | With video |
| --- | --- | --- |
| Local | 17 ms | not used |
| 10 Mbit/s | 179 ms | 28 ms |
| 3 Mbit/s | 597 ms | 36 ms |

## Not done yet

StoreKit and other simulated services, multi-touch, turning a running device, and input method (IME) and
phone keyboards in the viewer.

## Dependencies

`ws`, `@modelcontextprotocol/sdk` and `zod` (all MIT). For development: `typescript` and
`playwright-core` (Apache-2.0). Cairo (LGPL or MPL) is used by the fake app only.
