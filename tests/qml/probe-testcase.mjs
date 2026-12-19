import { test } from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

function run(name) {
  const result = spawnSync("qs", [
    "-p",
    fileURLToPath(new URL(`./${name}.qml`, import.meta.url)),
  ], {
    encoding: "utf8",
    timeout: 15000,
    env: Object.assign({}, process.env, {
      QT_QPA_PLATFORM: "wayland",
      NO_COLOR: "1",
      QS_DISABLE_CRASH_HANDLER: "1",
    }),
  });
  return { status: result.status, output: result.stdout + result.stderr };
}

test("a probe whose test QtTest aborts fails, saying so", () => {
  const { status, output } = run("probe-testcase-abort");
  assert.notEqual(status, 0, output);
  assert.match(output, /QtTest aborted/);
  assert.doesNotMatch(output, /aborted test went on/);
});

test("a probe whose checks pass still passes", () => {
  const { status, output } = run("probe-testcase-ok");
  assert.equal(status, 0, output);
  assert.match(output, /probe-testcase: checks passed/);
});
