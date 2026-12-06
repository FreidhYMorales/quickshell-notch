import { test } from "node:test";
import assert from "node:assert/strict";
import { rmSync } from "node:fs";
import {
  probeLines,
  runNotifsProbe,
  runtimeDir,
  saveCaffeine,
} from "./run-notifs.mjs";

test("with caffeine saved on, the shell starts with it on", () => {
  const dir = runtimeDir();
  saveCaffeine(dir, '{"caffeine":true}');
  try {
    const result = runNotifsProbe("./caffeine-state.qml", dir);
    assert.deepEqual(
      probeLines(result, "caffeine-state"),
      ["true"],
      result.stdout + result.stderr,
    );
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
