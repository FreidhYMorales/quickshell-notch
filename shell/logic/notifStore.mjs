// Notification history kept across shell restarts, as plain records. No Qt
// imports.

// The fields the history list shows; ids, actions and the live DBus object
// stay behind (the sending app cannot be reached after a restart).
export function serialiseHistory(history) {
  return history.map((n) => ({
    appName: n.appName,
    summary: n.summary,
    body: n.body,
    appIcon: n.appIcon,
    image: n.image,
    urgency: n.urgency,
  }));
}

// A saved record is used only when every field has the type the list
// expects; urgency is the DBus level (0 low, 1 normal, 2 critical).
function wellFormed(record) {
  if (record === null || typeof record !== "object") return false;
  for (const key of ["appName", "summary", "body", "appIcon", "image"]) {
    if (typeof record[key] !== "string") return false;
  }
  return [0, 1, 2].includes(record.urgency);
}

// Saved records back as history entries, in order. Each gets a fresh
// shell-local id from `nextLocalId` down (negative, like shell-made
// notifications), so none meets an id the new DBus server hands out. Text
// that is not a saved list, and malformed entries, are dropped; only the
// known fields are copied, so the file cannot set an id.
export function parseHistory(text, nextLocalId) {
  let records;
  try {
    records = JSON.parse(text);
  } catch (_e) {
    records = null;
  }
  let id = nextLocalId;
  const history = [];
  if (Array.isArray(records)) {
    for (const record of records) {
      if (!wellFormed(record)) continue;
      history.push({
        id: id--,
        appName: record.appName,
        summary: record.summary,
        body: record.body,
        appIcon: record.appIcon,
        image: record.image,
        urgency: record.urgency,
      });
    }
  }
  return { history: history, nextLocalId: id };
}

// The saved Do Not Disturb choice, `{"dnd": true|false}`. Anything else
// (missing, garbage, another shape) is off, the shell's usual start.
export function parseDnd(text) {
  let saved;
  try {
    saved = JSON.parse(text);
  } catch (_e) {
    return false;
  }
  return saved !== null && typeof saved === "object" && saved.dnd === true;
}
