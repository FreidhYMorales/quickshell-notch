import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync, readFileSync, rmSync } from "node:fs";
import { join } from "node:path";
import { runNotifsProbe, runtimeDir, saveDnd } from "./run-notifs.mjs";

for (
  const [name, saved, expected] of [
    ["turning do-not-disturb on", undefined, true],
    ["turning do-not-disturb off", '{"dnd":true}', false],
  ]
) {
  test(`${name} is saved for the next start`, () => {
    const dir = runtimeDir();
    if (saved !== undefined) saveDnd(dir, saved);
    const file = join(dir, "state", "quickshell-notch", "dnd.json");
    try {
      const result = runNotifsProbe("./notifs-dnd-toggle.qml", dir);
      assert.deepEqual(
        existsSync(file) ? JSON.parse(readFileSync(file, "utf8")) : null,
        { dnd: expected },
        result.stdout + result.stderr,
      );
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  });
}
