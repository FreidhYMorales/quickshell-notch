// Assistant mode: the confirmation asked before deleting (npu-assistant protocol v4)
// or before evicting another client's model for qwen3.6 (protocol v8).
// pending is null, { kind: "delete", id, title }, { kind: "clear" } or
// { kind: "evict", models, text }.
// Pure: no Quickshell/Qt imports. Runs on V4, so no object spread.

import { requestMessage } from "./assistantConversation.mjs";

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
  // event.error is the foreign_model_loaded error; event.text the question.
  if (event.type === "evict") {
    return { kind: "evict", models: event.error.detail, text: event.text };
  }
  if (event.type === "cancel") return null;
  return pending;
}

// The message Enter sends to the service, or null when nothing is pending.
// An agreed eviction re-sends the question in coding mode, as request `id`.
export function confirmMessage(pending, id) {
  if (pending === null) return null;
  if (pending.kind === "evict") {
    return requestMessage(id, pending.text, "code", true);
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
