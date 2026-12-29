import { writeFileSync } from "node:fs";
import { parseArgs } from "node:util";
import { actions } from "./actions.ts";
import { devices } from "./devices.ts";
import { serveMcp } from "./mcp.ts";
import { play } from "./play.ts";
import { serve } from "./server.ts";
import { call, findSession, saveSession } from "./session.ts";
import { Simulator } from "./simulator.ts";

const usage = `Usage:
  simview run [options] -- <app> [args]   Run an app and serve its API and viewer
  simview run [options]                   Wait for an app started elsewhere, such as in a debugger
  simview mcp [options] [-- <app>]        MCP server on stdio, for a running session or a new app
  simview play <flow.json> --out <folder> [options] -- <app>
                                          Play a test app's flow.json and save its screenshots and trees
  simview <action> [name=value ...]       Do one thing in the running app

Options:
  --session <name>   Name this session, to run several (default: "default")
  --device <id>      ${Object.keys(devices).join(", ")}
  --out <folder>     Where play saves its results
  --dark             Start in dark mode
  --port <n>         Port for the API and viewer (default: any free one)
  --host <address>   Address to listen on (default: 127.0.0.1)

Actions:
${Object.entries(actions).map(([name, a]) => `  ${name.padEnd(16)} ${a.description}`).join("\n")}

Examples:
  simview tap identifier=add-button
  simview type_text identifier=new-item-field value="Milk" submit=true
  simview screenshot out=screen.png
  simview send_push payload='{"aps":{"alert":"Hello"}}'`;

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
      port: { type: "string", default: "0" },
      out: { type: "string" },
      host: { type: "string", default: "127.0.0.1" },
      help: { type: "boolean", short: "h", default: false },
    },
  });
  const app = split < 0 ? [] : argv.slice(split + 1);
  const [command, ...rest] = positionals;
  if (options.help || !command) {
    console.log(usage);
    return;
  }

  const current = () => {
    const session = findSession(options.session);
    if (!session) throw new Error(`No app is running in session "${options.session}". Start one with: simview run -- <app>`);
    return session;
  };

  const chosenDevice = () => {
    const device = Object.hasOwn(devices, options.device) ? devices[options.device] : undefined;
    if (!device) throw new Error(`Unknown device ${options.device}. Choose from ${Object.keys(devices).join(", ")}`);
    return device;
  };

  const start = async () => {
    const device = chosenDevice();
    if (findSession(options.session)) throw new Error(`Session "${options.session}" is already running. Use --session to name another`);
    const sim = new Simulator(app, device, options.dark);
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
    const failures = await play(flow, options.out, app, chosenDevice(), options.dark);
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

  if (!Object.hasOwn(actions, command)) throw new Error(`Unknown command ${command}. See simview --help`);
  const input: Record<string, unknown> = {};
  for (const pair of rest) {
    const at = pair.indexOf("=");
    if (at < 1) throw new Error(`Write inputs as name=value, not ${pair}`);
    input[pair.slice(0, at)] = pair.slice(at + 1);
  }
  const { out, ...given } = input;
  const { image, json, settled } = await call(current(), command, convert(command, given));
  if (image) {
    const file = String(out ?? "screenshot.png");
    writeFileSync(file, image);
    console.log(file);
  } else console.log(json.text ?? JSON.stringify(json.data, null, 2));
  if (!settled) console.error("Note: the app was still animating when this was read.");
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
