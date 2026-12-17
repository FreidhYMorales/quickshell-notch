import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, relative } from "node:path";
import { fileURLToPath } from "node:url";
import { fixed, offendersIn } from "./fixedTempDir.mjs";

const root = fileURLToPath(new URL("..", import.meta.url));

test("no test hard-codes a fixed temporary folder", () => {
  const offenders = offendersIn(join(root, "tests"))
    .map((path) => relative(root, join(root, "tests", path)));
  assert.deepEqual(offenders, []);
});

test("the guard names every file that hard-codes it, whatever its type", () => {
  const dir = mkdtempSync(join(tmpdir(), "fixed-temp-guard-"));
  try {
    writeFileSync(join(dir, "a.mjs"), `mkdtempSync("${fixed}/a-");\n`);
    writeFileSync(join(dir, "b.py"), `open("${fixed}/b")\n`);
    writeFileSync(join(dir, "c.mjs"), "mkdtempSync(join(tmpdir(), 'c-'));\n");
    assert.deepEqual(offendersIn(dir), ["a.mjs", "b.py"]);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
