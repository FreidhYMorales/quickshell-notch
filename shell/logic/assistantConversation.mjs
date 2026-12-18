// Assistant mode: the conversation shown above the answer, as a list of
// { role: "user" | "assistant", text } messages (npu-assistant protocol v2).
// "asked" is a local event the client adds when it sends a question.
// Pure: no Quickshell/Qt imports. Runs on V4, so no object spread.

// Slash commands typed as the whole question, like a TUI's: "/new" -> "new".
const COMMANDS = { "/new": "new", "/clear": "clear" };

export function commandFor(text) {
  return COMMANDS[text.trim()] ?? null;
}

export function reduceConversation(messages, event) {
  if (event.type === "history") return event.messages.slice();
  if (event.type === "new_conversation") return [];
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
