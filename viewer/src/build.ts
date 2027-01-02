// Runs simbuild for ./tapsim, and turns a failed build into a list of what stands in the way:
//   node build.ts <log file> -- simbuild build ...
// Compilers stop at the first missing framework. To list everything at once, the failed steps are checked again
// with an empty module in place of each framework that is missing.
import { spawn, spawnSync } from "node:child_process";
import { createWriteStream, existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, join, relative, resolve } from "node:path";
import { createInterface } from "node:readline";

export interface Problem { message: string; places: string[] }
export interface Report { steps: string[]; packages: Problem[]; frameworks: Problem[]; names: Problem[]; other: Problem[] }

const MISSING_MODULE = /^(?:no such module '([\w.]+)'|unable to resolve module dependency: '([\w.]+)')/;
const MISSING_NAME = /^(cannot find |value of type .* has no (dynamic )?member|type '.*' has no member|no macro named|unknown attribute)/;
/** A variable or function of the app is more likely than one of Apple's, whose functions mostly start with their framework. */
const OWN_NAME = /^cannot find '(?!k[A-Z]|with[A-Z]|[a-z]+_)[a-z]\w*' in scope/;

const PACKAGE = "package: ";
const WAY_OUT = "https://github.com/bbauman1/tapsim/issues";

/** Failures with a known way out that no change of the app's code has to do with. */
function knownSteps(output: string, base: string): string[] {
  const steps: string[] = [];
  if (/The sandbox is not in sync with the Podfile\.lock|Pods-[^/\s]*\.xcconfig.*(?:not found|no such file)/i.test(output)) steps.push(
    "The app uses CocoaPods, and its pods are not installed. In the folder with the Podfile, run `pod install` (Ubuntu: `apt-get install ruby-dev rsync`,",
    "then `gem install cocoapods`), and build again. If cdn.jsdelivr.net is blocked, as in some cloud sessions, allow it in the network settings.");
  const absent = [...new Set([...output.matchAll(/^(\/[^:]+): error: .*source file is missing$/gm)].map((m) => shorten(m[1]!, base)))];
  if (absent.length) steps.push(
    `The project lists ${absent.length === 1 ? "a file that is" : "files that are"} not there: ${absent.join(", ")}.`,
    "Such files are often left out of git because they hold keys, or a script writes them. The app's README may say how to make them.",
    "Otherwise write one with made-up values for the names that the app uses.");
  const tools = [...new Set([...output.matchAll(/^[^\s:]+: (?:line )?\d+: ([\w.+-]+): (?:command )?not found$/gm)].map((m) => m[1]!))];
  if (tools.length) steps.push(
    `A build script of the app uses ${tools.slice(0, 5).join(", ")}, which ${tools.length === 1 ? "is" : "are"} not installed here. What it should have written may be missing below.`,
    `Install ${tools.length === 1 ? "it" : "them"} and build again${tools.includes("xsltproc") ? " (Ubuntu: `apt-get install xsltproc`)" : ""}. A Mac has some such tools from the start.`);
  const written = [...new Set([...output.matchAll(/(?:package target '([^']+)'|(\S+)) uses (?:a build tool plugin|the build tool plugin \S+), which is not run/g)].map((m) => m[1] ?? m[2]!))];
  if (written.length && / error: (?:cannot find |no such module )/.test(output)) steps.push(
    `Build tool plugins are not run here yet, and ${written.slice(0, 5).join(", ")} ${written.length === 1 ? "uses one" : "use them"}. If a plugin writes code, the names in that code are missing below.`,
    "Way out: build once in Xcode, and add the files that it wrote (in DerivedData) to the target.");
  const objc = /^(?:Error: )?(\S+ contains Objective-C \([^)]*\)), and the compiler for it could not be set up/m.exec(output);
  if (objc) {
    const reason = /^(The compiler for Objective-C .*|Could not (?:download|compile) .*|The download is damaged.*)$/m.exec(output)?.[1];
    steps.push(`${objc[1]}, which needs another compiler. ${reason ?? "It could not be set up"}`,
      "If the app can do without it, take that file or package out of the target and put the code that uses it between `#if !TAPSIM` and `#endif`.");
  }
  return steps;
}
const KNOWN = /source file is missing$|The sandbox is not in sync with the Podfile\.lock|contains Objective-C .*could not be set up/;

/** Whether a name that the compiler doesn't know was probably meant to be the app's own: `own` has the types that its sources declare. */
function isOwn(message: string, own: Set<string>): boolean {
  const type = /^(?:value of )?type '(?:any |some )?(\w+)(?:\.Type|[?!])?' has no/.exec(message);
  return OWN_NAME.test(message) || !!type && own.has(type[1]!);
}

/** Groups the errors in compiler output. Each error counts once per place, although compilers repeat them. */
export function report(output: string, base: string, own = new Set<string>()): Report {
  const all = new Map<string, Set<string>>();
  const add = (message: string, place: string) => {
    const places = all.get(message) ?? new Set();
    if (place) places.add(place);
    all.set(message, places);
  };
  const lines = output.split("\n");
  for (const [i, line] of lines.entries()) {
    // Code that a macro wrote has no file of its own. The compiler names the place of the macro on the next line.
    const macro = /^macro expansion [^:]+:\d+(?::\d+)?: (?:fatal )?error: (.*)$/.exec(line);
    if (macro) {
      const origin = /(\/[^:]+):(\d+)(?::\d+)?: note: expanded code originates here/.exec(lines[i + 1] ?? "");
      add(macro[1]!, origin ? `${shorten(origin[1]!, base)}:${origin[2]}` : ""); continue;
    }
    const found = /^(\/[^:]+):(\d+)(?::\d+)?: (?:fatal )?error: (.*)$/.exec(line);
    if (found) { add(found[3]!, `${shorten(found[1]!, base)}:${found[2]}`); continue; }
    // Without a place: errors of simbuild and the linker. The compiler's summaries say nothing new.
    const plain = /^(?:\S+: )?error: (.*)$/i.exec(line) ?? /(undefined (?:symbol|reference).*)$/.exec(line);
    if (/package resolution failed|cannot read manifest|could not read package/.test(line)) { add(`${PACKAGE}${line.replace(/^simbuild: error: /, "").slice(0, 300)}`, ""); continue; }
    if (plain && !KNOWN.test(plain[1]!) && !/^(emit-module command|fatalError|linker? command failed|invalid manifests|link command failed)/i.test(plain[1]!)) add(plain[1]!, "");
  }
  const result: Report = { steps: knownSteps(output, base), packages: [], frameworks: [], names: [], other: [] };
  const products = new Set<string>();
  for (const [message, set] of all) {
    const product = /needs package product '([^']+)', which was not found/.exec(message);
    if (product || message.startsWith(PACKAGE)) {
      if (product) products.add(product[1]!);
      else result.packages.push({ message: message.slice(PACKAGE.length), places: [] });
      continue;
    }
    const module = MISSING_MODULE.exec(message);
    const problem = { message: module ? (module[1] ?? module[2])! : message, places: [...set] };
    (module ? result.frameworks : MISSING_NAME.test(message) && !isOwn(message, own) ? result.names : result.other).push(problem);
  }
  // A module of a package that could not be read is missing for that reason only.
  result.frameworks = result.frameworks.filter((problem) => !products.has(problem.message));
  if (products.size) result.packages.unshift({ message: `Not available: ${[...products].join(", ")}`, places: [] });
  // The script's own words, or the reason it had to fail, are above this line.
  if (result.steps.length) result.other = result.other.filter((problem) => problem.message !== "script failed with exit code 1");
  for (const list of [result.frameworks, result.names, result.other]) list.sort((a, b) => b.places.length - a.places.length);
  return result;
}

/** For a failure that report() does not recognise: the lines that speak of an error, or else the end of the output. */
export function lastWords(output: string): string {
  const lines = output.split("\n"), errors = lines.filter((line) => /\berror\b|^FAILED|signal \d|crash/i.test(line) && !/: warning: /.test(line));
  return (errors.length ? errors.slice(0, 20) : lines.slice(-30)).map((line) => line.slice(0, 400)).join("\n");
}

function shorten(file: string, base: string): string {
  const inPackage = /\/SourcePackages\/(?:\.build\/)?checkouts\/([^/]+)\/(.*)$/.exec(file);
  if (inPackage) return `${IN_PACKAGE}${inPackage[1]}: ${inPackage[2]}`;
  const short = relative(base, file);
  return short.startsWith("../../") ? file : short;
}
const IN_PACKAGE = "package ";

/** The line of the app that a place names. */
function codeAt(place: string | undefined, base: string): string {
  const found = /^(.+):(\d+)$/.exec(place ?? ""), file = found && resolve(base, found[1]!);
  if (!file || !existsSync(file)) return "";
  const line = (readFileSync(file, "utf8").split("\n")[Number(found![2]) - 1] ?? "").trim();
  return line.length > 160 ? `${line.slice(0, 160)}…` : line;
}

/** What stands in the way, in a few lines. `whole` lists everything, for the file that the short form points to. */
export function text(found: Report, log: string, whole = "", all = false, base = process.cwd()): string {
  const lines: string[] = [];
  let cut = false;
  const section = (title: string, problems: Problem[], limit: number) => {
    if (!problems.length) return;
    lines.push("", title);
    if (all) limit = Infinity;
    const shown = all ? Infinity : 2;
    for (const { message, places } of problems.slice(0, limit)) {
      const more = places.length > shown ? ` and ${places.length - shown} more` : "";
      if (more) cut = true;
      lines.push(`  ${message}${places.length ? `   ${places.slice(0, shown).join(", ")}${more}` : ""}`);
      const code = title.startsWith("Frameworks") ? "" : codeAt(places[0], base);
      if (code) lines.push(`      ${code}`);
    }
    if (problems.length > limit) { cut = true; lines.push(`  and ${problems.length - limit} more`); }
  };
  if (found.steps.length) lines.push("", ...found.steps.map((line) => {
    if (all || line.length < 900) return line;
    cut = true;
    return `${line.slice(0, line.lastIndexOf(",", 800))} and more.`;
  }));
  const missing = found.frameworks.length + found.names.length > 0;
  section("Swift packages of the app that could not be read. Fix this first, because the rest may follow from it:", found.packages, 10);
  section("Frameworks that tapsim does not have:", found.frameworks, 20);
  section("Names that tapsim does not know. They may belong to a framework above, or be missing here:", found.names, 12);
  section(missing ? "Other errors, in the app's own code or following from the ones above:" : "Errors in the app's own code, or of the build:", found.other, missing ? 6 : 12);
  const places = [...found.frameworks, ...found.names, ...found.other].flatMap((problem) => problem.places);
  const packages = [...new Set(places.filter((place) => place.startsWith(IN_PACKAGE)).map((place) => place.slice(IN_PACKAGE.length).split(":")[0]!))];
  if (missing && places.some((place) => !place.startsWith(IN_PACKAGE))) lines.push("",
    "To run the app without these, put the code that needs them, and its imports, between `#if !TAPSIM` and `#endif`,",
    "with something simple after `#else` where a view or value is needed. TAPSIM is only set here, so the app stays the same in Xcode.");
  if (packages.length) lines.push("",
    `${packages.length === 1 ? `The package ${packages[0]} doesn't` : `The packages ${packages.join(", ")} don't`} build here yet. To run the app without ${packages.length === 1 ? "it" : "them"}, take ${packages.length === 1 ? "it" : "them"} out of the target`,
    `in a copy of the project, and put the code that uses ${packages.length === 1 ? "it" : "them"} between \`#if !TAPSIM\` and \`#endif\`.`);
  if (missing || packages.length) lines.push(`If something common is missing, tell us: ${WAY_OUT}`);
  if (cut && whole) lines.push("", `Every place: ${whole}`);
  lines.push("", `Full log: ${log}`);
  return lines.join("\n");
}

/** The compile steps that failed, as ninja printed them: swiftc @arguments.rsp @sources.rsp. */
function failedCompiles(output: string): { swiftc: string; files: string[] }[] {
  const steps = new Map<string, { swiftc: string; files: string[] }>();
  for (const line of output.split("\n")) {
    const found = /^(\S*swiftc) (@\S+\.rsp(?: @\S+\.rsp)*)$/.exec(line.trim());
    if (found) steps.set(line, { swiftc: found[1]!, files: found[2]!.split(" ").map((f) => f.slice(1)) });
  }
  return [...steps.values()];
}

/** The types that the app and its packages declare. */
function declaredTypes(steps: { files: string[] }[]): Set<string> {
  const found = new Set<string>();
  for (const file of new Set(steps.flatMap((step) => step.files.flatMap(readArguments)).filter((argument) => argument.endsWith(".swift") && existsSync(argument))))
    for (const match of readFileSync(file, "utf8").matchAll(/\b(?:struct|class|enum|actor|protocol|typealias)\s+([A-Z]\w*)/g)) found.add(match[1]!);
  return found;
}

const readArguments = (file: string) =>
  readFileSync(file, "utf8").split("\n").filter(Boolean).map((line) => line.startsWith('"') ? JSON.parse(line) as string : line);

/** Checks a failed step again with empty stand-ins for missing frameworks, until no more turn up. */
function checkAgain(step: { swiftc: string; files: string[] }): string {
  const drop = new Set(["-c", "-emit-module", "-incremental", "-enable-batch-mode"]), dropWithValue = new Set(["-emit-module-path", "-output-file-map", "-j"]);
  const kept: string[] = [], all = step.files.flatMap(readArguments);
  for (let i = 0; i < all.length; i++) {
    const argument = all[i]!;
    if (dropWithValue.has(argument)) i++;
    else if (!drop.has(argument)) kept.push(argument);
  }
  const stubs = mkdtempSync(join(tmpdir(), "tapsim-stubs-")), made = new Set<string>();
  let missing = "", last = "";
  try {
    writeFileSync(join(stubs, "Empty.swift"), "");
    writeFileSync(join(stubs, "check.rsp"), kept.map((argument) => JSON.stringify(argument)).join("\n"));
    for (let round = 0; round < 12; round++) {
      last = spawnSync(step.swiftc, ["-typecheck", "-suppress-warnings", "-I", stubs, `@${join(stubs, "check.rsp")}`], { encoding: "utf8", maxBuffer: 1 << 28 }).stderr;
      const lines = last.split("\n").filter((line) => MISSING_MODULE.test(/ error: (.*)$/.exec(line)?.[1] ?? ""));
      // Every import of these, not only the ones that the compiler came to.
      const modules = new Set(lines.map((line) => { const m = MISSING_MODULE.exec(/ error: (.*)$/.exec(line)![1]!)!; return (m[1] ?? m[2])!.split(".")[0]!; }));
      const fresh = [...modules].filter((name) => !made.has(name));
      if (!fresh.length) break;
      for (const name of fresh) {
        made.add(name);
        for (const file of kept.filter((argument) => argument.endsWith(".swift") && existsSync(argument)))
          readFileSync(file, "utf8").split("\n").forEach((line, i) => {
            if (new RegExp(`^\\s*(?:@\\w+(?:\\(\\w+\\))?\\s+|public\\s+|internal\\s+)*import\\s+(?:(?:struct|class|enum|protocol|func|var|let|typealias)\\s+)?${name}\\b`).test(line))
              missing += `${file}:${i + 1}:1: error: no such module '${name}'\n`;
          });
        spawnSync(step.swiftc, ["-emit-module", "-parse-as-library", "-module-name", name, "-o", join(stubs, `${name}.swiftmodule`), join(stubs, "Empty.swift")]);
      }
    }
  } finally { rmSync(stubs, { recursive: true, force: true }); }
  return missing + last;
}

async function main() {
  const [log, , program, ...options] = process.argv.slice(2);
  if (!log || !program) throw new Error("usage: build.ts <log file> -- <command>");
  const base = process.cwd();
  let output = "", warnings = 0;
  const child = spawn(program, options, { stdio: ["ignore", "pipe", "pipe"] });
  const file = createWriteStream(log);
  const read = (stream: NodeJS.ReadableStream) => new Promise<void>((done) => {
    createInterface({ input: stream }).on("line", (line) => {
      output += line + "\n"; file.write(line + "\n");
      if (/: warning: /.test(line) && line.startsWith("/")) warnings++;
      if (/^\[\d+\/\d+\] |^application |^(simbuild: )?warning: |^Fetching |^Cloning /.test(line)) console.log(line);
    }).on("close", done);
  });
  const status = new Promise<number>((done) => child.on("close", (code) => done(code ?? 1)));
  await Promise.all([read(child.stdout), read(child.stderr)]);
  const code = await status;
  if (code === 0) {
    if (warnings) console.log(`${warnings} compiler warnings, in ${log}`);
    file.end(); return;
  }
  const steps = failedCompiles(output);
  const own = declaredTypes(steps);
  let found = report(output, base, own);
  if (found.frameworks.length && steps.length) {
    const again = steps.map(checkAgain).join("\n");
    file.write(`\nChecked again, with empty modules in place of missing frameworks:\n${again}`);
    // What has no place in a source file, such as a package that could not be read, is only in the first output.
    found = report(output.split("\n").filter((line) => !line.startsWith("/") || /source file is missing$|build tool plugin.*not run$|cannot read manifest/.test(line)).join("\n") + "\n" + again, base, own);
  }
  file.end();
  if (found.steps.length + found.packages.length + found.frameworks.length + found.names.length + found.other.length === 0) console.log(lastWords(output));
  const whole = join(dirname(log), "problems.txt");
  writeFileSync(whole, text(found, log, "", true) + "\n");
  console.log(`\nThe app did not build.\n${text(found, log, whole)}`);
  process.exitCode = code;
}
if (process.argv[1] && basename(process.argv[1]) === "build.ts") await main();
