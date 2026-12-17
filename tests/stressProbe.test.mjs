import { test } from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import {
  chmodSync,
  existsSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const stress = fileURLToPath(
  new URL("../scripts/stress-probe.sh", import.meta.url),
);

// A stand-in probe: counts its runs, fails on the run numbered `failOn`, and
// records whether the load the harness started was alive while it ran.
function fakeProbe(dir, failOn) {
  const probe = join(dir, "probe");
  writeFileSync(
    probe,
    `#!/bin/sh
n=$(( $(cat "${dir}/runs" 2>/dev/null || echo 0) + 1 ))
echo "$n" >"${dir}/runs"
alive=0
for pid in $STRESS_PROBE_LOAD_PIDS; do kill -0 "$pid" 2>/dev/null && alive=$((alive + 1)); done
echo "$alive" >>"${dir}/alive"
[ "$n" -ne ${failOn} ]
`,
  );
  chmodSync(probe, 0o755);
  return probe;
}

function run(failOn) {
  const dir = mkdtempSync(join(tmpdir(), "stress-probe-"));
  try {
    const result = spawnSync(stress, ["3", fakeProbe(dir, failOn)], {
      encoding: "utf8",
      timeout: 20000,
    });
    const read = (name) =>
      existsSync(join(dir, name))
        ? readFileSync(join(dir, name), "utf8").trim()
        : "";
    return { result, runs: read("runs"), alive: read("alive").split("\n") };
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

test("the stress harness reports how many runs failed under load", () => {
  const { result, runs, alive } = run(2);
  assert.notEqual(result.status, 0);
  assert.equal(runs, "3");
  assert.match(result.stdout, /stress-probe: 1 of 3 runs failed/);
  assert.ok(alive.every((n) => Number(n) > 0), alive.join(","));
});

test("the stress harness passes when every run passes", () => {
  const { result, runs } = run(0);
  assert.equal(result.status, 0, result.stdout + result.stderr);
  assert.equal(runs, "3");
  assert.match(result.stdout, /stress-probe: 0 of 3 runs failed/);
});
