import { test } from "node:test";
import assert from "node:assert/strict";
import { rmSync } from "node:fs";
import { probeLines, runNotifsProbe, runtimeDir } from "./run-notifs.mjs";

test("the shell restores the saved history at start, newest first", () => {
  const dir = runtimeDir(JSON.stringify([
    {
      appName: "kitty",
      summary: "Claude Code",
      body: "Build finished",
      appIcon: "kitty",
      image: "",
      urgency: 1,
    },
    {
      appName: "Vesktop",
      summary: "New message",
      body: "see you at 5",
      appIcon: "vesktop",
      image: "",
      urgency: 1,
    },
  ]));
  try {
    const result = runNotifsProbe("./notifs-restore.qml", dir);
    assert.deepEqual(probeLines(result, "notifs-restore"), [
      "kitty|Claude Code|Build finished|kitty",
      "Vesktop|New message|see you at 5|vesktop",
      "done",
    ], result.stdout + result.stderr);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
