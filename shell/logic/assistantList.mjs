// Assistant mode: the conversation list (npu-assistant protocol v3).
// Pure: no Quickshell/Qt imports. Runs on V4, so no object spread.

function pad(n) {
  return n < 10 ? "0" + n : String(n);
}

function startOfDay(date) {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate())
    .getTime();
}

// startedAt is Unix seconds; words carries the UI strings { today, yesterday }.
export function dateLabel(startedAt, now, words) {
  const started = new Date(startedAt * 1000);
  const today = startOfDay(now);
  const yesterday = startOfDay(
    new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1),
  );
  const day = startOfDay(started);
  if (day === today) {
    return words.today + " " + pad(started.getHours()) + ":" +
      pad(started.getMinutes());
  }
  if (day === yesterday) return words.yesterday;
  return pad(started.getDate()) + "/" + pad(started.getMonth() + 1);
}

// The list the service last sent (newest first) and the selected row.
export function initialList() {
  return { conversations: [], selected: 0 };
}

export function reduceList(list, event) {
  if (event.type === "conversations") {
    return { conversations: event.conversations.slice(), selected: 0 };
  }
  if (event.type === "move") {
    const last = Math.max(list.conversations.length - 1, 0);
    const selected = Math.min(Math.max(list.selected + event.by, 0), last);
    return { conversations: list.conversations, selected: selected };
  }
  return list;
}

export function selectedConversation(list) {
  return list.conversations[list.selected] ?? null;
}

// Why the list is empty, for the view: "noHistory", "noResults", or "" when it is not.
export function emptyState(list, filterText) {
  if (list.conversations.length > 0) return "";
  return filterText.trim() === "" ? "noHistory" : "noResults";
}
