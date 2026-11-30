import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

test("resource view reads and displays current NPU frequency", () => {
  const fixture = mkdtempSync(join(tmpdir(), "notch-npu-frequency-"));
  const current = join(fixture, "current-frequency");
  const busy = join(fixture, "busy-time");
  writeFileSync(current, "900\n");
  writeFileSync(busy, "1000000\n");

  try {
    const result = spawnSync("qs", [
      "-p",
      fileURLToPath(
        new URL("./controlcenter-npu-current-frequency.qml", import.meta.url),
      ),
    ], {
      encoding: "utf8",
      timeout: 10000,
      env: Object.assign({}, process.env, {
        NOTCH_SMOKE: "0",
        NOTCH_CC_URL:
          new URL("../../shell/notches/controlcenter", import.meta.url).href,
        NOTCH_SYSINFO_NPU_CURRENT_FREQUENCY: current,
        NOTCH_SYSINFO_NPU_BUSY_TIME: busy,
        QT_QPA_PLATFORM: "wayland",
        QS_DISABLE_CRASH_HANDLER: "1",
      }),
    });
    assert.equal(result.status, 0, result.stdout + result.stderr);
  } finally {
    rmSync(fixture, { recursive: true, force: true });
  }
});
