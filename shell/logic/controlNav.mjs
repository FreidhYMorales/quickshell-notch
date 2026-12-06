// Pure navigation of the control center: the root panel and its subpages.
// No Qt imports.

const ROOT = "root";
const NOTIFICATIONS = "notifications";

export { NOTIFICATIONS, ROOT };

export function initialView() {
  return ROOT;
}

// Both entry points ("See all" and the DND right click) land here.
export function openSubpage() {
  return NOTIFICATIONS;
}

// Keybind entry points: `qs -c notch ipc call controlcenter open|notifications`.
// Unknown commands are ignored instead of opening some view by accident.
export function commandView(command) {
  if (command === "open") return ROOT;
  if (command === "notifications") return NOTIFICATIONS;
  return null;
}

// A panel keybind is a toggle for its own view, and a switch when another
// control-center view is already open.
export function toggleCommand(open, currentView, requestedView) {
  if (open && currentView === requestedView) {
    return { open: false, view: currentView };
  }
  return { open: true, view: requestedView };
}

export function back() {
  return ROOT;
}

// Leaving with the pointer collapses the panel at once on every view. A
// page switch that shrinks the panel does not count as a leave: the surface
// holds its input area until the pointer is back over the drawn panel.
export function closeOnLeave(_view) {
  return "now";
}

// The drawn panel fits the shown page, shorter or taller than the root.
export function panelHeight(view, rootHeight, subHeight) {
  return view === ROOT ? rootHeight : subHeight;
}
