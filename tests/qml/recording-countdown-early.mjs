import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { runTrayProbe } from "./run-tray.mjs";

test("early countdown wake-ups never start capture before five seconds", () => {
  const dir = mkdtempSync(join(tmpdir(), "notch-countdown-early-"));
  try {
    writeFileSync(
      join(dir, "gpu-screen-recorder"),
      `#!/usr/bin/python3
import os, sys, time
if '-write-first-frame-ts' in sys.argv:
    open(sys.argv[sys.argv.index('-o') + 1] + '.ts', 'w').write('123 456\\n')
open(os.environ['CAPTURE_LOG'], 'w').write(str(int(time.time() * 1000)))
time.sleep(10)
`,
      { mode: 0o755 },
    );
    const result = runTrayProbe("./recording-countdown-early.qml", {
      PATH: `${dir}:${process.env.PATH}`,
      CAPTURE_LOG: join(dir, "capture.log"),
      QS_RECORDINGS_DIR: dir,
      NOTCH_SERVICES_URL: new URL("../../shell/services", import.meta.url).href,
    });
    const output = result.stdout + result.stderr;
    assert.equal(result.status, 0, output);
    const began = /countdown early: began (\d+)/.exec(output);
    assert.ok(began, output);
    const started = Number(readFileSync(join(dir, "capture.log"), "utf8"));
    assert.ok(
      started - Number(began[1]) >= 5000,
      "capture started after " + (started - Number(began[1])) + " ms",
    );
    assert.match(output, /countdown early: digits 5,4,3,2,1,0/);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
