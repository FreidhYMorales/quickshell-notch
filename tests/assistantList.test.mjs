import { test } from "node:test";
import assert from "node:assert/strict";
import { dateLabel } from "../shell/logic/assistantList.mjs";

const WORDS = { today: "hoy", yesterday: "ayer" };
const seconds = (date) => date.getTime() / 1000;

test("a conversation's start reads as today with its time, yesterday, or day/month", () => {
  const now = new Date(2026, 11, 18, 16, 0);
  assert.equal(
    dateLabel(seconds(new Date(2026, 11, 18, 11, 20)), now, WORDS),
    "hoy 11:20",
  );
  assert.equal(
    dateLabel(seconds(new Date(2026, 11, 18, 9, 5)), now, WORDS),
    "hoy 09:05",
  );
  assert.equal(
    dateLabel(seconds(new Date(2026, 11, 17, 23, 59)), now, WORDS),
    "ayer",
  );
  assert.equal(
    dateLabel(seconds(new Date(2026, 11, 12, 8, 0)), now, WORDS),
    "12/12",
  );
  assert.equal(
    dateLabel(seconds(new Date(2026, 0, 3, 8, 0)), new Date(2026, 0, 4), WORDS),
    "ayer",
  );
  assert.equal(
    dateLabel(
      seconds(new Date(2025, 11, 31, 8, 0)),
      new Date(2026, 0, 2),
      WORDS,
    ),
    "31/12",
  );
});
