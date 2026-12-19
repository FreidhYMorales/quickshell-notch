import { test } from "node:test";
import assert from "node:assert/strict";
import { spawn, spawnSync } from "node:child_process";
import {
  chmodSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  symlinkSync,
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

function isolated(real, script, extraEnv = {}) {
  spawnSync("mkdir", ["-p", real.runtime, real.state]);
  return spawnSync(wrapper, ["sh", "-c", script], {
    encoding: "utf8",
    env: Object.assign({}, process.env, {
      XDG_RUNTIME_DIR: real.runtime,
      XDG_STATE_HOME: real.state,
    }, extraEnv),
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

test("every hidden entry of the session is linked, the shell's own directories are not", () => {
  const real = session();
  try {
    mkdirSync(join(real.runtime, "quickshell"), { recursive: true });
    mkdirSync(join(real.runtime, "quickshell-notch"), { recursive: true });
    for (const name of [".socket", "..x", "...y"]) {
      writeFileSync(join(real.runtime, name), name);
    }
    const result = isolated(
      real,
      'cd "$XDG_RUNTIME_DIR" && for f in .socket ..x ...y quickshell quickshell-notch; do ' +
        'if [ -L "$f" ]; then printf "%s=%s " "$f" "$(cat "$f" 2>/dev/null)"; ' +
        'else printf "%s=missing " "$f"; fi; done',
    );
    assert.equal(result.status, 0, result.stdout + result.stderr);
    assert.equal(
      result.stdout,
      ".socket=.socket ..x=..x ...y=...y quickshell=missing quickshell-notch=missing ",
    );
  } finally {
    rmSync(real.root, { recursive: true, force: true });
  }
});

// Runs the wrapper in its own process group, as a terminal would, and sends
// the group `signal` once the command has started; resolves with how the
// wrapper ended and the temporary runtime directory it had made.
function interrupted(real, signal) {
  spawnSync("mkdir", ["-p", real.runtime, real.state]);
  return new Promise((resolve, reject) => {
    const child = spawn(
      wrapper,
      ["sh", "-c", 'echo "$XDG_RUNTIME_DIR"; exec sleep 30'],
      {
        detached: true,
        env: Object.assign({}, process.env, {
          XDG_RUNTIME_DIR: real.runtime,
          XDG_STATE_HOME: real.state,
        }),
      },
    );
    let runtime = "";
    const timer = setTimeout(() => {
      process.kill(-child.pid, "SIGKILL");
      reject(new Error("the wrapper did not stop after " + signal));
    }, 10000);
    child.stdout.on("data", (data) => {
      if (runtime) {
        return;
      }
      runtime = data.toString().trim();
      process.kill(-child.pid, signal);
    });
    child.on("close", (code, sig) => {
      clearTimeout(timer);
      resolve({ code, sig, runtime });
    });
  });
}

for (const signal of ["SIGINT", "SIGTERM"]) {
  test(`an interrupted wrapper (${signal}) removes its directories and does not succeed`, async () => {
    const real = session();
    try {
      const { code, sig, runtime } = await interrupted(real, signal);
      assert.notEqual(runtime, "");
      assert.ok(code !== 0 || sig !== null, `code ${code}, signal ${sig}`);
      assert.equal(existsSync(runtime), false, runtime);
      assert.equal(existsSync(join(runtime, "..")), false, runtime + "/..");
    } finally {
      rmSync(real.root, { recursive: true, force: true });
    }
  });
}

// The probes' `qs`, standing in for the real one: it reports how it was run.
function fakeQs(real) {
  const bin = join(real.root, "bin");
  mkdirSync(bin);
  writeFileSync(
    join(bin, "qs"),
    '#!/bin/sh\necho "real qs: $*"\n',
  );
  chmodSync(join(bin, "qs"), 0o755);
  return { PATH: bin + ":" + process.env.PATH };
}

test("qs runs inside the wrapper, but never on the real runtime or state directory", () => {
  const real = session();
  try {
    mkdirSync(join(real.runtime, "hypr"), { recursive: true });
    writeFileSync(join(real.runtime, "hypr", "socket"), "hypr");
    const path = fakeQs(real);

    const fine = isolated(real, "qs -p probe-a.qml", path);
    assert.equal(fine.status, 0, fine.stdout + fine.stderr);
    assert.equal(fine.stdout, "real qs: -p probe-a.qml\n");

    const onRuntime = isolated(
      real,
      `XDG_RUNTIME_DIR="${real.runtime}" qs -p probe-b.qml`,
      path,
    );
    assert.notEqual(onRuntime.status, 0);
    assert.equal(onRuntime.stdout, "");
    assert.match(onRuntime.stderr, /real runtime directory.*probe-b\.qml/);

    const onState = isolated(
      real,
      `XDG_STATE_HOME="${real.state}" qs -p probe-c.qml`,
      path,
    );
    assert.notEqual(onState.status, 0);
    assert.equal(onState.stdout, "");
    assert.match(onState.stderr, /real state directory.*probe-c\.qml/);

    // Removing the isolated directory never follows its links into the
    // session.
    assert.equal(
      readFileSync(join(real.runtime, "hypr", "socket"), "utf8"),
      "hypr",
    );
  } finally {
    rmSync(real.root, { recursive: true, force: true });
  }
});

test("qs is refused on the real directories however a probe spells them", () => {
  const real = session();
  try {
    const path = fakeQs(real);
    spawnSync("mkdir", [
      "-p",
      real.runtime,
      real.state,
      join(real.root, "sub"),
    ]);
    symlinkSync(real.runtime, join(real.root, "runtime-link"));
    symlinkSync(real.state, join(real.root, "state-link"));
    const spellings = (dir, link) => [
      dir + "/",
      join(real.root, ".") + "/" + dir.split("/").pop(),
      join(real.root, "sub") + "/../" + dir.split("/").pop(),
      link,
    ];
    for (
      const [variable, dir, link, words] of [
        [
          "XDG_RUNTIME_DIR",
          real.runtime,
          join(real.root, "runtime-link"),
          "runtime",
        ],
        ["XDG_STATE_HOME", real.state, join(real.root, "state-link"), "state"],
      ]
    ) {
      for (const spelling of spellings(dir, link)) {
        const result = isolated(
          real,
          `${variable}="${spelling}" qs -p probe-d.qml`,
          path,
        );
        assert.equal(result.status, 97, variable + "=" + spelling);
        assert.equal(result.stdout, "", variable + "=" + spelling);
        assert.match(
          result.stderr,
          new RegExp("real " + words + " directory.*probe-d\\.qml"),
          variable + "=" + spelling,
        );
      }
    }
  } finally {
    rmSync(real.root, { recursive: true, force: true });
  }
});

test("qs is refused on a real state directory that does not exist yet", () => {
  const real = session();
  try {
    const path = fakeQs(real);
    const missing = join(real.root, "missing", "state");
    const result = isolated(
      real,
      `XDG_STATE_HOME="${missing}/" qs -p probe-e.qml`,
      Object.assign({ XDG_STATE_HOME: missing }, path),
    );
    assert.equal(result.status, 97, result.stdout + result.stderr);
    assert.equal(result.stdout, "");
    assert.match(result.stderr, /real state directory.*probe-e\.qml/);
    assert.equal(existsSync(missing), false);
  } finally {
    rmSync(real.root, { recursive: true, force: true });
  }
});

const repo = fileURLToPath(new URL("..", import.meta.url));

test("make smoke starts qs away from the real runtime and state directories", () => {
  const real = session();
  try {
    spawnSync("mkdir", ["-p", real.runtime, real.state]);
    const bin = join(real.root, "bin");
    const log = join(real.root, "qs.log");
    mkdirSync(bin);
    writeFileSync(
      join(bin, "qs"),
      `#!/bin/sh\necho "$XDG_RUNTIME_DIR|$XDG_STATE_HOME" >"${log}"\n`,
    );
    chmodSync(join(bin, "qs"), 0o755);
    const env = Object.assign({}, process.env, {
      PATH: bin + ":" + process.env.PATH,
      XDG_RUNTIME_DIR: real.runtime,
      XDG_STATE_HOME: real.state,
    });
    delete env.MAKEFLAGS;
    delete env.MAKELEVEL;
    const result = spawnSync("make", ["--no-print-directory", "smoke"], {
      cwd: repo,
      encoding: "utf8",
      env,
      timeout: 20000,
    });
    assert.equal(result.status, 0, result.stdout + result.stderr);
    const [runtime, state] = readFileSync(log, "utf8").trim().split("|");
    assert.notEqual(runtime, real.runtime);
    assert.notEqual(state, real.state);
  } finally {
    rmSync(real.root, { recursive: true, force: true });
  }
});

test("make qml-test runs its probes through the wrapper", () => {
  const result = spawnSync("make", ["--no-print-directory", "-n", "qml-test"], {
    cwd: repo,
    encoding: "utf8",
  });
  assert.equal(result.status, 0, result.stderr);
  const first = result.stdout.split("\n").find((line) => line.trim() !== "");
  assert.match(first, /^scripts\/isolate-probes\.sh /);
});

test("the wrapper runs the command on fresh config and cache directories it removes afterwards", () => {
  const real = session();
  try {
    const config = join(real.root, "config");
    const cache = join(real.root, "cache");
    mkdirSync(join(config, "matugen"), { recursive: true });
    writeFileSync(join(config, "matugen", "colors.json"), "palette");
    mkdirSync(join(cache, "quickshell"), { recursive: true });
    writeFileSync(join(cache, "quickshell", "frame.png"), "frame");
    const result = isolated(
      real,
      'test -d "$XDG_CONFIG_HOME" && test -d "$XDG_CACHE_HOME" && ' +
        'test ! -e "$XDG_CONFIG_HOME/matugen/colors.json" && ' +
        'echo changed >"$XDG_CONFIG_HOME/colors.json" && ' +
        'echo changed >"$XDG_CACHE_HOME/frame.png" && ' +
        'echo "$XDG_CONFIG_HOME|$XDG_CACHE_HOME"',
      { XDG_CONFIG_HOME: config, XDG_CACHE_HOME: cache },
    );
    assert.equal(result.status, 0, result.stdout + result.stderr);
    const [fresh, freshCache] = result.stdout.trim().split("|");
    assert.notEqual(fresh, config);
    assert.notEqual(freshCache, cache);
    assert.notEqual(fresh, freshCache);
    assert.deepEqual([existsSync(fresh), existsSync(freshCache)], [
      false,
      false,
    ]);
    assert.equal(
      readFileSync(join(config, "matugen", "colors.json"), "utf8"),
      "palette",
    );
    assert.equal(
      readFileSync(join(cache, "quickshell", "frame.png"), "utf8"),
      "frame",
    );
  } finally {
    rmSync(real.root, { recursive: true, force: true });
  }
});

test("qs is refused on the real config or cache directory however a probe spells it, or when it clears the variable", () => {
  const real = session();
  try {
    const path = fakeQs(real);
    const home = join(real.root, "home");
    const config = join(home, ".config");
    const cache = join(home, ".cache");
    spawnSync("mkdir", ["-p", config, cache, join(real.root, "sub")]);
    symlinkSync(config, join(real.root, "config-link"));
    symlinkSync(cache, join(real.root, "cache-link"));
    const env = Object.assign({
      HOME: home,
      XDG_CONFIG_HOME: config,
      XDG_CACHE_HOME: cache,
    }, path);
    for (
      const [variable, dir, link, words] of [
        ["XDG_CONFIG_HOME", config, join(real.root, "config-link"), "config"],
        ["XDG_CACHE_HOME", cache, join(real.root, "cache-link"), "cache"],
      ]
    ) {
      const probes = [
        `${variable}="${dir}/" qs -p probe-f.qml`,
        `${variable}="${home}/./${dir.split("/").pop()}" qs -p probe-f.qml`,
        `${variable}="${home}/../home/${
          dir.split("/").pop()
        }" qs -p probe-f.qml`,
        `${variable}="${link}" qs -p probe-f.qml`,
        `unset ${variable}; qs -p probe-f.qml`,
      ];
      for (const probe of probes) {
        const result = isolated(real, probe, env);
        assert.equal(result.status, 97, probe + "\n" + result.stderr);
        assert.equal(result.stdout, "", probe);
        assert.match(
          result.stderr,
          new RegExp("real " + words + " directory.*probe-f\\.qml"),
          probe,
        );
      }
    }
  } finally {
    rmSync(real.root, { recursive: true, force: true });
  }
});
