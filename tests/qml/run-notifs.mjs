import { spawnSync } from "node:child_process";
import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  writeFileSync,
} from "node:fs";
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
// `send` ([app, summary, body]) is posted by notify-send, like an app would,
// one second after the shell starts.
const script = `
qs -p "$1" &
shell=$!
if [ -n "$2" ]; then
  sleep 1
  notify-send -a "$2" "$3" "$4"
fi
wait "$shell"
`;

export function runNotifsProbe(probe, dir, extraEnv = {}, send = []) {
  const wayland = join(
    process.env.XDG_RUNTIME_DIR,
    process.env.WAYLAND_DISPLAY,
  );
  return spawnSync("dbus-run-session", [
    `--config-file=${path("./test-bus.conf")}`,
    "--",
    "sh",
    "-c",
    script,
    "notifs-probe",
    path(probe),
    ...send,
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
        XDG_STATE_HOME: join(dir, "state"),
        WAYLAND_DISPLAY: wayland,
        NOTCH_SERVICES_URL: new URL("../../shell/services", import.meta.url)
          .href,
        NOTCH_CENTER_URL: new URL("../../shell/notches/center", import.meta.url)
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

// The saved history file, as plain records, or null when there is none.
export function savedHistory(dir) {
  const file = join(dir, "quickshell-notch", "notifs.json");
  return existsSync(file) ? JSON.parse(readFileSync(file, "utf8")) : null;
}

// Saves a Do Not Disturb choice in the state directory the probe uses.
export function saveDnd(dir, text) {
  const notch = join(dir, "state", "quickshell-notch");
  mkdirSync(notch, { recursive: true });
  writeFileSync(join(notch, "dnd.json"), text);
}

// Saves a caffeine choice in the runtime directory the probe uses.
export function saveCaffeine(dir, text) {
  const notch = join(dir, "quickshell-notch");
  mkdirSync(notch, { recursive: true });
  writeFileSync(join(notch, "caffeine.json"), text);
}
