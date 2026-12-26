// Assistant mode: "/consolidate" runs consolidation now (npu-assistant story 58,
// protocol v14).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import {
  cancelMessage,
  commandFor,
  consolidateMessage,
  initialTurn,
  reduceTurn,
} from "../shell/logic/assistantConversation.mjs";
import {
  confirmMessage,
  reduceConfirm,
} from "../shell/logic/assistantConfirm.mjs";
import {
  canAskIn,
  initialView,
  reduce,
} from "../shell/logic/assistantState.mjs";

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

for (
  const [name, file, expected] of [
    ["promoted and discarded", "consolidated.json", {
      status: "consolidated",
      promoted: 3,
      discarded: 12,
    }],
    ["nothing to consolidate", "error-nothing-to-consolidate.json", {
      status: "nothing_to_consolidate",
    }],
    ["memory unavailable", "error-memory-unavailable.json", {
      status: "memory_unavailable",
    }],
  ]
) {
  test(`asking shows consolidation running, then its end: ${name}`, () => {
    const running = reduce(initialView(), { type: "consolidating", id: "c1" });
    assert.equal(running.status, "consolidating");
    assert.equal(canAskIn(running.status), false);
    const ended = reduce(running, fixture(file));
    for (const key in expected) assert.equal(ended[key], expected[key]);
    assert.equal(canAskIn(ended.status), true); // the next question goes at once
  });
}

test("Esc while consolidating cancels it, and the view says it was cancelled", () => {
  const running = { type: "consolidating", id: "r1" };
  const turn = reduceTurn(initialTurn(), running);
  assert.deepEqual(cancelMessage(turn), fixture("cancel.json"));
  const view = reduce(
    reduce(initialView(), running),
    fixture("cancelled.json"),
  );
  assert.equal(view.status, "consolidation_cancelled");
  assert.equal(canAskIn(view.status), true);
  assert.equal(
    cancelMessage(reduceTurn(turn, fixture("cancelled.json"))),
    null,
  );
});

for (
  const [name, file, evict, batteryOk] of [
    ["on battery", "error-on-battery.json", false, true],
    ["another client's model", "error-foreign-model-loaded.json", true, false],
  ]
) {
  test(`asked first (${name}), Enter consolidates with that OK and Esc runs nothing`, () => {
    const pending = reduceConfirm(null, {
      type: "refused",
      error: fixture(file),
      request: consolidateMessage("c1"),
    });
    assert.deepEqual(
      confirmMessage(pending, "c2"),
      consolidateMessage("c2", evict, batteryOk),
    );
    assert.equal(
      confirmMessage(reduceConfirm(pending, { type: "cancel" }), "c2"),
      null,
    );
  });
}

test("a consolidation that ends leaves nothing in flight for Esc to cancel", () => {
  const turn = reduceTurn(
    reduceTurn(initialTurn(), { type: "consolidating", id: "c1" }),
    fixture("consolidated.json"),
  );
  assert.equal(cancelMessage(turn), null);
  assert.equal(turn.inFlight, false);
});
