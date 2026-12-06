import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const path = (name) => fileURLToPath(new URL(name, import.meta.url));

// A fresh runtime directory, optionally holding a saved notification
// history.
export function runtimeDir(saved) {
  const dir = mkdtempSync(join(tmpdir(), "notch-notifs-"));
  if (saved !== undefined) {
    mkdirSync(join(dir, "quickshell-notch"));
    writeFileSync(join(dir, "quickshell-notch", "notifs.json"), saved);
  }
  return dir;
}

// Runs a notifications probe as the real shell would (no smoke mode) on a
// private DBus session, with `dir` as its runtime directory. Wayland is
// reached by the absolute socket path, since the runtime directory moved.
export function runNotifsProbe(probe, dir, extraEnv = {}) {
  const wayland = join(
    process.env.XDG_RUNTIME_DIR,
    process.env.WAYLAND_DISPLAY,
  );
  return spawnSync("dbus-run-session", [
    `--config-file=${path("./test-bus.conf")}`,
    "--",
    "qs",
    "-p",
    path(probe),
  ], {
    encoding: "utf8",
    timeout: 15000,
    env: Object.assign(
      {},
      process.env,
      {
        NOTCH_SMOKE: "0",
        QT_QPA_PLATFORM: "wayland",
        NO_COLOR: "1",
        XDG_RUNTIME_DIR: dir,
        WAYLAND_DISPLAY: wayland,
        NOTCH_SERVICES_URL: new URL("../../shell/services", import.meta.url)
          .href,
      },
      extraEnv,
      { QS_DISABLE_CRASH_HANDLER: "1" },
    ),
  });
}

// The `<tag>: ` lines a probe printed, without the tag.
export function probeLines(result, tag) {
  const out = result.stdout + result.stderr;
  const lines = [];
  for (const line of out.split("\n")) {
    const at = line.indexOf(tag + ": ");
    if (at >= 0) lines.push(line.slice(at + tag.length + 2));
  }
  return lines;
}
