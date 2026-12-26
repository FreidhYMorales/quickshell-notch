// Replays the npu-assistant service's contract examples (protocol v14).
// The fixtures are copies of npu-assistant's tests/contract/*.json: when the
// service bumps PROTOCOL_VERSION, copy them again and update the expectations.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import {
  initialView,
  presenceMessage,
  PROTOCOL_VERSION,
  reduce,
} from "../shell/logic/assistantState.mjs";
import {
  cancelMessage,
  initialTurn,
  reduceConversation,
  reduceTurn,
  requestMessage,
} from "../shell/logic/assistantConversation.mjs";
import {
  confirmMessage,
  reduceConfirm,
} from "../shell/logic/assistantConfirm.mjs";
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
  // The digest is shown by a later story (59): nothing changes yet.
  "consolidate.json": "idle",
  "consolidate-evict-battery-ok.json": "idle",
  "consolidated.json": "consolidated",
  "digest.json": "idle",
  "error-memory-unavailable.json": "memory_unavailable",
  "error-nothing-to-consolidate.json": "nothing_to_consolidate",
  "get_digest.json": "idle",
  "conversations.json": "idle",
  "delete_conversation.json": "idle",
  "done.json": "done",
  "done-without-memory.json": "done",
  "error.json": "starting",
  "error-big-model-failed.json": "big_model_failed",
  "error-big-model-refused.json": "big_model_refused",
  "error-foreign-model-loaded.json": "evict",
  "error-game-running.json": "game",
  "error-on-battery.json": "battery",
  "error-protocol-mismatch.json": "mismatch",
  "error-reloading.json": "reloading",
  "error-too-long.json": "too_long",
  "hello.json": "idle",
  "history.json": "idle",
  "list_conversations.json": "idle",
  "new_conversation.json": "idle",
  "presence.json": "idle",
  "request.json": "idle",
  "request-code.json": "idle",
  "request-code-evict.json": "idle",
  "request-anyway.json": "idle",
  "request-code-battery-ok.json": "idle",
  "resume.json": "idle",
  "state.json": "starting",
  "state-loading-qwen.json": "loading_qwen",
  "state-reloading.json": "reloading",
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
  assert.equal(names.length, 38);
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
  assert.equal(PROTOCOL_VERSION, 14);
  assert.equal(example("hello.json").protocol_version, PROTOCOL_VERSION);
});

test("the presence example is the message the notch sends when I am away", () => {
  assert.deepEqual(presenceMessage(true, true), example("presence.json"));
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

test("Esc with a question in flight sends what the cancel example shows, and nothing otherwise", () => {
  let turn = initialTurn();
  assert.equal(cancelMessage(turn), null);
  turn = reduceTurn(turn, { type: "asked", id: "r1", text: "¿qué es git?" });
  assert.deepEqual(cancelMessage(turn), example("cancel.json"));
  turn = reduceTurn(turn, { type: "token", id: "r1", text: "Un" });
  assert.deepEqual(cancelMessage(turn), example("cancel.json"));
  turn = reduceTurn(turn, {
    type: "done",
    id: "r1",
    device: "NPU",
    first_token_ms: 400,
  });
  assert.equal(cancelMessage(turn), null);
});

test("a question sends what the request examples show, in each mode", () => {
  assert.deepEqual(
    requestMessage("r1", "¿qué es un rebase interactivo?", "npu", false),
    example("request.json"),
  );
  assert.deepEqual(
    requestMessage(
      "r2",
      "escribe un parser de argumentos en Python",
      "code",
      false,
    ),
    example("request-code.json"),
  );
  assert.deepEqual(
    requestMessage(
      "r3",
      "escribe un parser de argumentos en Python",
      "code",
      true,
    ),
    example("request-code-evict.json"),
  );
});

test("an agreed game or battery question sends what its request example shows", () => {
  assert.deepEqual(
    requestMessage(
      "r4",
      "¿qué es un rebase interactivo?",
      "npu",
      false,
      true,
      false,
    ),
    example("request-anyway.json"),
  );
  assert.deepEqual(
    requestMessage(
      "r5",
      "escribe un parser de argumentos en Python",
      "code",
      false,
      false,
      true,
    ),
    example("request-code-battery-ok.json"),
  );
});

test("a refused or failed qwen3.6 keeps the service's reason to show", () => {
  assert.equal(
    reduce(initialView(), example("error-big-model-refused.json")).detail,
    "not enough memory: 12.0 GB available, 19.5 GB needed",
  );
  assert.equal(
    reduce(initialView(), example("error-big-model-failed.json")).detail,
    "<urlopen error [Errno 111] Connection refused>",
  );
});

test("another client's model asks to evict it; Enter re-sends the question with evict, Esc drops it", () => {
  const asked = requestMessage(
    "r2",
    "escribe un parser de argumentos en Python",
    "code",
    false,
  );
  const pending = reduceConfirm(null, {
    type: "refused",
    error: example("error-foreign-model-loaded.json"),
    request: asked,
  });
  assert.deepEqual(pending, {
    kind: "evict",
    models: "gpt-oss:20b",
    request: asked,
  });
  assert.deepEqual(
    confirmMessage(pending, "r3"),
    example("request-code-evict.json"),
  );
  assert.equal(reduceConfirm(pending, { type: "cancel" }), null);
});
