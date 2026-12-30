import { test } from "node:test";
import assert from "node:assert/strict";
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
