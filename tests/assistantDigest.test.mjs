// Assistant mode: "/digest" shows the consolidation digest (npu-assistant
// story 59, protocol v14).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { commandFor } from "../shell/logic/assistantConversation.mjs";
import {
  digestRequest,
  digestRows,
  digestStatus,
} from "../shell/logic/assistantDigest.mjs";

const DIR = new URL("./fixtures/assistant-contract/", import.meta.url);

function fixture(name) {
  return JSON.parse(readFileSync(new URL(name, DIR), "utf8"));
}

test("/digest is a command, and its message is the service's get_digest", () => {
  assert.equal(commandFor("/digest"), "digest");
  assert.equal(commandFor(" /digest  "), "digest");
  assert.deepEqual(digestRequest(), fixture("get_digest.json"));
});

const WORDS = {
  today: "hoy",
  yesterday: "ayer",
  running: "en curso",
  aborted: "abortada",
  finished: "terminada",
  counts: "%1 promovidas, %2 descartadas",
  none: "todavía no hay consolidaciones",
};
const seconds = (date) => date.getTime() / 1000;

test("each run reads as its day and time, outcome, promoted titles and discarded count", () => {
  const now = new Date(2026, 11, 26, 16, 0);
  const runs = fixture("digest.json").runs; // running, aborted, finished
  runs[0].started_at = seconds(new Date(2026, 11, 26, 14, 30));
  runs[1].started_at = seconds(new Date(2026, 11, 25, 22, 10));
  runs[2].started_at = seconds(new Date(2026, 11, 12, 8, 0));
  assert.deepEqual(digestRows(runs, now, WORDS), [
    { heading: "hoy 14:30 · en curso", titles: [] },
    {
      heading: "ayer 22:10 · abortada · 1 promovidas, 2 descartadas",
      titles: ["Usa Hyprland"],
    },
    {
      heading: "12/12 08:00 · terminada · 2 promovidas, 12 descartadas",
      titles: ["Prefiere respuestas cortas", "Entrega el informe el viernes"],
    },
  ]);
});

test("with no runs yet, one row says so", () => {
  assert.deepEqual(digestRows([], new Date(2026, 11, 26), WORDS), [
    { heading: "todavía no hay consolidaciones", titles: [] },
  ]);
});

const STATUS_WORDS = {
  runningNow: "consolidación en curso",
  lastAborted: "la última consolidación se abortó",
};

for (
  const [name, outcomes, expected] of [
    ["running", ["running", "aborted", "finished"], "consolidación en curso"],
    ["aborted", ["aborted", "finished"], "la última consolidación se abortó"],
    ["finished", ["finished", "aborted"], ""],
    ["none", [], ""],
  ]
) {
  test(`the top line follows the newest run: ${name}`, () => {
    const runs = outcomes.map((outcome) => ({
      started_at: 0,
      outcome: outcome,
      promoted: [],
      discarded: 0,
    }));
    assert.equal(digestStatus(runs, STATUS_WORDS), expected);
  });
}
