// Assistant mode: the conversation shown above the answer, as a list of
// { role: "user" | "assistant", text } messages (npu-assistant protocol v2).
// "asked" is a local event the client adds when it sends a question.
// Pure: no Quickshell/Qt imports. Runs on V4, so no object spread.

// Slash commands typed as the whole question, like a TUI's: "/new" -> "new".
const COMMANDS = {
  "/new": "new",
  "/clear": "clear",
  "/code": "code",
  "/npu": "npu",
  "/consolidate": "consolidate",
  "/digest": "digest",
};

export function commandFor(text) {
  return COMMANDS[text.trim()] ?? null;
}

// The request a question sends: mode "npu" (Gemma) or "code" (qwen3.6); evict
// says the owner agreed to unload another client's model (protocol v8); anyway\n// to answer during a game and battery_ok to load on battery (protocol v9).
export function requestMessage(
  id,
  text,
  mode,
  evict,
  anyway = false,
  battery_ok = false,
) {
  return {
    type: "request",
    id: id,
    text: text,
    mode: mode,
    evict: evict,
    anyway: anyway,
    battery_ok: battery_ok,
  };
}

// "Run consolidation now" (protocol v14): evict and battery_ok are the owner's
// OKs to the service's questions, as on a coding-mode request.
export function consolidateMessage(id, evict = false, battery_ok = false) {
  return { type: "consolidate", id: id, evict: evict, battery_ok: battery_ok };
}

export function reduceConversation(messages, event) {
  if (event.type === "history") return event.messages.slice();
  if (event.type === "new_conversation") return [];
  if (event.type === "cancelled") {
    // Drop the partial answer, if any, then its question.
    let end = messages.length;
    if (end > 0 && messages[end - 1].role === "assistant") end -= 1;
    if (end > 0 && messages[end - 1].role === "user") end -= 1;
    return messages.slice(0, end);
  }
  if (event.type === "asked") {
    return messages.concat([{ role: "user", text: event.text }]);
  }
  if (event.type === "token") {
    const last = messages[messages.length - 1];
    // The first token after a question opens the answer; the rest extend it.
    if (!last || last.role !== "assistant") {
      return messages.concat([{ role: "assistant", text: event.text }]);
    }
    return messages.slice(0, -1).concat([
      { role: "assistant", text: last.text + event.text },
    ]);
  }
  return messages;
}

// Whether a question is waiting for its answer (and its request id), and
// whether Ctrl+N or "/new" came meanwhile. `clear` says the screen clears now:
// at once when nothing is in flight, else once the answer is done, so no
// tokens land on the new screen.
export function initialTurn() {
  return { inFlight: false, id: null, newPending: false, clear: false };
}

function turnOf(inFlight, id, newPending, clear) {
  return { inFlight: inFlight, id: id, newPending: newPending, clear: clear };
}

export function reduceTurn(turn, event) {
  if (event.type === "asked" || event.type === "consolidating") {
    return turnOf(true, event.id ?? null, turn.newPending, false);
  }
  if (event.type === "new_requested") {
    if (turn.inFlight) return turnOf(true, turn.id, true, false);
    return turnOf(false, null, false, true);
  }
  // An answer ends with done, a cancel, an error or a lost connection; a
  // consolidation also with consolidated.
  if (
    event.type === "done" || event.type === "cancelled" ||
    event.type === "error" || event.type === "disconnected" ||
    event.type === "consolidated"
  ) {
    return turnOf(false, null, false, turn.newPending);
  }
  return turnOf(turn.inFlight, turn.id, turn.newPending, false);
}

// Esc: the cancel for the question in flight, or null when there is none.
export function cancelMessage(turn) {
  if (!turn.inFlight || turn.id === null) return null;
  return { type: "cancel", id: turn.id };
}
