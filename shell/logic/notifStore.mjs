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

// Saved records back as history entries, in order. Each gets a fresh
// shell-local id from `nextLocalId` down (negative, like shell-made
// notifications), so none meets an id the new DBus server hands out.
export function parseHistory(text, nextLocalId) {
  let id = nextLocalId;
  const history = JSON.parse(text).map((record) =>
    Object.assign({ id: id-- }, record)
  );
  return { history: history, nextLocalId: id };
}
