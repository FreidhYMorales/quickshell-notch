import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, rmSync } from "node:fs";
import { join } from "node:path";
import {
  probeLines,
  runNotifsProbe,
  runtimeDir,
  saveCaffeine,
} from "./run-notifs.mjs";

const smoke = { NOTCH_SMOKE: "1" };

test("smoke runs neither read nor write the caffeine choice", () => {
  const start = runtimeDir();
  const toggled = runtimeDir();
  saveCaffeine(start, '{"caffeine":true}');
  // A toggle from the smoke start (off) would write on: keep off saved.
  saveCaffeine(toggled, '{"caffeine":false}');
  try {
    const shown = runNotifsProbe("./caffeine-state.qml", start, smoke);
    assert.deepEqual(
      probeLines(shown, "caffeine-state"),
      ["false"],
      shown.stdout + shown.stderr,
    );
    const result = runNotifsProbe("./caffeine-toggle.qml", toggled, smoke);
    const file = join(toggled, "quickshell-notch", "caffeine.json");
    assert.equal(
      readFileSync(file, "utf8"),
      '{"caffeine":false}',
      result.stdout + result.stderr,
    );
  } finally {
    rmSync(start, { recursive: true, force: true });
    rmSync(toggled, { recursive: true, force: true });
  }
});
