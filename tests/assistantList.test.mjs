import { test } from "node:test";
import assert from "node:assert/strict";
import {
  dateLabel,
  emptyState,
  initialList,
  reduceList,
  selectedConversation,
} from "../shell/logic/assistantList.mjs";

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

const GIT = { id: 1, started_at: 1000, title: "¿qué es git?" };
const REBASE = { id: 2, started_at: 1030, title: "¿qué es un rebase?" };
const MERGE = { id: 3, started_at: 1060, title: "¿y un merge?" };

test("arrows move the selection within the list and a new list selects its first row", () => {
  let list = reduceList(initialList(), {
    type: "conversations",
    conversations: [MERGE, REBASE, GIT],
  });
  assert.equal(selectedConversation(list), MERGE);
  list = reduceList(list, { type: "move", by: -1 });
  assert.equal(selectedConversation(list), MERGE);
  list = reduceList(reduceList(list, { type: "move", by: 1 }), {
    type: "move",
    by: 1,
  });
  assert.equal(selectedConversation(list), GIT);
  list = reduceList(list, { type: "move", by: 1 });
  assert.equal(selectedConversation(list), GIT);
  list = reduceList(list, { type: "conversations", conversations: [REBASE] });
  assert.equal(selectedConversation(list), REBASE);
  list = reduceList(list, { type: "conversations", conversations: [] });
  assert.equal(selectedConversation(list), null);
});

test("an empty list says there is no history yet, or no results for a filter", () => {
  const empty = reduceList(initialList(), {
    type: "conversations",
    conversations: [],
  });
  assert.equal(emptyState(empty, ""), "noHistory");
  assert.equal(emptyState(empty, "  "), "noHistory");
  assert.equal(emptyState(empty, "rebase"), "noResults");
  const full = reduceList(initialList(), {
    type: "conversations",
    conversations: [GIT],
  });
  assert.equal(emptyState(full, ""), "");
  assert.equal(emptyState(full, "git"), "");
});
