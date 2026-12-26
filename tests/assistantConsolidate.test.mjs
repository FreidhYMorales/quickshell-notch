// Assistant mode: "/consolidate" runs consolidation now (npu-assistant story 58,
// protocol v14).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import {
  commandFor,
  consolidateMessage,
} from "../shell/logic/assistantConversation.mjs";

const DIR = new URL("./fixtures/assistant-contract/", import.meta.url);

function fixture(name) {
  return JSON.parse(readFileSync(new URL(name, DIR), "utf8"));
}

test("/consolidate is a command, and its message is the service's consolidate", () => {
  assert.equal(commandFor("/consolidate"), "consolidate");
  assert.equal(commandFor("  /consolidate "), "consolidate");
  assert.deepEqual(consolidateMessage("c1"), fixture("consolidate.json"));
  assert.deepEqual(
    consolidateMessage("c2", true, true),
    fixture("consolidate-evict-battery-ok.json"),
  );
});
