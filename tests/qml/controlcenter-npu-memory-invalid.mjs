import { test } from "node:test";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";

test("empty NPU memory source shows invalid status", () => {
  const dir = mkdtempSync(join(tmpdir(), "notch-npu-invalid-"));
  const memory = join(dir, "memory"),
    qml = join(dir, "probe.qml"),
    visual = new URL("./visual.mjs", import.meta.url).pathname;
  writeFileSync(memory, "");
  writeFileSync(
    qml,
    `import QtQuick
import QtTest
import "${new URL(".", import.meta.url).href}"
import Quickshell
import "${visual}" as Visual
ShellRoot {
  id: root; property var target: null
  Timer { interval: 400; running: true; onTriggered: {
    const c = Qt.createComponent(Quickshell.env("NOTCH_CC_URL") + "/ControlCenterSurface.qml");
    if (c.status !== Component.Ready || !Quickshell.screens.length) { Qt.exit(2); return; }
    root.target = c.createObject(null, { screen: Quickshell.screens[0], open: true, view: "resources" });
  }}
  ProbeTestCase { name: "NpuMemoryInvalid"; when: root.target !== null
    function test_visible() {
      wait(1000);
      const row = Visual.findText(root.target.content, "NPU memory utilization");
      if (!row || !Visual.findText(row.parent.children, "Invalid reading")) { console.error("empty NPU memory source must show Invalid reading"); Qt.exit(1); return; }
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
    rmSync(qml, { force: true });
    rmSync(dir, { recursive: true, force: true });
  }
});
