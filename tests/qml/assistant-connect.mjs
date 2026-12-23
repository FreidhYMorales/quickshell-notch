import { test } from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { rmSync } from "node:fs";
import { fileURLToPath } from "node:url";

const probe = fileURLToPath(
  new URL("./assistant-connect.qml", import.meta.url),
);

// The probe serves its own socket (never the real service's): under
// isolate-probes the runtime dir is a fresh one, removed afterwards.
test("on every connection the client says hello, then where the owner stands", () => {
  const socket =
    `${process.env.XDG_RUNTIME_DIR}/probe-assistant-${process.pid}.sock`;
  try {
    const result = spawnSync("qs", ["-p", probe], {
      encoding: "utf8",
      timeout: 20000,
      env: Object.assign({}, process.env, {
        NOTCH_ASSISTANT_SOCKET: socket,
        NOTCH_SERVICES_URL:
          new URL("../../shell/services", import.meta.url).href,
        QT_QPA_PLATFORM: "wayland",
        NO_COLOR: "1",
        QS_DISABLE_CRASH_HANDLER: "1",
      }),
    });
    const output = result.stdout + result.stderr;
    assert.equal(result.signal, null, output.slice(-2000));
    assert.equal(result.status, 0, output.slice(-2000));
    assert.match(
      output,
      /assistant connect: hello and presence on connect and after a reconnect/,
    );
  } finally {
    rmSync(socket, { force: true });
  }
});
