import { test } from "node:test";
import assert from "node:assert/strict";
import {
  commandFor,
  reduceConversation,
} from "../shell/logic/assistantConversation.mjs";

test("the service's history fills the conversation shown above the answer", () => {
  const messages = [
    { role: "user", text: "¿qué es un rebase?" },
    { role: "assistant", text: "Reescribe commits de una rama." },
  ];
  assert.deepEqual(
    reduceConversation([], { type: "history", messages: messages }),
    messages,
  );
  assert.deepEqual(
    reduceConversation([{ role: "user", text: "viejo" }], {
      type: "history",
      messages: [],
    }),
    [],
  );
});

test("a question and its streamed answer are added at the end of the conversation", () => {
  let messages = [
    { role: "user", text: "¿qué es un rebase?" },
    { role: "assistant", text: "Reescribe commits de una rama." },
  ];
  for (
    const event of [
      { type: "asked", text: "¿y un merge?" },
      { type: "token", id: "q2", text: "Une" },
      { type: "token", id: "q2", text: " ramas." },
      { type: "done", id: "q2", device: "NPU", first_token_ms: 400 },
    ]
  ) messages = reduceConversation(messages, event);
  assert.deepEqual(messages, [
    { role: "user", text: "¿qué es un rebase?" },
    { role: "assistant", text: "Reescribe commits de una rama." },
    { role: "user", text: "¿y un merge?" },
    { role: "assistant", text: "Une ramas." },
  ]);
});

test("only the whole text /new is the new-conversation command", () => {
  assert.equal(commandFor("/new"), "new");
  assert.equal(commandFor("  /new "), "new");
  assert.equal(commandFor("/new algo"), null);
  assert.equal(commandFor("/nueva"), null);
  assert.equal(commandFor("¿qué hace /new?"), null);
});

test("a new conversation empties the conversation shown", () => {
  assert.deepEqual(
    reduceConversation([{ role: "user", text: "¿qué es git?" }], {
      type: "new_conversation",
    }),
    [],
  );
});

test("only the whole text /clear is the clear command", () => {
  assert.equal(commandFor("/clear"), "clear");
  assert.equal(commandFor(" /clear  "), "clear");
  assert.equal(commandFor("/clear todo"), null);
});
