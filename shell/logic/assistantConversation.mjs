// Assistant mode: the conversation shown above the answer, as a list of
// { role: "user" | "assistant", text } messages (npu-assistant protocol v2).
// Pure: no Quickshell/Qt imports. Runs on V4, so no object spread.

export function reduceConversation(messages, event) {
  if (event.type === "history") return event.messages.slice();
  return messages;
}
