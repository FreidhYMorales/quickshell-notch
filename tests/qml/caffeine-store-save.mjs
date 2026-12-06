import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync, readFileSync, rmSync } from "node:fs";
import { join } from "node:path";
import { runNotifsProbe, runtimeDir, saveCaffeine } from "./run-notifs.mjs";

for (
  const [name, saved, expected] of [
    ["turning caffeine on", undefined, true],
    ["turning caffeine off", '{"caffeine":true}', false],
  ]
) {
  test(`${name} is saved for the next shell start`, () => {
    const dir = runtimeDir();
    if (saved !== undefined) saveCaffeine(dir, saved);
    const file = join(dir, "quickshell-notch", "caffeine.json");
    try {
      const result = runNotifsProbe("./caffeine-toggle.qml", dir);
      assert.deepEqual(
        existsSync(file) ? JSON.parse(readFileSync(file, "utf8")) : null,
        { caffeine: expected },
        result.stdout + result.stderr,
      );
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  });
}
