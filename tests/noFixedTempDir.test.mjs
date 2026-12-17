import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { join, relative } from "node:path";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("..", import.meta.url));
// Built in two parts so this file does not match itself.
const fixed = "/tmp/" + "opencode";

function files(dir) {
  const found = [];
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const path = join(dir, entry.name);
    if (entry.isDirectory()) found.push(...files(path));
    else if (/\.(mjs|qml|sh)$/.test(entry.name)) found.push(path);
  }
  return found;
}

test("no test hard-codes a fixed temporary folder", () => {
  const offenders = files(join(root, "tests"))
    .filter((path) => readFileSync(path, "utf8").includes(fixed))
    .map((path) => relative(root, path));
  assert.deepEqual(offenders, []);
});
