import { spawn } from "node:child_process";
import { closeSync, mkdirSync, openSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { setTimeout as sleep } from "node:timers/promises";
import { parseArgs } from "node:util";
import { z } from "zod";
import { actions } from "./actions.ts";
import { explain } from "./crash.ts";
import { devices, forLook } from "./devices.ts";
import { serveMcp } from "./mcp.ts";
import { play } from "./play.ts";
import { serve } from "./server.ts";
import { alive, call, findSession, logFile, saveSession, type Session } from "./session.ts";
import { Simulator } from "./simulator.ts";
import { runTests } from "./uitest.ts";

// ./tapsim at the top of the repository wraps this command and sets the name.
const me = process.env.SIMVIEW_NAME ?? "simview";

const actionList = `Actions, for the running app (${me} help <action> lists its inputs):
${Object.entries(actions).map(([name, a]) => `  ${name.padEnd(16)} ${a.description}`).join("\n")}

Examples:
  ${me} tree
  ${me} tap identifier=add-button
  ${me} type_text identifier=new-item-field value="Milk" submit=true
  ${me} screenshot out=screen.png
  ${me} start_recording
  ${me} stop_recording out=demo.mp4
  ${me} send_push payload='{"aps":{"alert":"Hello"}}'
  ${me} shortcut name="Add Item" values='{"title":"Milk"}'`;

const usage = `Usage:
  ${me} run [options] -- <app> [args]   Run an app and serve its API and viewer
  ${me} run [options]                   Wait for an app started elsewhere, such as in a debugger
  ${me} stop                            Stop the app and its server
  ${me} mcp [options] [-- <app>]        MCP server on stdio, for a running session or a new app
  ${me} play <flow.json> --out <folder> [options] -- <app>
                                          Play a test app's flow.json and save its screenshots and trees
  ${me} uitest [options] -- <tests>     Run a program of UI tests, which starts its app by itself
  ${me} <action> [name=value ...]       Do one thing in the running app

Options:
  --background       Return once the app is on screen, and keep it running until "stop". Again replaces the running one
  --session <name>   Name this session, to run several (default: "default")
  --device <id>      ${Object.keys(devices).join(", ")}
  --out <folder>     Where play saves its results
  --dark             Start in dark mode
  --landscape        With play: start with the device on its side
  --rtl              With play: run the app from right to left, with the script mirrored
  --hinge <degrees>  How far iphone-duo is open: 0 is closed, 120 half open, 180 flat (default). "fold" changes it later
  --ios <version>    Whose look to use: 18 (default), or 27 with Liquid Glass (default for iphone-duo)
  --port <n>         Port for the API and viewer (default: any free one)
  --host <address>   Address to listen on (default: 127.0.0.1)

${actionList}`;

const settings = `Settings stand in for what a phone has and this computer hasn't. Put them before the command that starts the app. The same command with others starts it again with those:
  SIM_CAMERA=allow SIM_PHOTOS=~/pictures ${me} run --background

Questions the app asks its user. Without a setting the question is shown, as on a phone:
  SIM_CAMERA, SIM_MICROPHONE, SIM_NOTIFICATIONS, SIM_CALENDAR, SIM_HEALTH, SIM_ALARMS, SIM_TRACKING   allow or deny
  SIM_CONTACTS, SIM_PHOTOS_ACCESS   allow, deny or limited
  SIM_LOCATION=48.86,2.35           The place, which also allows it. Or deny. set_location moves the device later
  SIM_BIOMETRY=face                 Or touch, none, unenrolled. SIM_AUTHENTICATION=succeed, fail, cancel or fallback

What the app finds:
  SIM_PHOTOS=<folder>               The photo library
  SIM_MUSIC=<folder>                The music library
  SIM_FILES=<folder>                What the file importer shows. Without it, the app's own Documents
  SIM_MICROPHONE=<sound file>       What the microphone hears. SIM_SPEECH="some words" for speech recognition
  SIM_WEATHER=rain:12               The weather, with degrees Celsius
  SIM_MOTION=0,-1,0                 Motion sensors, and which way is down, seen from the phone. tilt changes it while the app runs
  SIM_NFC=<address, words or .ndef file>
  SIM_MIDI="60 64 67"               A keyboard that plays these notes
  SIM_NETWORK=none                  No connection

The device. The text size is an argument of the app, as in Xcode, with XS, S, M, L (usual), XL, XXL, XXXL or AccessibilityM to AccessibilityXXXL:
  ${me} run --background -- -UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXL
  SIM_LOCALE=fr_FR, SIM_LANGUAGES=fr,en
  SIM_ACCESSIBILITY=reduce_motion,increase_contrast   Also reduce_transparency, differentiate_without_color, button_shapes, bold_text, voice_over
set_accessibility changes those and the text size while the app runs. A running app starts again with other ones by restart, which also takes a language and a text size:
  ${me} restart language=ar text_size=A3 settings="SIM_BIOMETRY=none"
  SIM_DATE=+3d                      Or "2027-01-01 09:00": the date when the app starts. restart takes it as date=
  SIM_HARDWARE_KEYBOARD=1           No keyboard on the screen
  SIM_PREDICTIVE_TEXT=0             No row for suggestions above the keys, in UIKit apps
  SIM_ISLAND=1                      Draws the Dynamic Island, as Apple's simulator does in recordings
  SIM_LOW_POWER_MODE=1, SIM_THERMAL_STATE=fair, serious or critical
  SIM_STOREKIT_PURCHASE=cancel, pending or fail   How a purchase ends
  SIM_REVIEW=off                    No rating card when the app asks for a review. iOS always shows it during development

More, and the details: https://github.com/bbauman1/tapsim/blob/main/frameworks/README.md`;

function actionHelp(name: string): string {
  const { properties = {}, required = [] } = z.toJSONSchema(z.object(actions[name]!.input), { io: "input" }) as any;
  const lines = Object.entries<any>(properties).map(([key, field]) => {
    const kind = field.enum?.join(" | ") ?? (field.type === "object" ? "JSON" : field.type);
    const notes = [required.includes(key) ? "required" : "", field.default === undefined || field.default === false ? "" : `default ${field.default}`].filter(Boolean);
    return `  ${`${key}=<${kind}>`.padEnd(28)} ${[field.description, ...notes].filter(Boolean).join(", ")}`;
  });
  if ("frames" in actions[name]!.input) lines.push(`  ${"out=<file>".padEnd(28)} With frames: where to save the sheet, default frames.png`);
  if (name === "sounds") lines.push(`  ${"out=<file>".padEnd(28)} Save the sound here, as a WAV file. Turns save on. Default sound.wav`);
  if (saves[name]) lines.push(`  ${"out=<file>".padEnd(28)} Where to save it, default ${saves[name]}`);
  return [actions[name]!.description, "", `Usage: ${me} ${name}${lines.length ? " [name=value ...]" : ""}`, ...lines].join("\n");
}

/** Actions that return a file, and its usual name. */
const saves: Record<string, string> = { screenshot: "screenshot.png", stop_recording: "recording.mp4" };

async function main(): Promise<void> {
  const argv = process.argv.slice(2);
  const split = argv.indexOf("--");
  const { values: typed, positionals } = parseArgs({
    args: split < 0 ? argv : argv.slice(0, split),
    allowPositionals: true,
    options: {
      session: { type: "string", default: "default" },
      device: { type: "string", default: "iphone-17" },
      dark: { type: "boolean", default: false },
      rtl: { type: "boolean", default: false },
      landscape: { type: "boolean", default: false },
      ios: { type: "string" },
      hinge: { type: "string" },
      port: { type: "string", default: "0" },
      id: { type: "string" }, // which app this is, for commands that change from run to run
      out: { type: "string" },
      host: { type: "string", default: "127.0.0.1" },
      background: { type: "boolean", default: false },
      help: { type: "boolean", short: "h", default: false },
    },
  });
  const options = { ...typed, ios: typed.ios ?? (typed.device === "iphone-duo" ? "27" : "18") };
  if (options.ios !== "18" && options.ios !== "27") throw new Error(`Unknown iOS version ${options.ios}. Choose 18 or 27`);
  const look = { SIM_IOS: options.ios };
  const app = split < 0 ? [] : argv.slice(split + 1);
  const id = options.id ?? app.join(" ");
  const [command, ...rest] = positionals;
  if (options.help || !command || command === "help") {
    const topic = command === "help" ? rest[0] : command;
    if (topic && Object.hasOwn(actions, topic)) console.log(actionHelp(topic));
    else if (topic === "settings") console.log(settings);
    else if (!topic || ["actions", "run", "widgets", "stop", "build", "test", "mcp", "play", "uitest", "setup"].includes(topic)) console.log(topic === "actions" ? actionList : usage);
    else throw new Error(`There is no command ${topic}. "${me} help" lists them`);
    return;
  }

  const sessionOption = options.session === "default" ? "" : ` --session ${options.session}`;
  const current = () => {
    const session = findSession(options.session);
    if (!session) throw new Error(`No app is running in session "${options.session}". Start one with: ${me} run ${me === "simview" ? "-- <app>" : "<app folder> --background"}`);
    return session;
  };

  const forTests = command === "uitest";
  const alreadyRunning = (what = "an app") => new Error(`Session "${options.session}" is already running ${what}. Stop it with "${me} stop${sessionOption}", or use --session <name> to run another beside it`);

  const end = async ({ pid }: Session) => {
    process.kill(pid, "SIGTERM");
    for (let i = 0; i < 100 && alive(pid); i++) await sleep(50);
  };

  const chosenDevice = () => {
    const device = devices[Object.hasOwn(devices, options.device) ? options.device : ""];
    if (!device) throw new Error(`Unknown device ${options.device}. Choose from ${Object.keys(devices).join(", ")}`);
    if (options.hinge !== undefined && (device.hinge === undefined || !(Number(options.hinge) >= 0 && Number(options.hinge) <= 180)))
      throw new Error(device.hinge === undefined ? `Only iphone-duo has a hinge` : `--hinge is an angle from 0 (closed) to 180 (flat)`);
    return forLook(options.hinge === undefined ? device : { ...device, hinge: Number(options.hinge) }, options.ios);
  };

  const start = async (command = app) => {
    const device = chosenDevice();
    if (findSession(options.session)) throw alreadyRunning();
    const sim = new Simulator(command, device, options.dark, look);
    const server = await serve(sim, { host: options.host, port: Number(options.port) });
    const forget = saveSession(options.session, { url: server.url, token: server.token, viewerUrl: server.viewerUrl, pid: process.pid, app: id });
    let stopping: Promise<void> | undefined;
    const stop = () => stopping ??= (async () => {
      forget();
      await sim.close();
      await server.close();
    })();
    for (const signal of ["SIGINT", "SIGTERM", "SIGHUP"] as const) {
      process.once(signal, () => void stop().then(() => process.exit(0)));
    }
    if (command.length || !forTests) await sim.start();
    return { sim, server, stop };
  };

  if (command === "run" && options.background) {
    chosenDevice();
    if (!app.length) throw new Error("Name an app to run in the background");
    const old = findSession(options.session);
    // Running the same app again shows its new version, as in Xcode, also with other arguments.
    if (old && old.app !== id) throw alreadyRunning("another app");
    if (old) await end(old);
    const session = await runInBackground(argv.filter((a, i) => a !== "--background" || (split >= 0 && i > split)), options.session);
    console.log(`Running. Viewer: ${session.viewerUrl}`);
    console.log(`Use it with "${me} tree${sessionOption}", "tap", "screenshot" and so on. End it with "${me} stop${sessionOption}"`);
    return;
  }

  if (command === "stop") {
    await end(current());
    console.log("Stopped");
    return;
  }

  if (command === "run") {
    const { sim, server } = await start();
    console.log(`Viewer: ${server.viewerUrl}`);
    if (!app.length) console.log(`Start the app with: SIMLINK_SOCKET=${sim.socketPath}`);
    sim.on("log", (line) => console.log(line.text));
    return; // the server keeps the process running
  }

  if (forTests) {
    if (!app.length) throw new Error("Usage: simview uitest [options] -- <program of tests>");
    const { sim, server, stop } = await start([]);
    console.log(`Watch the tests: ${server.viewerUrl}`);
    const code = await runTests(sim, app);
    await stop();
    process.exit(code);
  }

  if (command === "play") {
    const [flow] = rest;
    if (!flow || !options.out || !app.length) throw new Error("Usage: simview play <flow.json> --out <folder> -- <app>");
    const failures = await play(flow, options.out, app, chosenDevice(), options.dark, look, options.rtl, options.landscape);
    for (const failure of failures) console.error(failure);
    process.exit(failures.length ? 1 : 0);
  }

  if (command === "mcp") {
    // stdout belongs to the MCP protocol here.
    const own = app.length ? await start() : null;
    await own?.sim.waitUntilRunning().catch((error: Error) => console.error(error.message));
    await serveMcp(current);
    await own?.stop();
    process.exit(0);
  }

  if (!Object.hasOwn(actions, command)) throw new Error(`Unknown command ${command}. "${me} help" lists them. If the README has it, your version is older: run tapsim's install line again`);
  const input: Record<string, unknown> = {};
  for (const pair of rest) {
    const at = pair.indexOf("=");
    if (at < 1) throw new Error(`Write inputs as name=value, not ${pair}`);
    input[pair.slice(0, at)] = pair.slice(at + 1);
  }
  const { out, ...given } = input;
  if (typeof given.gpx === "string") given.gpx = resolve(given.gpx); // the server has a folder of its own
  if (command === "sounds" && out !== undefined) given.save ??= "true";
  const { image, video, audio, json, settled } = await call(current(), command, convert(command, given));
  const media = image ?? video ?? audio;
  if (media) {
    const file = String(out ?? saves[command] ?? (audio ? "sound.wav" : "frames.png"));
    writeFileSync(file, media);
    console.log(file);
    if (json) console.log(json.text);
  } else console.log(json.text ?? JSON.stringify(json.data, null, 2));
  if (!settled) console.error("Note: the app was still moving when this was read. settle_timeout=<ms> sets how long to wait for it.");
}

/** Resolves when the app is on screen. */
async function runInBackground(args: string[], name: string): Promise<Session> {
  mkdirSync(dirname(logFile(name)), { recursive: true, mode: 0o700 });
  const log = openSync(logFile(name), "w", 0o600);
  const child = spawn(process.execPath, [process.argv[1]!, ...args], { detached: true, stdio: ["ignore", log, log] });
  closeSync(log);
  child.unref();
  let ended = false;
  child.once("exit", () => { ended = true; });
  for (const deadline = Date.now() + 60_000; Date.now() < deadline && !ended; await sleep(100)) {
    const session = findSession(name);
    if (session?.pid !== child.pid) continue;
    const { json } = await call(session!, "status", {});
    if (json.data.status === "running") return session!;
    if (json.data.status === "exited") break;
  }
  if (!ended) child.kill("SIGTERM");
  throw new Error(`The app did not start. Its output:\n${explain(readFileSync(logFile(name), "utf8").trim().split("\n")).join("\n")}`);
}

/** Command line values are strings. Turn them into what each input expects. */
function convert(command: string, given: Record<string, unknown>): Record<string, unknown> {
  const shape = actions[command]!.input;
  return Object.fromEntries(Object.entries(given).map(([key, value]) => {
    const type = Object.hasOwn(shape, key) ? shape[key] : undefined;
    if (!type || (type as any).safeParse(value).success) return [key, value];
    try {
      return [key, JSON.parse(value as string)];
    } catch {
      return [key, value]; // the server explains what is wrong
    }
  }));
}

main().catch((error: Error) => {
  console.error(error.message);
  process.exit(1);
});
