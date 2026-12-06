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

const smoke = { NOTCH_SMOKE: "1" };

test("smoke runs neither read nor write the do-not-disturb choice", () => {
  const start = runtimeDir();
  const toggled = runtimeDir();
  saveDnd(start, '{"dnd":true}');
  // A toggle from the smoke start (off) would write on: keep off saved.
  saveDnd(toggled, '{"dnd":false}');
  try {
    const shown = runNotifsProbe("./notifs-dnd.qml", start, smoke);
    assert.deepEqual(
      probeLines(shown, "notifs-dnd"),
      ["notifs=false centre=false"],
      shown.stdout + shown.stderr,
    );
    const result = runNotifsProbe("./notifs-dnd-toggle.qml", toggled, smoke);
    const file = join(toggled, "state", "quickshell-notch", "dnd.json");
    assert.equal(
      readFileSync(file, "utf8"),
      '{"dnd":false}',
      result.stdout + result.stderr,
    );
  } finally {
    rmSync(start, { recursive: true, force: true });
    rmSync(toggled, { recursive: true, force: true });
  }
});
