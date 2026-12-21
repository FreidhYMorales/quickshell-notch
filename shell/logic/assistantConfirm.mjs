// Assistant mode: the confirmation asked before deleting (npu-assistant protocol v4),
// before evicting another client's model for qwen3.6 (protocol v8), or before
// answering during a game or loading qwen3.6 on battery (protocol v9).
// pending is null, { kind: "delete", id, title }, { kind: "clear" },
// { kind: "game" | "battery", request } or { kind: "evict", models, request },
// where request is the question as it was sent.
// Pure: no Quickshell/Qt imports. Runs on V4, so no object spread.

// The service's refusals that ask the owner first, and the flag each OK sets.
const ASKED_FOR = {
  game_running: "game",
  on_battery: "battery",
  foreign_model_loaded: "evict",
};
const AGREED_FLAG = { game: "anyway", battery: "battery_ok", evict: "evict" };

export function reduceConfirm(pending, event) {
  if (event.type === "delete") {
    if (event.conversation === null) return pending;
    return {
      kind: "delete",
      id: event.conversation.id,
      title: event.conversation.title,
    };
  }
  if (event.type === "clear") return { kind: "clear" };
  // event.error is the service's refusal; event.request the question it refused.
  if (event.type === "refused") {
    const kind = ASKED_FOR[event.error.code];
    if (kind === "evict") {
      return { kind: kind, models: event.error.detail, request: event.request };
    }
    return { kind: kind, request: event.request };
  }
  if (event.type === "cancel") return null;
  return pending;
}

// The message Enter sends to the service, or null when nothing is pending.
// An agreed question re-sends the request as `id`, its own OK added to the
// ones already given.
export function confirmMessage(pending, id) {
  if (pending === null) return null;
  const flag = AGREED_FLAG[pending.kind];
  if (flag) {
    const agreed = Object.assign({}, pending.request, { id: id });
    agreed[flag] = true;
    return agreed;
  }
  if (pending.kind === "delete") {
    return { type: "delete_conversation", id: pending.id };
  }
  return { type: "clear_history" };
}

// What Enter does: "submit" with nothing pending; "confirm" a pending delete or
// clear only on an empty field; "dismiss" it when text was typed, since that
// Enter was meant for the text, not for the confirmation.
export function enterAction(pending, text) {
  if (pending === null) return "submit";
  return text.trim() === "" ? "confirm" : "dismiss";
}
