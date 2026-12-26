// Assistant mode: reduces the npu-assistant service's socket messages
// (protocol v14, see the service's tests/contract) to what the mode shows.
// Pure: no Quickshell/Qt imports. Runs on V4, so no object spread.

// The npu-assistant protocol version this client speaks.
export const PROTOCOL_VERSION = 14;

// Tells the service whether the session is locked and the owner idle 5 min:
// both together mean away, when the service may consolidate on its own.
export function presenceMessage(locked, idle) {
  return { type: "presence", locked: locked, idle: idle };
}

export function initialView() {
  return { status: "idle", answer: "", device: "", firstToken: "" };
}

// The statuses that take a new question: after a refusal (too long, or a
// refused or failed qwen3.6) the next one can be asked at once.
const ASKABLE = [
  "idle",
  "done",
  "too_long",
  "big_model_refused",
  "big_model_failed",
  "consolidated",
  "nothing_to_consolidate",
  "memory_unavailable",
  "consolidation_cancelled",
];

export function canAskIn(status) {
  return ASKABLE.indexOf(status) !== -1;
}

export function firstTokenLabel(ms) {
  return (ms / 1000).toFixed(1) + " s";
}

function withChanges(view, changes) {
  return Object.assign({}, view, changes);
}

// Service error codes and the status each one shows.
const ERROR_STATUS = {
  protocol_mismatch: "mismatch",
  reloading: "reloading",
  too_long: "too_long",
  starting: "starting",
  big_model_refused: "big_model_refused",
  big_model_failed: "big_model_failed",
  foreign_model_loaded: "evict",
  game_running: "game",
  on_battery: "battery",
  nothing_to_consolidate: "nothing_to_consolidate",
  memory_unavailable: "memory_unavailable",
};

export function reduce(view, event) {
  if (event.type === "disconnected") {
    // The service closes the connection right after a mismatch: keep it shown.
    if (view.status === "mismatch") return view;
    return withChanges(view, { status: "down" });
  }
  if (event.type === "error" && ERROR_STATUS[event.code]) {
    // detail: the service's reason, shown after a refused or failed qwen3.6.
    return withChanges(view, {
      status: ERROR_STATUS[event.code],
      detail: event.detail ?? "",
    });
  }
  if (event.type === "state") return withChanges(view, { status: event.state });
  // "/consolidate" was sent (a local event); consolidated ends it with its counts.
  if (event.type === "consolidating") {
    return withChanges(initialView(), { status: "consolidating" });
  }
  if (event.type === "consolidated") {
    return withChanges(view, {
      status: "consolidated",
      promoted: event.promoted,
      discarded: event.discarded,
    });
  }
  // A cancelled question leaves nothing shown; a cancelled consolidation says so.
  // The next question can be asked either way.
  if (event.type === "cancelled") {
    if (view.status !== "consolidating") return initialView();
    return withChanges(initialView(), { status: "consolidation_cancelled" });
  }
  // A new conversation clears the answer; starting, down or mismatch stay shown.
  if (event.type === "new_conversation") {
    const status = view.status === "done" ? "idle" : view.status;
    return withChanges(initialView(), { status: status });
  }
  if (event.type === "token") {
    const answer = view.status === "answering"
      ? view.answer + event.text
      : event.text;
    // A new answer starts with no without-memory notice; done says again.
    const changes = { status: "answering", answer: answer };
    if (view.status !== "answering") changes.withoutMemory = false;
    return withChanges(view, changes);
  }
  if (event.type === "done") {
    return withChanges(view, {
      status: "done",
      device: event.device,
      firstToken: firstTokenLabel(event.first_token_ms),
      withoutMemory: event.without_memory === true,
    });
  }
  return view;
}
