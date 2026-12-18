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
