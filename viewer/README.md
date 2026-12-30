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
bin/simview start_recording
bin/simview stop_recording out=demo.mp4
bin/simview --help                # every action and option
```

With `run --background` the command returns once the app is on screen, and `simview stop` ends it. `simview help tap` lists
the inputs of `tap`. Recordings need `ffmpeg`. They show touches as dots and cut still periods to one second.

`simview run` without an app waits for one started elsewhere, such as in a debugger.

UIKit apps join by themselves when `uikit/` is built with `-DSIMLINK_DIR=<this folder>/link`.

`render-app/` shows the real renderer in the viewer. Put `simrender.h` and `libsimrender.so`
from the `rendering/` track in `build/simrender/`, run `make build/render-app`, and start it the
same way. Its main loop is the pattern for UIKit to follow.

## Watch from elsewhere

A cloud session takes no connections from outside, so its viewer can't be opened from another computer. A small relay solves that: the simulator sends the picture to it, and your browser gets it there.

```
tapsim share             # prints a link to watch the running app
tapsim share --control   # whoever has the link can also use the app
tapsim unshare           # ends the link, as does tapsim stop
```

It is off until you run `share`. The picture, touches and app output are encrypted between the simulator and the browser. The key is in the link after `#`, which browsers don't send to the relay. Whoever has the whole link can watch, so treat it like a password. Each `share` makes a new link and ends the last one.

Set up the relay once. It runs on Cloudflare's free plan, which allows about 100,000 requests a day. A moving screen takes roughly one per picture, so expect a few hours of motion a day.

1. Make a password with `openssl rand -hex 32` and keep it.
2. [Deploy the relay](https://deploy.workers.cloudflare.com/?url=https://github.com/bbauman1/tapsim/tree/main/viewer/relay) and paste the password as `RELAY_KEY`. Or run `npx wrangler deploy` and `npx wrangler secret put RELAY_KEY` in `viewer/relay`. Cloudflare then shows its address, such as `https://tapsim-live.example.workers.dev`.
3. In your cloud environment's settings, add that address without `https://` to the allowed domains, and set two environment variables: `TAPSIM_RELAY` to the address and `TAPSIM_RELAY_KEY` to the password.
4. Start a new session, run an app with `tapsim run --background`, and then `tapsim share`.

Anyone who can use that environment can read the password. All it allows is passing data through your relay.

To test the relay on your own machine: `WRANGLER=<path to wrangler> node --test test/share.test.ts`.

## Agents over MCP

```json
{ "mcpServers": { "ios-simulator": {
    "command": "/path/to/viewer/bin/simview", "args": ["mcp", "--", "/path/to/app"] } } }
```

Leave out `--` and the app to control one that `simview run` already started. Then a
person can watch in the browser while the agent works. Its touches show up as a dot.

Every action first resolves its target in the accessibility tree, sends real touches,
waits until the app is idle and returns the new tree. If an app stays busy, the result
says it had not settled.

## Playing test scripts

`simview play <flow.json> --out <folder> -- <app>` plays a script from `test-apps/` with real touches. It saves every
`shot` as `<name>-<light|dark>.png` and `.json`, named like the references there. Each scenario starts with an empty home
folder, which `{home}` in the app's command stands for. It exits with 1 if a step failed.

## HTTP

`POST /api/<action>` with a JSON body and `Authorization: Bearer <token>`. The token is in
the viewer link. Results are `{ "text", "data", "settled" }`, and `screenshot` returns a PNG.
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

The viewer gets lossless screen changes, compressed with deflate, over a WebSocket. When a connection takes too long to
deliver them, the viewer gets VP8 video of the whole screen while it moves, and the exact screen again once it is still for
0.2 s. That needs `ffmpeg`, and a page opened from the same computer, through a tunnel to it, or over HTTPS, because browsers
decode video only there. Otherwise a slow connection skips frames instead of lagging.

Scrolling the UIKit store app (`06-store-uikit`), middle time between two frames:

| Connection | Lossless only | With video |
| --- | --- | --- |
| Local | 23 ms | not used |
| 10 Mbit/s | 166 ms | 27 ms |
| 3 Mbit/s | 594 ms | 37 ms |

## Not done yet

StoreKit and other simulated services, multi-touch, rotation, and input method (IME) and
phone keyboards in the viewer.

## Dependencies

`ws`, `@modelcontextprotocol/sdk` and `zod` (all MIT). For development: `typescript` and
`playwright-core` (Apache-2.0). Cairo (LGPL or MPL) is used by the fake app only.
