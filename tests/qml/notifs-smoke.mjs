import { test } from "node:test";
import assert from "node:assert/strict";
import { chmodSync, readFileSync, rmSync, statSync } from "node:fs";
import { join } from "node:path";
import { probeLines, runNotifsProbe, runtimeDir } from "./run-notifs.mjs";

test("smoke runs neither read nor write the saved history", () => {
  const saved = JSON.stringify([
    {
      appName: "kitty",
      summary: "Claude Code",
      body: "Build finished",
      appIcon: "kitty",
      image: "",
      urgency: 1,
    },
  ]);
  const dir = runtimeDir(saved);
  const file = join(dir, "quickshell-notch", "notifs.json");
  chmodSync(file, 0o644);
  try {
    const result = runNotifsProbe("./notifs-smoke.qml", dir, {
      NOTCH_SMOKE: "1",
    });
    assert.deepEqual(probeLines(result, "notifs-smoke"), [
      "Mail|Invoice ready|March invoice",
      "done",
    ], result.stdout + result.stderr);
    assert.equal(readFileSync(file, "utf8"), saved);
    assert.equal((statSync(file).mode & 0o777).toString(8), "644");
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
