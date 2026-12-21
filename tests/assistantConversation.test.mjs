import { test } from "node:test";
import assert from "node:assert/strict";
import {
  cancelMessage,
  commandFor,
  initialTurn,
  reduceConversation,
  reduceTurn,
} from "../shell/logic/assistantConversation.mjs";
import { initialView, reduce } from "../shell/logic/assistantState.mjs";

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

test("Ctrl+N mid-answer clears the screen once the answer is done, and at once otherwise", () => {
  let turn = initialTurn();
  const clears = [];
  for (
    const event of [
      { type: "asked", text: "¿qué es un rebase?" },
      { type: "new_requested" },
      { type: "token", id: "q1", text: "Reescribe" },
      { type: "new_requested" },
      { type: "token", id: "q1", text: " commits." },
      { type: "done", id: "q1", device: "NPU", first_token_ms: 400 },
      { type: "state", state: "idle" },
      { type: "new_requested" },
    ]
  ) {
    turn = reduceTurn(turn, event);
    clears.push(turn.clear);
  }
  assert.deepEqual(clears, [
    false,
    false,
    false,
    false,
    false,
    true,
    false,
    true,
  ]);
});

test("a new conversation asked for mid-answer also clears when the answer ends in an error or a lost connection", () => {
  for (
    const end of [
      { type: "error", id: "q1", code: "starting" },
      { type: "disconnected" },
    ]
  ) {
    let turn = initialTurn();
    for (
      const event of [
        { type: "asked", text: "¿qué es un rebase?" },
        { type: "new_requested" },
      ]
    ) turn = reduceTurn(turn, event);
    turn = reduceTurn(turn, end);
    assert.equal(turn.clear, true, end.type);
    assert.equal(
      reduceTurn(turn, { type: "new_requested" }).clear,
      true,
      end.type,
    );
  }
});

test("a cancelled question and its partial answer leave the screen, which is ready to ask again", () => {
  const earlier = [
    { role: "user", text: "¿qué es git?" },
    { role: "assistant", text: "Un control de versiones." },
  ];
  const events = [
    { type: "asked", id: "q2", text: "¿y una rama?" },
    { type: "token", id: "q2", text: "Una" },
    { type: "cancelled", id: "q2" },
  ];
  let messages = earlier;
  let view = reduce(initialView(), { type: "state", state: "idle" });
  for (const event of events) {
    messages = reduceConversation(messages, event);
    view = reduce(view, event);
  }
  assert.deepEqual(messages, earlier);
  assert.deepEqual(view, {
    status: "idle",
    answer: "",
    device: "",
    firstToken: "",
  });
  // Cancelled before its first token: only the question goes.
  assert.deepEqual(
    reduceConversation(
      reduceConversation(earlier, events[0]),
      { type: "cancelled", id: "q2" },
    ),
    earlier,
  );
});

test("a cancelled answer also applies a new conversation asked for meanwhile", () => {
  let turn = initialTurn();
  for (
    const event of [
      { type: "asked", id: "q1", text: "¿qué es un rebase?" },
      { type: "new_requested" },
      { type: "cancelled", id: "q1" },
    ]
  ) turn = reduceTurn(turn, event);
  assert.equal(turn.clear, true);
  assert.equal(cancelMessage(turn), null);
});

test("/code and /npu typed as the whole question switch the mode", () => {
  assert.equal(commandFor("/code"), "code");
  assert.equal(commandFor(" /npu "), "npu");
  assert.equal(commandFor("/code algo"), null);
});
