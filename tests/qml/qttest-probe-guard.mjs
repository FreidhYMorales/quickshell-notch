import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

// A plain TestCase lets a probe pass without running its checks: a failed
// check aborts the test function and quickshell still exits 0. Every probe,
// in a QML file or written inline by its runner, uses ProbeTestCase instead.
const dir = fileURLToPath(new URL(".", import.meta.url));
const plain = /(^|[^A-Za-z])TestCase\s*\{/m;

test("every QtTest probe uses ProbeTestCase", () => {
  const offenders = readdirSync(dir)
    .filter((name) => /\.(qml|mjs)$/.test(name))
    .filter((name) => name !== "ProbeTestCase.qml")
    .filter((name) => plain.test(readFileSync(`${dir}/${name}`, "utf8")))
    .sort();
  assert.deepEqual(
    offenders,
    [],
    `${offenders.length} probes use a plain TestCase:\n${offenders.join("\n")}`,
  );
});
