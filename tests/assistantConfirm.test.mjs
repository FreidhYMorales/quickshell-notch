import { test } from "node:test";
import assert from "node:assert/strict";
import {
  confirmMessage,
  enterAction,
  reduceConfirm,
} from "../shell/logic/assistantConfirm.mjs";

const REBASE = { id: 2, started_at: 1030, title: "¿qué es un rebase?" };

test("Del asks before deleting the selected conversation; Esc cancels, Enter sends the delete", () => {
  const asking = reduceConfirm(null, { type: "delete", conversation: REBASE });
  assert.deepEqual(asking, {
    kind: "delete",
    id: 2,
    title: "¿qué es un rebase?",
  });
  assert.equal(reduceConfirm(asking, { type: "cancel" }), null);
  assert.deepEqual(confirmMessage(asking), {
    type: "delete_conversation",
    id: 2,
  });
  assert.equal(
    reduceConfirm(null, { type: "delete", conversation: null }),
    null,
  );
});

test("/clear asks before clearing everything; Enter sends the clear", () => {
  const asking = reduceConfirm(null, { type: "clear" });
  assert.deepEqual(asking, { kind: "clear" });
  assert.equal(reduceConfirm(asking, { type: "cancel" }), null);
  assert.deepEqual(confirmMessage(asking), { type: "clear_history" });
  assert.equal(confirmMessage(null), null);
});

test("Enter confirms only on an empty field; typed text dismisses the confirmation", () => {
  const asking = reduceConfirm(null, { type: "delete", conversation: REBASE });
  assert.equal(enterAction(asking, ""), "confirm");
  assert.equal(enterAction(asking, "  "), "confirm");
  assert.equal(enterAction(asking, "¿qué es un merge?"), "dismiss");
  assert.equal(enterAction(null, "¿qué es un merge?"), "submit");
  assert.equal(enterAction(null, ""), "submit");
});
