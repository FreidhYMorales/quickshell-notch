import { test } from "node:test";
import assert from "node:assert/strict";
import {
  confirmMessage,
  enterAction,
  reduceConfirm,
} from "../shell/logic/assistantConfirm.mjs";
import { requestMessage } from "../shell/logic/assistantConversation.mjs";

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

function refused(code, request) {
  return {
    type: "refused",
    error: { type: "error", id: request.id, code: code, detail: null },
    request: request,
  };
}

test("a question asked during a game is sent again with the OK, in the mode it was asked", () => {
  const pending = reduceConfirm(
    null,
    refused("game_running", requestMessage("q1", "hola", "npu", false)),
  );
  assert.equal(pending.kind, "game");
  assert.deepEqual(confirmMessage(pending, "q2"), {
    type: "request",
    id: "q2",
    text: "hola",
    mode: "npu",
    evict: false,
    anyway: true,
    battery_ok: false,
  });
  assert.equal(reduceConfirm(pending, { type: "cancel" }), null);
});

test("a coding question on battery is sent again with the OK to load", () => {
  const pending = reduceConfirm(
    null,
    refused("on_battery", requestMessage("q1", "un main", "code", false)),
  );
  assert.equal(pending.kind, "battery");
  assert.deepEqual(confirmMessage(pending, "q2"), {
    type: "request",
    id: "q2",
    text: "un main",
    mode: "code",
    evict: false,
    anyway: false,
    battery_ok: true,
  });
});

test("each OK already given stays when the next question comes for the same question", () => {
  const afterGame = requestMessage("q2", "un main", "code", false, true, false);
  const battery = reduceConfirm(null, refused("on_battery", afterGame));
  const afterBattery = confirmMessage(battery, "q3");
  assert.deepEqual(afterBattery, {
    type: "request",
    id: "q3",
    text: "un main",
    mode: "code",
    evict: false,
    anyway: true,
    battery_ok: true,
  });
  const evict = reduceConfirm(
    null,
    refused("foreign_model_loaded", afterBattery),
  );
  assert.deepEqual(confirmMessage(evict, "q4"), {
    type: "request",
    id: "q4",
    text: "un main",
    mode: "code",
    evict: true,
    anyway: true,
    battery_ok: true,
  });
});
