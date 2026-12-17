import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { runTrayProbe } from "./run-tray.mjs";
import { tmpdir } from "node:os";

test("starting recording shows the notch indicator", () => {
  const dir = mkdtempSync(join(tmpdir(), "notch-toggle-"));
  try {
    writeFileSync(
      join(dir, "gpu-screen-recorder"),
      "#!/usr/bin/python3\nimport signal,sys,time\nsignal.signal(signal.SIGINT, lambda *_: exit(0))\nif '-write-first-frame-ts' in sys.argv: open(sys.argv[sys.argv.index('-o') + 1] + '.ts', 'w').write('123 456\\n')\ntime.sleep(10)\n",
      { mode: 0o755 },
    );
    const result = runTrayProbe("./recording-toggle.qml", {
      PATH: `${dir}:${process.env.PATH}`,
      QS_RECORDINGS_DIR: dir,
      NOTCH_TEST_SURFACE: new URL(
        "../../shell/notches/controlcenter/ControlCenterSurface.qml",
        import.meta.url,
      ).href,
      NOTCH_TEST_IDLE:
        new URL("../../shell/notches/center/CenterIdle.qml", import.meta.url)
          .href,
    });
    assert.equal(result.status, 0, result.stdout + result.stderr);
    assert.match(
      result.stdout + result.stderr,
      /recording start: red dot visible/,
    );
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
