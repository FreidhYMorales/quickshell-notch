// Assistant mode: the consolidation digest (npu-assistant protocol v14): every
// run since "clear everything", newest first, as the service sends it.
// Pure: no Quickshell/Qt imports. Runs on V4, so no object spread.

// "Open digest": the service answers with a digest message.
export function digestRequest() {
  return { type: "get_digest" };
}
