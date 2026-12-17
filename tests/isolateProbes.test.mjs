import { test } from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, rmSync } from "node:fs";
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
