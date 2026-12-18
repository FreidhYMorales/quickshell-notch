import { test } from "node:test";
import assert from "node:assert/strict";
import { reduceConversation } from "../shell/logic/assistantConversation.mjs";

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
