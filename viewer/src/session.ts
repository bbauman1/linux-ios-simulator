// How the command line and MCP find a running server: one private file per session.
import { mkdirSync, readFileSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

export interface Session { url: string; token: string; viewerUrl: string; pid: number; app: string }

const directory = process.env.SIMVIEW_HOME ?? join(homedir(), ".simview");

export function logFile(name: string): string {
  return path(name).replace(/json$/, "log");
}

function path(name: string): string {
  if (!/^[\w-]+$/.test(name)) throw new Error("A session name can only have letters, digits, - and _");
  return join(directory, `${name}.json`);
}

export function alive(pid: number): boolean {
  try {
    process.kill(pid, 0);
    // In a container, a process that has ended can stay listed for a second or two.
    return !/\) Z /.test(readFileSync(`/proc/${pid}/stat`, "utf8"));
  } catch (error) {
    return (error as NodeJS.ErrnoException).code === "EPERM";
  }
}

export function findSession(name: string): Session | null {
  try {
    const session = JSON.parse(readFileSync(path(name), "utf8")) as Session;
    return alive(session.pid) ? session : null;
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code === "ENOENT") return null;
    throw error;
  }
}

/** Returns a function that removes the file again. */
export function saveSession(name: string, session: Session): () => void {
  const file = path(name);
  mkdirSync(directory, { recursive: true, mode: 0o700 });
  // In one step, because `tapsim run` looks for the file meanwhile and must not find half of it.
  const half = `${file}.${process.pid}`;
  rmSync(half, { force: true }); // so that the mode below always applies
  writeFileSync(half, JSON.stringify(session), { mode: 0o600 });
  renameSync(half, file);
  return () => rmSync(file, { force: true });
}

export async function call(session: Session, action: string, input: unknown): Promise<{ image?: Buffer; video?: Buffer; audio?: Buffer; json?: any; settled: boolean }> {
  const response = await fetch(`${session.url}/api/${action}`, {
    method: "POST",
    headers: { authorization: `Bearer ${session.token}`, "content-type": "application/json" },
    body: JSON.stringify(input),
  });
  const type = response.headers.get("content-type");
  if (type === "image/png" || type === "video/mp4") {
    const file = Buffer.from(await response.arrayBuffer());
    return { [type === "image/png" ? "image" : "video"]: file, settled: response.headers.get("x-settled") !== "false" };
  }
  const json = await response.json() as any;
  if (!response.ok) throw new Error(json.error);
  const { image, audio, ...rest } = json;
  return { ...(image && { image: Buffer.from(image, "base64") }), ...(audio && { audio: Buffer.from(audio, "base64") }), json: rest, settled: json.settled !== false };
}
