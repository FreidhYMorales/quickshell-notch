// Caffeine kept across shell restarts (not reboots), as `{"caffeine": bool}`.
// No Qt imports.

// Anything but a saved `true` (missing, garbage, another shape) is off, the
// shell's usual start.
export function parseCaffeine(text) {
  let saved;
  try {
    saved = JSON.parse(text);
  } catch (_e) {
    return false;
  }
  return saved !== null && typeof saved === "object" &&
    saved.caffeine === true;
}
