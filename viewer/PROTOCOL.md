# App link protocol, version 1

How a running app process talks to the viewer server. `link/simlink.h` implements
the app's side in C. Use that library unless there is a reason not to.

The server listens on a Unix stream socket and starts the app with its path in
`SIMLINK_SOCKET`. The app connects to it once.

## Framing

Every message, in both directions:

| Bytes | Meaning |
| --- | --- |
| 4 | JSON length, unsigned little endian |
| 4 | payload length, unsigned little endian |
| … | JSON object in UTF-8, always with a `type` |
| … | payload (only frames have one) |

Positions are screen points from the top left. Frame rectangles are pixels.

## App to server

| `type` | Fields |
| --- | --- |
| `hello` | `protocol` (1), `name`, `bundleId`. Must come first. `landscapePhone` and `landscapePad` (optional) are true if the app only runs sideways on those devices, by its Info.plist. |
| `frame` | `width`, `height` of the whole screen in pixels, and what changed since the last frame: `shift`, `moved` and `rects` (see below). `rect` [x, y, w, h] is around all of it. The payload is the pixels of `rects`, one after the other, as tightly packed, opaque RGBA8. The first frame, and the first after a size change, covers the whole screen. |
| `turn` | `landscape`. The app wants to be on its side, or upright again, for example for a video. The server answers with its own `turn`. |
| `reply` | `id` of the request. `error` (a string) if it failed. `tree` for a tree request. |

Scrolling moves most of the screen without changing it, so a frame says so instead
of sending those pixels again. First, every rectangle in `moved` takes the pixels
that were `shift` rows below it (above it, if `shift` is negative) in the last
frame. Then the new pixels go into `rects`. Without `rects`, the payload is all of
`rect`, which is enough for a simple app. With `packed`, the pixels are in the
short form that `web/pixels.js` reads and `pack_rows` in the C library writes. The C library works all of this out by
itself, on its own thread. Replies sent after a frame arrive after it.

A picture that has no short form, such as a photo or a shader effect, may come through
shared memory. `SIMLINK_FRAMES` names a file for it, which the app opens, gives its size
and maps. The first page has 32-bit words, and pictures go anywhere after it. Such a
`frame` has no payload, but `shared`, where the whole rows of `rect` begin in the file, and
`number`. The server copies them and writes that number to the first word. Until then the
app leaves them alone. While the second word is not 1, a viewer is connected, and the app
should send the short form.

Copying whole pictures costs time that drawing needs, and mostly nobody looks at them. So while the lowest
bit of the third word is set, too, the app leaves each picture where it is and sends a `frame` with `left`: true,
its `number`, no payload, and in `rect` the whole rows that are new. The server reads the picture only for a
screenshot or a viewer. For that, the fourth word has the bytes that each of the three places takes, and three words
for each place follow: the number of its picture, which is 0 while the app draws there, its width and its height.
If the number has changed after reading, the picture was not complete, and the server takes the newest again.

The second bit of the third word asks for each picture at half the size, too, as a recording needs it: averages of
2 x 2 pixels, `width` / 4 * 2 of them in a row (video needs even sizes). `half` says where it begins. The
server writes the picture's `number` to the first word when it has read it, and until then the app leaves it alone.
Once the second word is no longer 1, the next frame has the whole screen in the short form.

## Sound

An app that plays sound opens the Unix socket named in `SIMLINK_SOUND` and only writes to it. That is a stream of
blocks, each with a head of 16 bytes and all numbers little endian:

| Bytes | Meaning |
| --- | --- |
| 8 | when it is heard, in ns on Linux's monotonic clock |
| 4 | the length of what follows the head |
| 4 | 0 for samples, 1 for a name |
| … | samples: 48,000 a second, left and right in turn, as signed 16-bit numbers. Or the name of a file that starts to play, in UTF-8 |

Blocks that follow each other have times that do, too. Silence isn't sent. The library in
`../frameworks/Sources/SimSound` does all of this: it mixes what the app plays and never waits for the server.

## Server to app

A message with an `id` needs exactly one `reply`. One without needs none. Answer
an unknown `type` that has an `id` with an error, so new requests can be added.

| `type` | Reply? | Fields |
| --- | --- | --- |
| `configure` | no | `width`, `height` (points), `scale`, `safeTop`, `safeBottom`, `safeLeft`, `safeRight`, `dark`. Width and height are already swapped for an app that only runs sideways. A folding iPhone also has `hinge`, its angle in degrees from 0 (closed) to 180 (flat). Follows `hello`; draw nothing before it. |
| `touch` | no | `phase` (`began`, `moved`, `ended`, `cancelled`), `touchId`, `x`, `y`, `time` in ms |
| `text` | yes | `text` to insert. Error if nothing has keyboard focus. |
| `key` | yes | `key`: `return`, `delete`, `tab`, `escape`, `up`, `down`, `left`, `right`. Also `background` and `foreground`, when someone leaves the app or comes back, and `shake`. |
| `tree` | yes | none |
| `idle` | yes | none |
| `appearance` | yes | `dark` |
| `turn` | yes | `width`, `height`, `scale` and the safe areas of the turned device, and `byApp` if the app asked. On an iPad `screenWidth` and `screenHeight` come too when the app gets only part of the screen; `width` and `height` are then the window's. It also comes when a folding iPhone opens or closes, with `hinge`, and then the size can be the same as before. The app lays itself out for that size and replies, or replies with an error if it does not turn that way. Frames after the reply have the new size. |
| `accessibility` | yes | `settings`: the name of a text size such as `UICTContentSizeCategoryXL`, a space, and all accessibility settings that are on, with commas. No name leaves the text size as it is. |
| `location` | yes | `latitude` and `longitude`, with `speed` (meters a second) and `course` (degrees) if known. `heading` turns the compass, also without a place. |
| `route` | yes | `points`: `latitude,longitude` for each, with spaces between, and `speed`. Without a speed each point has a third number, its time in seconds. The app replies at once and then moves by itself. |
| `busy` | yes | none. The reply's `result` says what the app waits for although nothing moves, such as `a map is still loading`, or is empty. |
| `push` | yes | `payload`: the APNs payload object |
| `notifications` | yes | `request`: `{}` to list them, `{"deliver": id}` to show a waiting one now, or `{"open": id, "action", "text"}` to answer one that was shown. The reply's `result` has `waiting` and `shown`, or an `error`. |
| `openURL` | yes | `url` |
| `sound` | yes | `event`: `call_start`, `call_end`, `headphones_in` or `headphones_out`. A call stops the app's sound until it ends. |
| `nowPlaying` | yes | `request`: `{}`, or `{"command", "value"}` for a press on the lock screen. The reply's `result` is what the app tells the lock screen about its sound, with `commands`, the buttons it listens to, or an `error`. |
| `shortcuts` | yes | none. The reply's `result` is `{"shortcuts": [...], "intents": [...]}`: what the app offers through AppIntents. |
| `shortcut` | yes | `request`: `{"name", "values"}`. The reply's `result` has the `dialog` and `value` of the intent, or an `error`. It comes when the intent is done, so other replies can come first. |

### Rules that keep agents reliable

- **Idle.** Reply to `idle` when all earlier input is handled, no finite animation
  or scroll is running, the main queue is empty, and the frame showing the result
  has been sent. A screenshot taken after the reply must show the final state. The
  server stops waiting after a few seconds, so an endless spinner is not an error.
- **Touch time.** Work out velocity from `time`, not from when the message arrives.
  Scripted gestures use evenly spaced times, so a swipe scrolls equally far on a
  slow machine. All touches share one clock that never goes back. Its zero is arbitrary.
- **Order.** Handle messages in the order they arrive.

## Accessibility tree

The format all tracks share. The root is the application; `frame` is always in
screen points, never relative to the parent.

```json
{
  "role": "application", "label": "Groceries", "identifier": "", "value": "",
  "frame": [0, 0, 402, 874],
  "children": [
    { "role": "button", "label": "Add", "identifier": "add-button", "value": "",
      "frame": [326, 120, 60, 44], "children": [] }
  ]
}
```

Roles follow `test-apps/README.md`, such as `staticText`, `heading`, `button`, `textField` and
`checkBox`. Scrolling containers are `scrollView`.

`role` and `frame` are required, the rest may be left out. Extra fields pass
through untouched. The server reads four of them: `valueText` is
what people see where `value` is something else, such as "December" for row 11 of a wheel, `enabled: false` makes an
element refuse taps, `activationPoint` [x, y] says where to tap when that is
not the middle, and `covered: true` says that it and its children are behind an
alert, a sheet or a menu, where nothing can be tapped until that is closed.

Apps can also say more about an element. SwiftUI apps send it: `hint` is what activating it does, and `actions` are the names
of what an assistive app can do with it beyond a tap, such as `increment` or "Archive".

### For UI tests

An app that a UI test starts finds `SIM_TEST_TREE=1` in its environment. Its elements then have more fields, all of them optional:

| Field | Meaning |
| --- | --- |
| `type` | The element's `XCUIElement.ElementType` by name, such as `navigationBar`, `cell`, `alert` or `key`, where `role` does not say it |
| `selected`, `focused` | `true` for a chosen tab, segment or row, and for the field with the keyboard |
| `placeholder` | What an empty text field shows |
| `hittable` | `false` if a finger on it would touch something else |
| `system` | `true` for a question that iOS asks, not the app, such as one for a permission |

Frames are multiples of 1/1024 point, so that the edges of neighbours compare as equal. There are more elements too: bars, rows and the keyboard hold what is inside them, and a button holds its text. Without that
variable the tree stays short, because agents read it.
