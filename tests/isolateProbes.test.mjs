import { test } from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const wrapper = fileURLToPath(
  new URL("../scripts/isolate-probes.sh", import.meta.url),
);

// A stand-in for the user's session: its runtime and state directories.
function session() {
  const root = mkdtempSync(join(tmpdir(), "isolate-session-"));
  return {
    root,
    runtime: join(root, "runtime"),
    state: join(root, "state"),
  };
}

function isolated(real, script) {
  spawnSync("mkdir", ["-p", real.runtime, real.state]);
  return spawnSync(wrapper, ["sh", "-c", script], {
    encoding: "utf8",
    env: Object.assign({}, process.env, {
      XDG_RUNTIME_DIR: real.runtime,
      XDG_STATE_HOME: real.state,
    }),
  });
}

test("the wrapper runs the command on fresh runtime and state directories it removes afterwards", () => {
  const real = session();
  try {
    const result = isolated(
      real,
      'test -d "$XDG_RUNTIME_DIR" && test -d "$XDG_STATE_HOME" && echo "$XDG_RUNTIME_DIR|$XDG_STATE_HOME"',
    );
    assert.equal(result.status, 0, result.stdout + result.stderr);
    const [runtime, state] = result.stdout.trim().split("|");
    assert.notEqual(runtime, real.runtime);
    assert.notEqual(state, real.state);
    assert.notEqual(runtime, state);
    assert.deepEqual([existsSync(runtime), existsSync(state)], [false, false]);
  } finally {
    rmSync(real.root, { recursive: true, force: true });
  }
});

test("the session's sockets stay reachable, the shell's own state does not", () => {
  const real = session();
  try {
    mkdirSync(join(real.runtime, "hypr", "abc"), { recursive: true });
    mkdirSync(join(real.runtime, "quickshell", "by-id"), { recursive: true });
    mkdirSync(join(real.runtime, "quickshell-notch"), { recursive: true });
    writeFileSync(join(real.runtime, "hypr", "abc", ".socket.sock"), "hypr");
    writeFileSync(join(real.runtime, "wayland-1"), "wayland");
    writeFileSync(join(real.runtime, "pipewire-0"), "pipewire");
    writeFileSync(join(real.runtime, "bus"), "bus");
    writeFileSync(
      join(real.runtime, "quickshell-notch", "caffeine.json"),
      '{"caffeine":true}',
    );
    const result = isolated(
      real,
      'cd "$XDG_RUNTIME_DIR" && LC_ALL=C && printf "%s " * && echo && ' +
        "cat wayland-1 pipewire-0 bus hypr/abc/.socket.sock",
    );
    assert.equal(result.status, 0, result.stdout + result.stderr);
    assert.deepEqual(result.stdout.split("\n").slice(0, 2), [
      "bus hypr pipewire-0 wayland-1 ",
      "waylandpipewirebushypr",
    ]);
  } finally {
    rmSync(real.root, { recursive: true, force: true });
  }
});
