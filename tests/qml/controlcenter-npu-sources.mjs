import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

test("NPU activity states are read from fixtures and rendered", () => {
  const fixtures = mkdtempSync(join(tmpdir(), "notch-npu-"));
  const available = join(fixtures, "busy-time");
  const invalid = join(fixtures, "invalid-busy-time");
  writeFileSync(available, "1000000\n");
  writeFileSync(invalid, "not-a-counter\n");

  try {
    for (
      const scenario of [
        {
          name: "available",
          path: available,
          initial: "Measuring…",
          final: "0%",
        },
        {
          name: "unavailable",
          path: join(fixtures, "missing"),
          initial: "Unavailable",
          final: "Unavailable",
        },
        {
          name: "invalid",
          path: invalid,
          initial: "Invalid reading",
          final: "Invalid reading",
        },
      ]
    ) {
      const result = spawnSync("qs", [
        "-p",
        fileURLToPath(
          new URL("./controlcenter-npu-sources.qml", import.meta.url),
        ),
      ], {
        encoding: "utf8",
        timeout: 15000,
        env: Object.assign({}, process.env, {
          NOTCH_SMOKE: "0",
          NOTCH_CC_URL:
            new URL("../../shell/notches/controlcenter", import.meta.url).href,
          NOTCH_SYSINFO_NPU_BUSY_TIME: scenario.path,
          NOTCH_EXPECT_NPU_SCENARIO: scenario.name,
          NOTCH_EXPECT_NPU_INITIAL: scenario.initial,
          NOTCH_EXPECT_NPU_FINAL: scenario.final,
          QT_QPA_PLATFORM: "wayland",
          QS_DISABLE_CRASH_HANDLER: "1",
        }),
      });
      assert.equal(
        result.status,
        0,
        `${scenario.name}: ${result.stdout}${result.stderr}`,
      );
    }
  } finally {
    rmSync(fixtures, { recursive: true, force: true });
  }
});
