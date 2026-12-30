import { spawn } from "node:child_process";
import { closeSync, mkdirSync, openSync, readFileSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";
import { setTimeout as sleep } from "node:timers/promises";
import { parseArgs } from "node:util";
import { z } from "zod";
import { actions } from "./actions.ts";
import { devices } from "./devices.ts";
import { serveMcp } from "./mcp.ts";
import { play } from "./play.ts";
import { serve } from "./server.ts";
import { alive, call, findSession, logFile, saveSession, type Session } from "./session.ts";
import { Simulator } from "./simulator.ts";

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
  ${me} send_push payload='{"aps":{"alert":"Hello"}}'`;

const usage = `Usage:
  simview run [options] -- <app> [args]   Run an app and serve its API and viewer
  simview run [options]                   Wait for an app started elsewhere, such as in a debugger
  simview stop                            Stop the app and its server
  simview share [--control]               A link to watch the app from another computer. See "Watch from elsewhere" in viewer/README.md
  simview unshare                         End that link. It also ends when the app is stopped
  simview mcp [options] [-- <app>]        MCP server on stdio, for a running session or a new app
  simview play <flow.json> --out <folder> [options] -- <app>
                                          Play a test app's flow.json and save its screenshots and trees
  simview <action> [name=value ...]       Do one thing in the running app

Options:
  --background       Return once the app is on screen, and keep it running until "stop"
  --session <name>   Name this session, to run several (default: "default")
  --device <id>      ${Object.keys(devices).join(", ")}
  --out <folder>     Where play saves its results
  --control          With share: whoever has the link can also use the app, not only watch
  --dark             Start in dark mode
  --ios <version>    Whose look to use: 18 (default), or 27 with Liquid Glass
  --port <n>         Port for the API and viewer (default: any free one)
  --host <address>   Address to listen on (default: 127.0.0.1)

${actionList}`;

function actionHelp(name: string): string {
  const { properties = {}, required = [] } = z.toJSONSchema(z.object(actions[name]!.input), { io: "input" }) as any;
  const lines = Object.entries<any>(properties).map(([key, field]) => {
    const kind = field.enum?.join(" | ") ?? (field.type === "object" ? "JSON" : field.type);
    const notes = [required.includes(key) ? "required" : "", field.default === undefined ? "" : `default ${field.default}`].filter(Boolean);
    return `  ${`${key}=<${kind}>`.padEnd(28)} ${[field.description, ...notes].filter(Boolean).join(", ")}`;
  });
  if (saves[name]) lines.push(`  ${"out=<file>".padEnd(28)} Where to save it, default ${saves[name]}`);
  return [actions[name]!.description, "", `Usage: ${me} ${name}${lines.length ? " [name=value ...]" : ""}`, ...lines].join("\n");
}

/** Actions that return a file, and its usual name. */
const saves: Record<string, string> = { screenshot: "screenshot.png", stop_recording: "recording.mp4" };

async function main(): Promise<void> {
  const argv = process.argv.slice(2);
  const split = argv.indexOf("--");
  const { values: options, positionals } = parseArgs({
    args: split < 0 ? argv : argv.slice(0, split),
    allowPositionals: true,
    options: {
      session: { type: "string", default: "default" },
      device: { type: "string", default: "iphone-17" },
      dark: { type: "boolean", default: false },
      ios: { type: "string", default: "18" },
      port: { type: "string", default: "0" },
      out: { type: "string" },
      host: { type: "string", default: "127.0.0.1" },
      control: { type: "boolean", default: false },
      background: { type: "boolean", default: false },
      help: { type: "boolean", short: "h", default: false },
    },
  });
  if (options.ios !== "18" && options.ios !== "27") throw new Error(`Unknown iOS version ${options.ios}. Choose 18 or 27`);
  const look = { SIM_IOS: options.ios };
  const app = split < 0 ? [] : argv.slice(split + 1);
  const [command, ...rest] = positionals;
  if (options.help || !command || command === "help") {
    const topic = command === "help" ? rest[0] : command;
    if (topic && Object.hasOwn(actions, topic)) console.log(actionHelp(topic));
    else console.log(topic === "actions" ? actionList : usage);
    return;
  }

  const sessionOption = options.session === "default" ? "" : ` --session ${options.session}`;
  const current = () => {
    const session = findSession(options.session);
    if (!session) throw new Error(`No app is running in session "${options.session}". Start one with: ${me} run ${me === "simview" ? "-- <app>" : "<app folder> --background"}`);
    return session;
  };

  const alreadyRunning = () => new Error(`Session "${options.session}" is already running an app. Stop it with "${me} stop${sessionOption}", or use --session <name> to run another beside it`);

  const chosenDevice = () => {
    const device = Object.hasOwn(devices, options.device) ? devices[options.device] : undefined;
    if (!device) throw new Error(`Unknown device ${options.device}. Choose from ${Object.keys(devices).join(", ")}`);
    return device;
  };

  const start = async () => {
    const device = chosenDevice();
    if (findSession(options.session)) throw alreadyRunning();
    const sim = new Simulator(app, device, options.dark, look);
    const server = await serve(sim, { host: options.host, port: Number(options.port) });
    const forget = saveSession(options.session, { url: server.url, token: server.token, viewerUrl: server.viewerUrl, pid: process.pid });
    let stopping: Promise<void> | undefined;
    const stop = () => stopping ??= (async () => {
      forget();
      await sim.close();
      await server.close();
    })();
    for (const signal of ["SIGINT", "SIGTERM", "SIGHUP"] as const) {
      process.once(signal, () => void stop().then(() => process.exit(0)));
    }
    await sim.start();
    return { sim, server, stop };
  };

  if (command === "run" && options.background) {
    chosenDevice();
    if (!app.length) throw new Error("Name an app to run in the background");
    if (findSession(options.session)) throw alreadyRunning();
    const session = await runInBackground(argv.filter((a, i) => a !== "--background" || (split >= 0 && i > split)), options.session);
    console.log(`Running. Viewer: ${session.viewerUrl}`);
    console.log(`Use it with "${me} tree${sessionOption}", "tap", "screenshot" and so on. End it with "${me} stop${sessionOption}"`);
    return;
  }

  if (command === "stop") {
    const { pid } = current();
    process.kill(pid, "SIGTERM");
    for (let i = 0; i < 100 && alive(pid); i++) await sleep(50);
    console.log("Stopped");
    return;
  }

  if (command === "share" || command === "unshare") {
    const session = current(), relay = process.env.TAPSIM_RELAY;
    if (command === "share" && !relay) throw new Error(`Watching from another computer goes through a small relay that you set up once.
Its address belongs in the environment variable TAPSIM_RELAY, and its key in TAPSIM_RELAY_KEY.
The steps: https://github.com/bbauman1/tapsim/blob/main/viewer/README.md#watch-from-elsewhere
Without one, use "${me} screenshot" and "${me} start_recording".`);
    const response = await fetch(`${session.url}/${command}`, {
      method: "POST",
      headers: { authorization: `Bearer ${session.token}` },
      body: JSON.stringify({ relay, key: process.env.TAPSIM_RELAY_KEY, control: options.control }),
    });
    const answer = await response.json() as { error?: string; url?: string; stopped?: boolean };
    if (!response.ok) throw new Error(answer.error);
    if (command === "unshare") console.log(answer.stopped ? "The link no longer works" : "There was no link");
    else console.log(`${answer.url}\n${options.control ? "Whoever has this link can see and use the app" : "Whoever has this link can see the app and its output, but not use it"}, until "${me} unshare" or "${me} stop".`);
    return;
  }

  if (command === "run") {
    const { sim, server } = await start();
    console.log(`Viewer: ${server.viewerUrl}`);
    if (!app.length) console.log(`Start the app with: SIMLINK_SOCKET=${sim.socketPath}`);
    sim.on("log", (line) => console.log(line.text));
    return; // the server keeps the process running
  }

  if (command === "play") {
    const [flow] = rest;
    if (!flow || !options.out || !app.length) throw new Error("Usage: simview play <flow.json> --out <folder> -- <app>");
    const failures = await play(flow, options.out, app, chosenDevice(), options.dark, look);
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

  if (!Object.hasOwn(actions, command)) throw new Error(`Unknown command ${command}. See: ${me} help`);
  const input: Record<string, unknown> = {};
  for (const pair of rest) {
    const at = pair.indexOf("=");
    if (at < 1) throw new Error(`Write inputs as name=value, not ${pair}`);
    input[pair.slice(0, at)] = pair.slice(at + 1);
  }
  const { out, ...given } = input;
  const { image, video, json, settled } = await call(current(), command, convert(command, given));
  const media = image ?? video;
  if (media) {
    const file = String(out ?? saves[command]);
    writeFileSync(file, media);
    console.log(file);
  } else console.log(json.text ?? JSON.stringify(json.data, null, 2));
  if (!settled) console.error("Note: the app was still animating when this was read.");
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
  throw new Error(`The app did not start. Its output:\n${readFileSync(logFile(name), "utf8").trim().split("\n").slice(-20).join("\n")}`);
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
