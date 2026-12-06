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

for (
  const [name, saved] of [
    ["a missing", undefined],
    ["a garbage", "not json {"],
  ]
) {
  test(`${name} caffeine choice starts off and toggling still works`, () => {
    const start = runtimeDir();
    const toggled = runtimeDir();
    if (saved !== undefined) {
      saveCaffeine(start, saved);
      saveCaffeine(toggled, saved);
    }
    try {
      const shown = runNotifsProbe("./caffeine-state.qml", start);
      assert.deepEqual(
        probeLines(shown, "caffeine-state"),
        ["false"],
        shown.stdout + shown.stderr,
      );
      const result = runNotifsProbe("./caffeine-toggle.qml", toggled);
      const file = join(toggled, "quickshell-notch", "caffeine.json");
      assert.deepEqual(
        JSON.parse(readFileSync(file, "utf8")),
        { caffeine: true },
        result.stdout + result.stderr,
      );
    } finally {
      rmSync(start, { recursive: true, force: true });
      rmSync(toggled, { recursive: true, force: true });
    }
  });
}
