import { test } from "node:test";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";

test("compact Control Center summary excludes detailed NPU readings", () => {
  const dir = mkdtempSync(join(tmpdir(), "notch-npu-summary-"));
  const qml = join(dir, "probe.qml");
  writeFileSync(
    qml,
    `import QtQuick
import QtTest
import Quickshell
ShellRoot {
  id: root; property var target: null
  Timer { interval: 400; running: true; onTriggered: {
    const c = Qt.createComponent(Quickshell.env("NOTCH_CC_URL") + "/ControlCenterSurface.qml");
    if (c.status !== Component.Ready || !Quickshell.screens.length) { Qt.exit(2); return; }
    root.target = c.createObject(null, { screen: Quickshell.screens[0], open: true, resourceStats: ({ cpu: 37, ram: 62, npuStats: ({ status: "available", utilization: 45, currentFrequencyMHz: 900, currentFrequencyStatus: "available", maxFrequencyMHz: 1200, maxFrequencyStatus: "available", memoryUtilization: 42, memoryUtilizationStatus: "available" }) }) });
  }}
  TestCase { name: "NpuCompactSummary"; when: root.target !== null
    function has(items, value) { for (const item of items) if ((item.visible && item.text === value) || (item.children && has(item.children, value))) return true; return false; }
    function test_summary_is_unchanged() {
      for (const text of ["CPU", "37%", "RAM", "62%"]) if (!has(root.target.content, text)) { console.error("summary missing " + text); Qt.exit(1); return; }
      for (const text of ["NPU utilization", "NPU current frequency", "NPU maximum frequency", "NPU memory utilization", "45%", "900 MHz", "1200 MHz", "42%"]) if (has(root.target.content, text)) { console.error("NPU detail leaked into summary: " + text); Qt.exit(1); return; }
      Qt.exit(0);
    }
  }
}
`,
  );
  try {
    const result = spawnSync("qs", ["-p", qml], {
      encoding: "utf8",
      timeout: 10000,
      env: Object.assign({}, process.env, {
        NOTCH_SMOKE: "1",
        NOTCH_CC_URL:
          new URL("../../shell/notches/controlcenter", import.meta.url).href,
        QT_QPA_PLATFORM: "wayland",
        QS_DISABLE_CRASH_HANDLER: "1",
      }),
    });
    if (result.status !== 0) throw new Error(result.stdout + result.stderr);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
