import { test } from "node:test";
import assert from "node:assert/strict";
import { rmSync } from "node:fs";
import {
  probeLines,
  runNotifsProbe,
  runtimeDir,
  saveDnd,
} from "./run-notifs.mjs";

test("with do-not-disturb saved on, the shell and the centre notch start with it on", () => {
  const dir = runtimeDir();
  saveDnd(dir, '{"dnd":true}');
  try {
    const result = runNotifsProbe("./notifs-dnd.qml", dir);
    assert.deepEqual(
      probeLines(result, "notifs-dnd"),
      ["notifs=true centre=true"],
      result.stdout + result.stderr,
    );
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
