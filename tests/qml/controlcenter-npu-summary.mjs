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
import "${new URL(".", import.meta.url).href}"
import Quickshell
ShellRoot {
  id: root; property var target: null
  property var services: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_SERVICES_URL") + '" as S; QtObject { property var battery: S.Battery }', root)
  Timer { interval: 400; running: true; onTriggered: {
    const c = Qt.createComponent(Quickshell.env("NOTCH_CC_URL") + "/ControlCenterSurface.qml");
    if (c.status !== Component.Ready || !Quickshell.screens.length) { Qt.exit(2); return; }
    root.target = c.createObject(null, { screen: Quickshell.screens[0], open: true, resourceStats: ({ cpu: 37, ram: 62, npuStats: ({ status: "available", utilization: 45, currentFrequencyMHz: 900, currentFrequencyStatus: "available", maxFrequencyMHz: 1200, maxFrequencyStatus: "available", memoryUtilization: 42, memoryUtilizationStatus: "available" }) }) });
  }}
  ProbeTestCase { name: "NpuCompactSummary"; when: root.target !== null
    function has(items, value) { for (const item of items) if ((item.visible && item.text === value) || (item.children && has(item.children, value))) return true; return false; }
    function named(items, name) { for (const item of items) { if (item.objectName === name) return item; const found = item.children ? named(item.children, name) : null; if (found) return found; } return null; }
    function test_summary_is_unchanged() {
      // The battery reads the fixture's NPU utilization, as the laptop's did.
      root.services.battery.percentage = 45; wait(300);
      const summary = named(root.target.content, "cc-resource-summary");
      if (!summary) { console.error("compact resources summary is missing"); Qt.exit(1); return; }
      for (const text of ["CPU", "37%", "RAM", "62%"]) if (!has([summary], text)) { console.error("summary missing " + text); Qt.exit(1); return; }
      // No live reading shows the NPU labels or MHz values: the whole root view
      // must keep them out. The percentages can match live readings (battery,
      // disk), so they are looked for in the summary only.
      for (const text of ["NPU utilization", "NPU current frequency", "NPU maximum frequency", "NPU memory utilization", "900 MHz", "1200 MHz"]) if (has(root.target.content, text)) { console.error("NPU detail leaked into summary: " + text); Qt.exit(1); return; }
      for (const text of ["45%", "42%"]) if (has([summary], text)) { console.error("NPU detail leaked into summary: " + text); Qt.exit(1); return; }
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
        NOTCH_SERVICES_URL:
          new URL("../../shell/services", import.meta.url).href,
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
