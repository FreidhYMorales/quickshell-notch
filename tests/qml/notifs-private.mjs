import { test } from "node:test";
import assert from "node:assert/strict";
import { chmodSync, rmSync, statSync } from "node:fs";
import { join } from "node:path";
import { runNotifsProbe, runtimeDir } from "./run-notifs.mjs";

const mail = ["Mail", "Invoice ready", "March invoice"];
const mode = (path) => (statSync(path).mode & 0o777).toString(8);

for (
  const [name, saved] of [
    ["a new saved history", undefined],
    ["a saved history left open to others", "[]"],
  ]
) {
  test(`${name} is readable only by the user`, () => {
    const dir = runtimeDir(saved);
    const store = join(dir, "quickshell-notch");
    if (saved !== undefined) {
      chmodSync(store, 0o755);
      chmodSync(join(store, "notifs.json"), 0o644);
    }
    try {
      const result = runNotifsProbe("./notifs-history.qml", dir, {}, mail);
      assert.deepEqual(
        [mode(store), mode(join(store, "notifs.json"))],
        ["700", "600"],
        result.stdout + result.stderr,
      );
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  });
}
