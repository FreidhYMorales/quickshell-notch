// Replays the npu-assistant service's contract examples (protocol v5).
// The fixtures are copies of npu-assistant's tests/contract/*.json: when the
// service bumps PROTOCOL_VERSION, copy them again and update the expectations.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import {
  initialView,
  PROTOCOL_VERSION,
  reduce,
} from "../shell/logic/assistantState.mjs";
import { reduceConversation } from "../shell/logic/assistantConversation.mjs";
import { confirmMessage } from "../shell/logic/assistantConfirm.mjs";
import {
  initialList,
  reduceList,
  selectedConversation,
} from "../shell/logic/assistantList.mjs";

const DIR = new URL("./fixtures/assistant-contract/", import.meta.url);

const EXPECTED_STATUS = {
  "cancel.json": "idle",
  "cancelled.json": "idle",
  "clear_history.json": "idle",
  "conversations.json": "idle",
  "delete_conversation.json": "idle",
  "done.json": "done",
  "error.json": "starting",
  "error-protocol-mismatch.json": "mismatch",
  "hello.json": "idle",
  "history.json": "idle",
  "list_conversations.json": "idle",
  "new_conversation.json": "idle",
  "request.json": "idle",
  "resume.json": "idle",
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
  assert.equal(names.length, 16);
  for (const name of names) {
    const event = JSON.parse(readFileSync(new URL(name, DIR), "utf8"));
    assert.equal(
      reduce(initialView(), event).status,
      EXPECTED_STATUS[name],
      name,
    );
  }
});

function example(name) {
  return JSON.parse(readFileSync(new URL(name, DIR), "utf8"));
}

test("the client speaks the protocol version of the contract examples", () => {
  assert.equal(PROTOCOL_VERSION, 5);
  assert.equal(example("hello.json").protocol_version, PROTOCOL_VERSION);
});

test("the history example fills the conversation and new_conversation empties it", () => {
  const filled = reduceConversation([], example("history.json"));
  assert.deepEqual(filled, [
    { role: "user", text: "¿qué es un rebase?" },
    { role: "assistant", text: "Reescribe commits de una rama." },
  ]);
  assert.deepEqual(
    reduceConversation(filled, example("new_conversation.json")),
    [],
  );
});

test("the conversations example fills the list with its first row selected", () => {
  const list = reduceList(initialList(), example("conversations.json"));
  assert.deepEqual(selectedConversation(list), {
    id: 2,
    started_at: 1765890000.0,
    title: "¿qué es un rebase?",
  });
});

test("a confirmed delete or clear sends what the contract examples show", () => {
  assert.deepEqual(
    confirmMessage({ kind: "delete", id: 2, title: "¿qué es un rebase?" }),
    example("delete_conversation.json"),
  );
  assert.deepEqual(
    confirmMessage({ kind: "clear" }),
    example("clear_history.json"),
  );
});
