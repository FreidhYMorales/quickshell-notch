import { test } from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const probe = fileURLToPath(
  new URL("./assistant-digest.qml", import.meta.url),
);

test("/digest shows the digest in the conversation's place, and Esc brings the conversation back", () => {
  const result = spawnSync("qs", ["-p", probe], {
    encoding: "utf8",
    timeout: 20000,
    env: Object.assign({}, process.env, {
      NOTCH_SMOKE: "1",
      NOTCH_CENTER_URL:
        new URL("../../shell/notches/center", import.meta.url).href,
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
    /assistant digest: shown in the conversation's place, closed by Esc/,
  );
});
