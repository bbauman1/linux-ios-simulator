import { unpackRows } from "./pixels.js";

const $ = (id) => document.getElementById(id);
const token = new URLSearchParams(location.hash.slice(1)).get("token");
const canvas = $("canvas");
const context = canvas.getContext("2d", { alpha: false });
context.imageSmoothingEnabled = false;
const screen = $("screen");

let socket = null;
let state = null;
let tree = null;
let selected = null; // path of child indexes, which survives a refresh
let inspecting = false;

// ---- Server ----

function notice(text, forMs = 5000) {
  $("notice").textContent = text;
  $("notice").hidden = false;
  clearTimeout(notice.timer);
  if (forMs) notice.timer = setTimeout(() => { $("notice").hidden = true; }, forMs);
}

async function act(name, input = {}) {
  const response = await fetch(`api/${name}`, {
    method: "POST",
    headers: { authorization: `Bearer ${token}`, "content-type": "application/json" },
    body: JSON.stringify(input),
  });
  if (!response.ok) throw new Error((await response.json()).error);
  return response;
}

const attempt = (name, input) => act(name, input).catch((error) => notice(error.message));

function send(message) {
  if (socket?.readyState === WebSocket.OPEN) socket.send(JSON.stringify(message));
}

function connect(delay = 500) {
  const url = new URL("live", location.href);
  url.protocol = url.protocol === "https:" ? "wss:" : "ws:";
  url.search = new URLSearchParams({ token });
  url.hash = "";
  const current = socket = new WebSocket(url);
  current.binaryType = "arraybuffer";
  let drawing = Promise.resolve();
  current.onopen = () => {
    delay = 500;
    $("notice").hidden = true;
    $("logs").replaceChildren();
    // Browsers only decode video for pages from this computer or over HTTPS.
    globalThis.VideoDecoder?.isConfigSupported(videoConfig).then(({ supported }) => {
      if (supported && current === socket) send({ type: "canPlayVideo" });
    }, () => {});
  };
  current.onmessage = ({ data }) => {
    if (typeof data !== "string") {
      if (isSound(data)) return playSound(data);
      behind++;
      const came = performance.now();
      drawing = drawing.then(async () => {
        behind--;
        const draw = await readFrame(data).finally(() => {
          if (current === socket) send({ type: "ack", took: performance.now() - came });
        });
        await ownRefresh();
        draw();
        refreshTreeSoon();
      }).catch(console.error);
      return;
    }
    const message = JSON.parse(data);
    if (message.type === "state") showState(message.state);
    else if (message.type === "log") addLogs(message.lines);
    else if (message.type === "agentTouch") showAgentTouch(message);
  };
  current.onclose = () => {
    setStatus("Not connected", true);
    notice("Lost the connection to the simulator. Trying again. If it was restarted, open the new link it printed.", 0);
    setTimeout(() => connect(Math.min(delay * 2, 10000)), delay);
  };
}

// ---- Screen ----

// A slow connection gets video while the screen moves, and the exact screen once it is still.
const videoConfig = { codec: "vp8", optimizeForLatency: true };
let decoder = null;
let decoded = null;

/** The server sends the next frame of video only after this one is drawn, so one is waited for at a time. */
function decodeVideo(data, key) {
  return new Promise((resolve, reject) => {
    decoded = { resolve, reject };
    if (key) {
      if (decoder && decoder.state !== "closed") decoder.close();
      decoder = new VideoDecoder({ output: (frame) => decoded.resolve(frame), error: (error) => decoded.reject(error) });
      decoder.configure(videoConfig);
    }
    decoder.decode(new EncodedVideoChunk({ type: key ? "key" : "delta", timestamp: performance.now() * 1000, data }));
  });
}

/** Frames that have arrived and that nothing has looked at yet. */
let behind = 0;
/** Whether the browser has shown the last frame. */
let shown = true;

/**
 * Frames come a little unevenly, and of two between two refreshes of the browser's window only one would be seen.
 * So the second waits for the next refresh, unless others wait behind it already.
 */
async function ownRefresh() {
  if (!shown && !behind) await nextRefresh();
  shown = false;
  void nextRefresh().then(() => { shown = true; });
}

/** Browsers stop refreshing a window that nobody sees, so this doesn't wait for long. */
const nextRefresh = () => new Promise((resolve) => {
  const late = setTimeout(resolve, 50);
  requestAnimationFrame(() => { clearTimeout(late); resolve(); });
});

/** What a binary message says about itself, and where the rest of it begins. */
function readHead(buffer) {
  const length = new DataView(buffer).getUint32(0, true);
  return [JSON.parse(new TextDecoder().decode(new Uint8Array(buffer, 4, length))), 4 + length];
}

/** Unpacks a frame, and gives what draws it. */
async function readFrame(buffer) {
  let [{ kind, key, width, height, steps }, offset] = readHead(buffer);
  if (kind === "video") {
    const frame = await decodeVideo(new Uint8Array(buffer, offset), key);
    return () => {
      context.drawImage(frame, 0, 0, canvas.width, canvas.height);
      frame.close();
    };
  }
  const unpack = (bytes) => {
    const packed = new Blob([new Uint8Array(buffer, offset, bytes)]);
    offset += bytes;
    return new Response(packed.stream().pipeThrough(new DecompressionStream("deflate-raw"))).arrayBuffer();
  };
  const pixels = await Promise.all(steps.map(async ({ parts }) => {
    const raw = await Promise.all(parts.map(unpack));
    return raw.length === 1 ? raw[0] : new Blob(raw).arrayBuffer();
  }));
  return () => {
    if (canvas.width !== width || canvas.height !== height) {
      canvas.width = width;
      canvas.height = height;
      context.imageSmoothingEnabled = false; // a new size resets it
    }
    steps.forEach(({ shift, moved, rects, packed }, i) => {
      // Scrolled parts are on the canvas already, some rows away.
      for (const [x, y, w, h] of moved) context.drawImage(canvas, x, y + shift, w, h, x, y, w, h);
      let at = 0;
      if (packed) {
        const words = new Uint32Array(pixels[i]);
        for (const [x, y, w, h] of rects) {
          const image = new ImageData(w, h);
          at = unpackRows(words, at, new Uint32Array(image.data.buffer), 0, w, w, h);
          context.putImageData(image, x, y);
        }
        return;
      }
      for (const [x, y, w, h] of rects) {
        context.putImageData(new ImageData(new Uint8ClampedArray(pixels[i], at, w * h * 4), w, h), x, y);
        at += w * h * 4;
      }
    });
  };
}

// ---- Sound ----

/** In seconds. Sound waits this long, so that a block that comes a little late still fits. */
const SOUND_DELAY = 0.08;
let audio = null;
let volume = null;
let soundOffset = null; // from the app's clock to the page's
let soundEnd = 0;
let muted = localStorage.getItem("muted") === "true";

/** Browsers only allow sound after the first click on a page. */
const blocked = () => audio !== null && audio.state !== "running";
function showMuted() {
  $("mute").textContent = muted || blocked() ? "Unmute" : "Mute";
}
function setMuted(next) {
  muted = next;
  localStorage.setItem("muted", muted);
  if (volume) volume.gain.value = muted ? 0 : 1;
  showMuted();
}
$("mute").addEventListener("click", () => {
  setMuted(!muted && !blocked());
  audio?.resume();
});
showMuted();

// Sound goes on while pictures are being drawn, so these messages don't wait for them.
const isSound = (buffer) => readHead(buffer)[0].kind === "sound";

function playSound(buffer) {
  const [{ time, rate }, start] = readHead(buffer);
  if (!audio) {
    audio = new AudioContext({ sampleRate: rate, latencyHint: "interactive" });
    volume = audio.createGain();
    volume.connect(audio.destination);
    volume.gain.value = muted ? 0 : 1;
    audio.onstatechange = showMuted;
    showMuted();
  }
  if (blocked()) {
    audio.resume();
    if (!muted && !navigator.userActivation?.hasBeenActive) notice("This app plays sound. Click anywhere to hear it.");
    soundOffset = null;
    return;
  }
  const samples = new Int16Array(buffer.slice(start));
  const block = audio.createBuffer(2, samples.length / 2, rate);
  for (const channel of [0, 1]) {
    const to = block.getChannelData(channel);
    for (let i = 0; i < to.length; i++) to[i] = samples[i * 2 + channel] / 32768;
  }
  const now = audio.currentTime;
  let at = time / 1000 + soundOffset;
  if (soundOffset === null || at < now || at > now + 0.5) {
    soundOffset = now + SOUND_DELAY - time / 1000;
    at = now + SOUND_DELAY;
  }
  // Blocks that follow each other are joined exactly.
  if (Math.abs(at - soundEnd) < 0.002) at = soundEnd;
  const source = audio.createBufferSource();
  source.buffer = block;
  source.connect(volume);
  source.start(at);
  soundEnd = at + block.duration;
}
for (const name of ["pointerdown", "keydown"]) document.addEventListener(name, (event) => { if (event.target !== $("mute")) audio?.resume(); }, true);

function setStatus(text, bad = false) {
  $("status").textContent = text;
  $("status").classList.toggle("bad", bad);
}

function showState(next) {
  state = next;
  const { device, app, status, exit, dark, away, recording } = state;
  $("app-name").textContent = app?.name ?? "Simulator";
  document.title = app?.name ?? "Simulator";
  $("device-name").textContent = `${device.name}, ${device.width} × ${device.height}`;
  setStatus({ running: "Running", starting: "Starting", stopped: "Stopped", exited: "Stopped" }[status], status === "exited");
  $("appearance").textContent = dark ? "Light mode" : "Dark mode";
  $("record").textContent = recording ? "Stop recording" : "Record";
  $("record").classList.toggle("recording", recording);
  $("record").disabled = status !== "running" && !recording;
  $("device").style.setProperty("--w", device.width);
  $("device").style.setProperty("--h", device.height);
  $("device").style.setProperty("--corner", device.cornerRadius);
  $("away").hidden = !away || status !== "running";
  $("home").disabled = away || status !== "running";
  $("stopped").hidden = status !== "exited";
  $("stop-reason").textContent = exit ? `It ${exit}. See the output for details.` : "";
  for (const id of ["inspect", "appearance", "rotate", "simulate", "screenshot"]) $(id).disabled = status !== "running";
  if (status === "running") refreshTreeSoon();
  else showTree(null);
}

function toPoints(event) {
  const box = screen.getBoundingClientRect();
  return {
    x: Math.min(Math.max((event.clientX - box.left) / box.width, 0), 0.9999) * state.device.width,
    y: Math.min(Math.max((event.clientY - box.top) / box.height, 0), 0.9999) * state.device.height,
  };
}

const touching = new Set();
function touch(phase, event) {
  send({ type: "touch", phase, touchId: event.pointerId, ...toPoints(event) });
}

screen.addEventListener("pointerdown", (event) => {
  if (event.button !== 0 || state?.status !== "running" || state.away) return;
  if (inspecting) {
    select(elementAt(toPoints(event)));
    return;
  }
  endWheel();
  screen.setPointerCapture(event.pointerId);
  touching.add(event.pointerId);
  touch("began", event);
});
screen.addEventListener("pointermove", (event) => {
  if (touching.has(event.pointerId)) touch("moved", event);
  else if (inspecting && tree) hover(elementAt(toPoints(event)));
});
for (const [name, phase] of [["pointerup", "ended"], ["pointercancel", "cancelled"]]) {
  screen.addEventListener(name, (event) => {
    if (touching.delete(event.pointerId)) touch(phase, event);
  });
}
screen.addEventListener("pointerleave", () => hover(null));

// iOS has no wheel, so scrolling becomes a finger that drags and then rests,
// which adds no momentum on top of the trackpad's own.
const WHEEL_TOUCH = 999;
let wheel = null;
function endWheel() {
  if (!wheel) return;
  clearTimeout(wheel.timer);
  send({ type: "touch", phase: "ended", touchId: WHEEL_TOUCH, x: wheel.x, y: wheel.y });
  wheel = null;
}
screen.addEventListener("wheel", (event) => {
  event.preventDefault();
  if (inspecting || touching.size || state?.status !== "running" || state.away) return;
  const { width, height } = state.device;
  const unit = event.deltaMode === 1 ? 16 : 1;
  const outside = (x, y) => x < 0 || y < 0 || x >= width || y >= height;
  if (wheel && outside(wheel.x - event.deltaX * unit, wheel.y - event.deltaY * unit)) endWheel();
  if (!wheel) {
    wheel = toPoints(event);
    send({ type: "touch", phase: "began", touchId: WHEEL_TOUCH, x: wheel.x, y: wheel.y });
  }
  wheel.x = Math.min(Math.max(wheel.x - event.deltaX * unit, 0), width - 1);
  wheel.y = Math.min(Math.max(wheel.y - event.deltaY * unit, 0), height - 1);
  send({ type: "touch", phase: "moved", touchId: WHEEL_TOUCH, x: wheel.x, y: wheel.y });
  clearTimeout(wheel.timer);
  wheel.timer = setTimeout(endWheel, 120);
}, { passive: false });

const keys = {
  Enter: "return", Backspace: "delete", Tab: "tab", Escape: "escape",
  ArrowUp: "up", ArrowDown: "down", ArrowLeft: "left", ArrowRight: "right",
};
screen.addEventListener("keydown", (event) => {
  if (event.target !== screen || event.ctrlKey || event.metaKey || event.isComposing) return;
  if (event.key === "Tab" && event.shiftKey) return; // keep a way out for keyboard users
  if (keys[event.key]) send({ type: "key", key: keys[event.key] });
  else if ([...event.key].length === 1) send({ type: "text", text: event.key });
  else return;
  event.preventDefault();
});
document.addEventListener("paste", (event) => {
  if (document.activeElement !== screen) return;
  const text = event.clipboardData.getData("text/plain");
  if (text) send({ type: "text", text });
});

function place(box, [x, y, w, h]) {
  const { width, height } = state.device;
  box.style.left = `${x / width * 100}%`;
  box.style.top = `${y / height * 100}%`;
  if (w === undefined) return;
  box.style.width = `${w / width * 100}%`;
  box.style.height = `${h / height * 100}%`;
}

const agentFingers = [document.querySelector(".finger")];
function showAgentTouch({ phase, touchId, x, y }) {
  // A pinch has a second finger.
  const first = agentFingers[0];
  const finger = agentFingers[touchId] ??= first.parentElement.appendChild(first.cloneNode());
  clearTimeout(finger.timer);
  place(finger, [x, y]);
  finger.hidden = false;
  if (phase === "ended" || phase === "cancelled") finger.timer = setTimeout(() => { finger.hidden = true; }, 350);
}

// ---- Elements ----

let treeTimer = null;
let treeBusy = false;
function refreshTreeSoon() {
  // Wait for a pause in drawing, but not for ever if something keeps moving.
  treeTimer ??= setTimeout(async () => {
    treeTimer = null;
    if (treeBusy) return refreshTreeSoon();
    if (state?.status !== "running" || document.hidden) return;
    treeBusy = true;
    try {
      const { data } = await (await act("tree", { settle_timeout: 500 })).json();
      if (state?.status === "running") showTree(data);
    } catch {
      // The app stopped in between. The state message covers it.
    } finally {
      treeBusy = false;
    }
  }, 200);
}
document.addEventListener("visibilitychange", refreshTreeSoon);

function showTree(next) {
  if (next && tree && JSON.stringify(next) === JSON.stringify(tree)) return;
  tree = next;
  const rows = [];
  const visit = (element, depth, path) => {
    const row = document.createElement("button");
    row.setAttribute("role", "treeitem");
    row.setAttribute("aria-level", depth + 1);
    row.style.setProperty("--depth", depth);
    row.dataset.path = path;
    const part = (className, text) => {
      const span = document.createElement("span");
      span.className = className;
      span.textContent = text;
      row.append(span);
    };
    part("role", element.role);
    if (element.label) part("label", ` ${element.label}`);
    if (element.identifier) part("id", ` #${element.identifier}`);
    rows.push(row);
    element.children.forEach((child, i) => visit(child, depth + 1, path ? `${path}.${i}` : `${i}`));
  };
  if (tree) visit(tree, 0, "");
  $("tree").replaceChildren(...rows);
  if (selected !== null && !elementFor(selected)) selected = null;
  showSelection();
}

function elementFor(path) {
  if (!tree) return null;
  return path === "" ? tree : path.split(".").reduce((e, i) => e?.children[i], tree) ?? null;
}

/** The path of the last drawn, and so topmost, deepest element at a point. */
function elementAt({ x, y }) {
  const inside = ([left, top, w, h]) => x >= left && y >= top && x < left + w && y < top + h;
  const find = (element, path) => {
    // A scroll view hides what is outside it. Other parents may not.
    if (element.role === "scrollView" && !inside(element.frame)) return null;
    for (let i = element.children.length - 1; i >= 0; i--) {
      const found = find(element.children[i], path ? `${path}.${i}` : `${i}`);
      if (found !== null) return found;
    }
    return inside(element.frame) ? path : null;
  };
  return tree && find(tree, "");
}

let hovered = null;
function hover(path) {
  if (path === hovered) return;
  hovered = path;
  showSelection();
}

function select(path) {
  selected = path;
  showSelection();
  $("tree").querySelector('[aria-selected="true"]')?.scrollIntoView({ block: "nearest" });
}

function showSelection() {
  for (const row of $("tree").children) {
    row.setAttribute("aria-selected", row.dataset.path === selected);
    row.classList.toggle("hovered", row.dataset.path === hovered);
  }
  const shown = hovered ?? selected;
  const element = shown === null ? null : elementFor(shown);
  $("highlight").hidden = !element;
  if (element) place($("highlight"), element.frame);
  const picked = selected === null ? null : elementFor(selected);
  $("details").replaceChildren(...(picked ? ["role", "label", "identifier", "value", "frame"] : []).flatMap((key) => {
    const term = document.createElement("dt");
    const value = document.createElement("dd");
    term.textContent = key;
    value.textContent = key === "frame" ? picked.frame.map((n) => Math.round(n * 10) / 10).join(", ") : picked[key] || "none";
    return [term, value];
  }));
}

$("tree").addEventListener("click", (event) => {
  const row = event.target.closest("button");
  if (row) select(row.dataset.path === selected ? null : row.dataset.path);
});
$("tree").addEventListener("pointerover", (event) => hover(event.target.closest("button")?.dataset.path ?? null));
$("tree").addEventListener("pointerleave", () => hover(null));

// ---- Output ----

function addLogs(lines) {
  const logs = $("logs");
  const atEnd = logs.scrollHeight - logs.scrollTop - logs.clientHeight < 30;
  logs.append(...lines.map(({ stream, text }) => {
    const line = document.createElement("div");
    line.className = stream;
    line.textContent = text || " ";
    return line;
  }));
  while (logs.childElementCount > 2000) logs.firstChild.remove();
  if (atEnd) logs.scrollTop = logs.scrollHeight;
}
$("clear-logs").addEventListener("click", () => $("logs").replaceChildren());

// ---- Tools ----

$("inspect").addEventListener("click", () => {
  inspecting = !inspecting;
  $("inspect").setAttribute("aria-pressed", inspecting);
  screen.classList.toggle("inspecting", inspecting);
  if (!inspecting) select(null);
});
$("appearance").addEventListener("click", () => attempt("set_appearance", { style: state.dark ? "light" : "dark" }));
$("home").addEventListener("click", () => attempt("background"));
$("return").addEventListener("click", () => attempt("foreground"));
$("rotate").addEventListener("click", () => {
  const { width, height } = state.device.screen ?? state.device;
  attempt("rotate", { orientation: width > height ? "portrait" : "landscape" });
});
$("simulate").addEventListener("click", () => {
  const panel = $("simulate-panel");
  panel.hidden = !panel.hidden;
  $("simulate").setAttribute("aria-expanded", !panel.hidden);
});
$("simulate-panel").addEventListener("submit", (event) => {
  event.preventDefault();
  const form = event.target;
  const fields = Object.fromEntries(new FormData(form));
  attempt(form.dataset.action, {
    send_push: () => ({ payload: { aps: { alert: { body: fields.body } } } }),
    set_location: () => ({ latitude: Number(fields.latitude), longitude: Number(fields.longitude) }),
    open_url: () => ({ url: fields.url }),
  }[form.dataset.action]());
});
async function download(name, input, extension) {
  try {
    const blob = await (await act(name, input)).blob();
    const link = document.createElement("a");
    link.href = URL.createObjectURL(blob);
    link.download = `${state.app?.name ?? "app"}.${extension}`;
    link.click();
    setTimeout(() => URL.revokeObjectURL(link.href), 10000);
  } catch (error) {
    notice(error.message);
  }
}
$("screenshot").addEventListener("click", () => download("screenshot", { full_resolution: true }, "png"));
$("record").addEventListener("click", () => {
  if (state.recording) download("stop_recording", {}, "mp4");
  else attempt("start_recording");
});
for (const id of ["restart", "restart-stopped"]) $(id).addEventListener("click", () => attempt("restart"));

if (token) connect();
else {
  setStatus("Not connected", true);
  notice('This link has no access token. Open the full link that "simview run" printed.', 0);
}
