// Assistant mode: the confirmation asked before deleting (npu-assistant protocol v4).
// pending is null, { kind: "delete", id, title } or { kind: "clear" }.
// Pure: no Quickshell/Qt imports. Runs on V4, so no object spread.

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
  if (event.type === "cancel") return null;
  return pending;
}

// The message Enter sends to the service, or null when nothing is pending.
export function confirmMessage(pending) {
  if (pending === null) return null;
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
