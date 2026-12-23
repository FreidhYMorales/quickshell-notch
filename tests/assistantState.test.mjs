import { test } from "node:test";
import assert from "node:assert/strict";
import {
  canAskIn,
  firstTokenLabel,
  initialView,
  presenceMessage,
  reduce,
} from "../shell/logic/assistantState.mjs";

function replay(events) {
  let view = initialView();
  for (const event of events) view = reduce(view, event);
  return view;
}

test("the service's state shows as starting, then idle once the model is compiled", () => {
  const hello = { type: "hello", protocol_version: 1 };
  assert.equal(
    replay([hello, { type: "state", state: "starting" }]).status,
    "starting",
  );
  assert.equal(
    replay([hello, { type: "state", state: "starting" }, {
      type: "state",
      state: "idle",
    }]).status,
    "idle",
  );
});

test("tokens build the answer and done shows the device and the first token time", () => {
  assert.deepEqual(
    replay([
      { type: "hello", protocol_version: 1 },
      { type: "state", state: "idle" },
      { type: "token", id: "r1", text: "Reescribe" },
      { type: "token", id: "r1", text: " commits" },
      { type: "done", id: "r1", device: "NPU", first_token_ms: 440 },
    ]),
    {
      status: "done",
      answer: "Reescribe commits",
      device: "NPU",
      firstToken: "0.4 s",
      withoutMemory: false,
    },
  );
});

test("a new question's first token replaces the previous answer", () => {
  const view = replay([
    { type: "token", id: "r1", text: "Viejo" },
    { type: "done", id: "r1", device: "NPU", first_token_ms: 440 },
    { type: "token", id: "r2", text: "Nuevo" },
  ]);
  assert.equal(view.status, "answering");
  assert.equal(view.answer, "Nuevo");
});

test("the first token time is shown in seconds with one decimal", () => {
  assert.equal(firstTokenLabel(440), "0.4 s");
  assert.equal(firstTokenLabel(1200), "1.2 s");
});

test("a lost connection shows the service as down, even mid-answer", () => {
  assert.equal(replay([{ type: "disconnected" }]).status, "down");
  assert.equal(
    replay([{ type: "token", id: "r1", text: "Reescribe" }, {
      type: "disconnected",
    }]).status,
    "down",
  );
});

test("a protocol mismatch asks for an update and a refusal while compiling shows starting", () => {
  assert.equal(
    replay([{ type: "error", id: null, code: "protocol_mismatch" }]).status,
    "mismatch",
  );
  assert.equal(
    replay([{ type: "state", state: "idle" }, {
      type: "error",
      id: "r1",
      code: "starting",
    }])
      .status,
    "starting",
  );
});

test("a protocol mismatch stays shown after the service closes the connection", () => {
  assert.equal(
    replay([
      { type: "error", id: null, code: "protocol_mismatch" },
      { type: "disconnected" },
    ]).status,
    "mismatch",
  );
});

test("a new conversation clears the answer and keeps the starting status while the service starts", () => {
  assert.deepEqual(
    replay([
      { type: "state", state: "starting" },
      { type: "new_conversation" },
    ]),
    { status: "starting", answer: "", device: "", firstToken: "" },
  );
  assert.deepEqual(
    replay([
      { type: "state", state: "idle" },
      { type: "token", id: "q1", text: "Reescribe commits." },
      { type: "done", id: "q1", device: "NPU", first_token_ms: 400 },
      { type: "new_conversation" },
    ]),
    { status: "idle", answer: "", device: "", firstToken: "" },
  );
});

test("a question can be asked again after qwen3.6 is refused or fails, not while it loads", () => {
  for (
    const status of [
      "idle",
      "done",
      "too_long",
      "big_model_refused",
      "big_model_failed",
    ]
  ) {
    assert.equal(canAskIn(status), true, status);
  }
  for (
    const status of ["answering", "loading_qwen", "evict", "starting", "down"]
  ) {
    assert.equal(canAskIn(status), false, status);
  }
});

const done = (withoutMemory) => ({
  type: "done",
  id: "r1",
  device: "NPU",
  first_token_ms: 440,
  without_memory: withoutMemory,
});

test("an answer given without memories marks the view, and the next answer clears it", () => {
  const answered = [{ type: "token", id: "r1", text: "Hola." }];
  assert.equal(replay(answered.concat([done(true)])).withoutMemory, true);
  assert.equal(replay(answered.concat([done(false)])).withoutMemory, false);
  const older = { type: "done", id: "r1", device: "NPU", first_token_ms: 440 };
  assert.equal(replay(answered.concat([older])).withoutMemory, false);
  const next = { type: "token", id: "r2", text: "Otra." };
  assert.equal(
    replay(answered.concat([done(true), next])).withoutMemory,
    false,
  );
});

test("the presence message says whether the session is locked and the owner idle", () => {
  assert.deepEqual(presenceMessage(true, false), {
    type: "presence",
    locked: true,
    idle: false,
  });
  assert.deepEqual(presenceMessage(false, true), {
    type: "presence",
    locked: false,
    idle: true,
  });
});
