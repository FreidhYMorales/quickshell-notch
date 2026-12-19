import { test } from "node:test";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";

test("resource view shows fixture-backed NPU maximum frequency", () => {
  const dir = mkdtempSync(join(tmpdir(), "notch-npu-max-"));
  const max = join(dir, "max-frequency"), qml = join(dir, "probe.qml");
  writeFileSync(max, "1200\n");
  writeFileSync(
    qml,
    `import QtQuick
import QtTest
import "${new URL(".", import.meta.url).href}"
import Quickshell
ShellRoot {
  id: root; property var target: null
  Timer { interval: 400; running: true; onTriggered: {
    const c = Qt.createComponent(Quickshell.env("NOTCH_CC_URL") + "/ControlCenterSurface.qml");
    if (c.status !== Component.Ready || !Quickshell.screens.length) { Qt.exit(2); return; }
    root.target = c.createObject(null, { screen: Quickshell.screens[0], open: true, view: "resources" });
  }}
  ProbeTestCase { name: "NpuMaxFrequency"; when: root.target !== null
    function has(items, value) { for (const item of items) if ((item.visible && item.text === value) || (item.children && has(item.children, value))) return true; return false; }
    function test_visible() {
      wait(1000);
      if (!has(root.target.content, "NPU maximum frequency") || !has(root.target.content, "1200 MHz")) { console.error("missing NPU maximum frequency 1200 MHz"); Qt.exit(1); return; }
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
        NOTCH_CC_URL:
          new URL("../../shell/notches/controlcenter", import.meta.url).href,
        NOTCH_SYSINFO_NPU_MAX_FREQUENCY: max,
        QT_QPA_PLATFORM: "wayland",
        QS_DISABLE_CRASH_HANDLER: "1",
      }),
    });
    if (result.status !== 0) throw new Error(result.stdout + result.stderr);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
