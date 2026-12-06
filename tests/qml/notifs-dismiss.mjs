import { test } from "node:test";
import assert from "node:assert/strict";
import { rmSync } from "node:fs";
import { runNotifsProbe, runtimeDir, savedHistory } from "./run-notifs.mjs";

test("a dismissed restored notification leaves the saved history and a new one joins it", () => {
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
    const result = runNotifsProbe("./notifs-dismiss.qml", dir, {}, [
      "Mail",
      "Invoice ready",
      "March invoice",
    ]);
    const saved = savedHistory(dir);
    assert.deepEqual(
      saved && saved.map((n) => [n.appName, n.summary, n.body]),
      [
        ["Mail", "Invoice ready", "March invoice"],
        ["kitty", "Claude Code", "Build finished"],
      ],
      result.stdout + result.stderr,
    );
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
