import { test } from "node:test";
import assert from "node:assert/strict";
import { rmSync } from "node:fs";
import {
  probeLines,
  runNotifsProbe,
  runtimeDir,
  savedHistory,
} from "./run-notifs.mjs";

const mail = ["Mail", "Invoice ready", "March invoice"];

for (
  const [name, saved] of [
    ["a missing saved history", undefined],
    ["a garbage saved history", "not json {"],
  ]
) {
  test(`${name} starts empty and new notifications still work`, () => {
    const dir = runtimeDir(saved);
    try {
      const result = runNotifsProbe("./notifs-history.qml", dir, {}, mail);
      assert.deepEqual(probeLines(result, "notifs-history"), [
        "Mail|Invoice ready|March invoice",
        "done",
      ], result.stdout + result.stderr);
      const kept = savedHistory(dir);
      assert.deepEqual(kept && kept.map((n) => n.summary), ["Invoice ready"]);
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  });
}
