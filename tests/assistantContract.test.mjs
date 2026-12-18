// Replays the npu-assistant service's contract examples (protocol v1).
// The fixtures are copies of npu-assistant's tests/contract/*.json: when the
// service bumps PROTOCOL_VERSION, copy them again and update the expectations.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { initialView, reduce } from "../shell/logic/assistantState.mjs";

const DIR = new URL("./fixtures/assistant-contract/", import.meta.url);

const EXPECTED_STATUS = {
  "done.json": "done",
  "error.json": "starting",
  "error-protocol-mismatch.json": "mismatch",
  "hello.json": "idle",
  "request.json": "idle",
  "state.json": "starting",
  "token.json": "answering",
};

test("every contract example has an expected status", () => {
  assert.deepEqual(
    readdirSync(DIR).sort(),
    Object.keys(EXPECTED_STATUS).sort(),
  );
});

test("each contract example reduces to its expected status", () => {
  const names = Object.keys(EXPECTED_STATUS);
  assert.equal(names.length, 7);
  for (const name of names) {
    const event = JSON.parse(readFileSync(new URL(name, DIR), "utf8"));
    assert.equal(
      reduce(initialView(), event).status,
      EXPECTED_STATUS[name],
      name,
    );
  }
});
