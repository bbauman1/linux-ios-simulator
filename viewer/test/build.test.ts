import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { lastWords, report, text } from "../src/build.ts";

// The places are relative to where the command runs.
test("a failed build becomes a list without repeats", () => {
  const output = `[5/6] Compile Swift module Tours
/w/Tours/A.swift:2:8: error: no such module 'MapKit'
 2 | import MapKit
   |        \`- error: no such module 'MapKit'
/w/Tours/A.swift:2:8: error: no such module 'MapKit'
/w/Tours/B.swift:9:3: error: no such module 'MapKit'
/w/Tours/B.swift:12:3: error: cannot find 'Map' in scope
/w/Tours/B.swift:14:3: error: value of type 'some View' has no member 'mapStyle'
/w/Tours/B.swift:20:3: error: missing return in instance method expected to return 'Int'
/w/Tours/B.swift:21:3: warning: variable 'x' was never used
error: emit-module command failed with exit code 1 (use -v to see invocation)
ld.lld: error: undefined symbol: $s3FooV`;
  const found = report(output, "/w");
  assert.deepEqual(found.frameworks, [{ message: "MapKit", places: ["Tours/A.swift:2", "Tours/B.swift:9"] }]);
  assert.deepEqual(found.names.map((p) => p.message), ["cannot find 'Map' in scope", "value of type 'some View' has no member 'mapStyle'"]);
  assert.deepEqual(found.other.map((p) => p.message), ["missing return in instance method expected to return 'Int'", "undefined symbol: $s3FooV"]);
  assert.match(text(found, "/log"), /MapKit   Tours\/A\.swift:2, Tours\/B\.swift:9[\s\S]*#if !TAPSIM/);
});

test("modules of a package that could not be read are not reported as missing frameworks", () => {
  const found = report(`simbuild: error: package resolution failed: error: 'sourcepackages': Invalid manifest
simbuild: error: App/App needs package product 'Backend', which was not found
/w/App/A.swift:1:8: error: no such module 'Backend'
/w/App/A.swift:2:8: error: no such module 'MapKit'`, "/w");
  assert.deepEqual(found.frameworks.map((p) => p.message), ["MapKit"]);
  assert.equal(found.packages.length, 2);
  assert.match(text(found, "/log"), /Not available: Backend\n  package resolution failed/);
});

test("an error in code that a macro wrote is listed where the macro is used", () => {
  const found = report(`macro expansion #Predicate:10:30: error: type 'PredicateExpressions' has no member 'build_contains'
\`- /w/App/List.swift:44:22: note: expanded code originates here
38 |  Query(filter: #Predicate<Country> { country in
   |   |   \`- error: type 'PredicateExpressions' has no member 'build_contains'`, "/w");
  assert.deepEqual(found.names, [{ message: "type 'PredicateExpressions' has no member 'build_contains'", places: ["App/List.swift:44"] }]);
  assert.deepEqual(found.other, []);
});

test("a failure of an unknown kind still shows the lines that speak of an error", () => {
  assert.equal(lastWords("[1/2] Compile\nstrange tool: Error 7\n[2/2] Link"), "strange tool: Error 7");
  assert.equal(lastWords("one\ntwo"), "one\ntwo");
});

test("a failure with a known way out says what to do instead of repeating the error", () => {
  const file = report("/w/Shared/Secrets.swift: error: App/App: source file is missing", "/w");
  assert.deepEqual(file.other, []);
  assert.match(text(file, "/log"), /not there: Shared\/Secrets\.swift\./);
  const pods = report("error: The sandbox is not in sync with the Podfile.lock. Run 'pod install' or update your CocoaPods installation.\nerror: script failed with exit code 1", "/w");
  assert.deepEqual(pods.other, []);
  assert.match(text(pods, "/log"), /pod install/);
  const objc = report(`The compiler for Objective-C can't be downloaded yet. Apps that are all Swift work without it.
Error: Blear contains Objective-C (Blur.m), and the compiler for it could not be set up. If the app can do without that code, try --keep-toolchain`, "/w");
  assert.deepEqual(objc.other, []);
  assert.match(text(objc, "/log"), /Blear contains Objective-C \(Blur\.m\), which needs another compiler\. The compiler for Objective-C can't be downloaded yet/);
});

test("errors inside a package are named after the package, and the advice fits them", () => {
  const found = report("/x/apps/a/SourcePackages/.build/checkouts/MapCache/Sources/Disk.swift:60:3: error: cannot find 'UINT64_MAX' in scope", "/w");
  assert.deepEqual(found.names[0]!.places, ["package MapCache: Sources/Disk.swift:60"]);
  const said = text(found, "/log");
  assert.match(said, /The package MapCache doesn't build here yet/);
  assert.doesNotMatch(said, /To run the app without these/);
});

test("a long list is cut, and the whole one is in a file", () => {
  const found = report(Array.from({ length: 30 }, (_, i) => `/w/A.swift:${i + 1}:1: error: cannot find 'name${i}' in scope`).join("\n"), "/w");
  const short = text(found, "/log", "/problems.txt");
  assert.match(short, /and 18 more\n[\s\S]*Every place: \/problems\.txt/);
  assert.match(text(found, "/log", "", true), /name29/);
});

test("a build tool plugin is named only when names are missing", () => {
  const warning = "/w/P: warning: package target 'Service' uses a build tool plugin, which is not run\n";
  assert.match(text(report(`${warning}/w/P/A.swift:1:1: error: cannot find type 'Client' in scope`, "/w"), "/log"), /not run here yet, and Service uses one/);
  assert.deepEqual(report(`${warning}/w/P/A.swift:1:1: error: missing return`, "/w").steps, []);
});

test("a tool that a build script didn't find is named", () => {
  const found = report("./make.sh: 18: xsltproc: not found\n./make.sh: 33: xsltproc: not found\n/w/make.sh: line 4: gyb: command not found\n/w/A.swift:5:3: error: cannot find 'Strings' in scope\n", "/w");
  assert.equal(found.steps.length, 2);
  assert.match(found.steps[0]!, /uses xsltproc, gyb, which are not installed/);
  assert.match(found.steps[1]!, /apt-get install xsltproc/);
  assert.equal(found.names.length + found.other.length, 1);
});

test("many missing files are cut in the short form only", () => {
  const found = report(Array.from({ length: 60 }, (_, i) => `/w/Generated/Api/File${i}.swift: error: App/App: source file is missing`).join("\n"), "/w");
  const short = text(found, "/log", "/problems.txt");
  assert.doesNotMatch(short, /File59/);
  assert.match(short, / and more\.\n[\s\S]*Every place: \/problems\.txt/);
  assert.match(text(found, "/log", "", true), /File59\.swift\./);
});

test("mistakes in the app stand apart from names that are missing, each with its line of code", () => {
  const folder = mkdtempSync(join(tmpdir(), "tapsim-report-"));
  try {
    writeFileSync(join(folder, "Rows.swift"), "struct Row {}\n  Table(rows, selection: $chosen) {\nrow.titel\nFancy()\ntotel += 1\n");
    const found = report([[2, "no exact matches in call to initializer"], [3, "value of type 'Row' has no member 'titel'"], [4, "cannot find 'Fancy' in scope"], [5, "cannot find 'totel' in scope"]]
      .map(([line, message]) => `${folder}/Rows.swift:${line}:1: error: ${message}`).join("\n"), folder, new Set(["Row"]));
    assert.deepEqual(found.names.map((p) => p.message), ["cannot find 'Fancy' in scope"]);
    assert.equal(found.other.length, 3);
    assert.match(text(found, "/log", "", false, folder), /no exact matches in call to initializer   Rows\.swift:2\n      Table\(rows, selection: \$chosen\) \{\n/);
  } finally { rmSync(folder, { recursive: true, force: true }); }
});
