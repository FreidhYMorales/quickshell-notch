// Assistant mode: "/digest" shows the consolidation digest (npu-assistant
// story 59, protocol v14).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { commandFor } from "../shell/logic/assistantConversation.mjs";
import { digestRequest } from "../shell/logic/assistantDigest.mjs";

const DIR = new URL("./fixtures/assistant-contract/", import.meta.url);

function fixture(name) {
  return JSON.parse(readFileSync(new URL(name, DIR), "utf8"));
}

test("/digest is a command, and its message is the service's get_digest", () => {
  assert.equal(commandFor("/digest"), "digest");
  assert.equal(commandFor(" /digest  "), "digest");
  assert.deepEqual(digestRequest(), fixture("get_digest.json"));
});
