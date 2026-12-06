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

export function parseHistory(_text, nextLocalId) {
  return { history: [], nextLocalId: nextLocalId };
}
