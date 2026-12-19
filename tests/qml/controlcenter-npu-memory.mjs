import { test } from "node:test";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";

test("resource view shows fixture-backed NPU memory utilization", () => {
  const dir = mkdtempSync(join(tmpdir(), "notch-npu-memory-"));
  const memory = join(dir, "memory-utilization"), qml = join(dir, "probe.qml");
  writeFileSync(memory, "42\n");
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
  ProbeTestCase { name: "NpuMemoryUtilization"; when: root.target !== null
    function has(items, value) { for (const item of items) if ((item.visible && item.text === value) || (item.children && has(item.children, value))) return true; return false; }
    function test_visible() {
      wait(1000);
      if (!has(root.target.content, "NPU memory utilization") || !has(root.target.content, "42%")) { console.error("missing NPU memory utilization 42%"); Qt.exit(1); return; }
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
        NOTCH_SYSINFO_NPU_MEMORY_UTILIZATION: memory,
        QT_QPA_PLATFORM: "wayland",
        QS_DISABLE_CRASH_HANDLER: "1",
      }),
    });
    if (result.status !== 0) throw new Error(result.stdout + result.stderr);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
