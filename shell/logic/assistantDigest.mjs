// Assistant mode: the consolidation digest (npu-assistant protocol v14): every
// run since "clear everything", newest first, as the service sends it.
// Pure: no Quickshell/Qt imports. Runs on V4, so no object spread.

import { dateLabel } from "./assistantList.mjs";

// "Open digest": the service answers with a digest message.
export function digestRequest() {
  return { type: "get_digest" };
}

function pad(n) {
  return n < 10 ? "0" + n : "" + n;
}

// A run's start: the list's "hoy 14:30", "ayer" or "12/12", with the time
// added when the list leaves it out.
function when(startedAt, now, words) {
  const label = dateLabel(startedAt, now, words);
  if (label.indexOf(":") !== -1) return label;
  const started = new Date(startedAt * 1000);
  return label + " " + pad(started.getHours()) + ":" +
    pad(started.getMinutes());
}

// The digest's rows, newest first: { heading, titles }. words carries the UI
// strings { today, yesterday, running, aborted, finished, counts, none }; a
// running run has no counts yet. Topics are engram's keys, not shown.
export function digestRows(runs, now, words) {
  if (runs.length === 0) return [{ heading: words.none, titles: [] }];
  return runs.map(function (run) {
    let heading = when(run.started_at, now, words) + " · " +
      words[run.outcome];
    if (run.outcome !== "running") {
      heading += " · " + words.counts.replace("%1", run.promoted.length)
        .replace("%2", run.discarded);
    }
    return {
      heading: heading,
      titles: run.promoted.map(function (memory) {
        return memory.title;
      }),
    };
  });
}

// The line above the rows, from the newest run: words carries
// { runningNow, lastAborted }; nothing when it finished or there is none.
export function digestStatus(runs, words) {
  if (runs.length === 0) return "";
  if (runs[0].outcome === "running") return words.runningNow;
  if (runs[0].outcome === "aborted") return words.lastAborted;
  return "";
}
