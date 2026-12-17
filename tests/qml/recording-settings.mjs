import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, extname, join } from "node:path";
import { runTrayProbe } from "./run-tray.mjs";
import { tmpdir } from "node:os";

test("capture uses full screen, system audio and an MP4 output", () => {
  const dir = mkdtempSync(join(tmpdir(), "notch-settings-"));
  try {
    writeFileSync(
      join(dir, "gpu-screen-recorder"),
      `#!/usr/bin/python3
import json, os, signal, sys, time
signal.signal(signal.SIGINT, lambda *_: sys.exit(0))
if '-write-first-frame-ts' in sys.argv:
    open(sys.argv[sys.argv.index('-o') + 1] + '.ts', 'w').write('123 456\\n')
open(os.environ['CAPTURE_LOG'], 'w').write(json.dumps(sys.argv[1:]))
time.sleep(10)
`,
      { mode: 0o755 },
    );
    const result = runTrayProbe("./recording-service.qml", {
      PATH: `${dir}:${process.env.PATH}`,
      CAPTURE_LOG: join(dir, "arguments.json"),
      QS_RECORDINGS_DIR: dir,
      NOTCH_SERVICES_URL: new URL("../../shell/services", import.meta.url).href,
    });
    assert.equal(result.status, 0, result.stdout + result.stderr);
    const args = JSON.parse(readFileSync(join(dir, "arguments.json"), "utf8"));
    assert.equal(args.length, 10);
    assert.deepEqual(args.slice(0, 7), [
      "-w",
      "screen",
      "-a",
      "default_output",
      "-c",
      "mp4",
      "-o",
    ]);
    assert.notEqual(dirname(args[7]), dir);
    assert.equal(dirname(dirname(args[7])), dir);
    assert.equal(extname(args[7]), ".mp4");
    assert.deepEqual(args.slice(8), ["-write-first-frame-ts", "yes"]);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
