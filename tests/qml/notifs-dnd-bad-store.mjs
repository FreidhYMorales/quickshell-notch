import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, rmSync } from "node:fs";
import { join } from "node:path";
import {
  probeLines,
  runNotifsProbe,
  runtimeDir,
  saveDnd,
} from "./run-notifs.mjs";

for (
  const [name, saved] of [
    ["a missing", undefined],
    ["a garbage", "not json {"],
  ]
) {
  test(`${name} do-not-disturb choice starts off and toggling still works`, () => {
    const start = runtimeDir();
    const toggled = runtimeDir();
    if (saved !== undefined) {
      saveDnd(start, saved);
      saveDnd(toggled, saved);
    }
    try {
      const shown = runNotifsProbe("./notifs-dnd.qml", start);
      assert.deepEqual(
        probeLines(shown, "notifs-dnd"),
        ["notifs=false centre=false"],
        shown.stdout + shown.stderr,
      );
      const result = runNotifsProbe("./notifs-dnd-toggle.qml", toggled);
      const file = join(toggled, "state", "quickshell-notch", "dnd.json");
      assert.deepEqual(
        JSON.parse(readFileSync(file, "utf8")),
        { dnd: true },
        result.stdout + result.stderr,
      );
    } finally {
      rmSync(start, { recursive: true, force: true });
      rmSync(toggled, { recursive: true, force: true });
    }
  });
}
