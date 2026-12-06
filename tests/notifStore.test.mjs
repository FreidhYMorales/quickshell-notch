import { test } from "node:test";
import assert from "node:assert/strict";
import {
  parseDnd,
  parseHistory,
  serialiseHistory,
} from "../shell/logic/notifStore.mjs";

test("serialiseHistory keeps what the list shows, newest first, without live objects", () => {
  const history = [
    {
      id: 42,
      appName: "kitty",
      summary: "Claude Code",
      body: "Build finished",
      appIcon: "kitty",
      image: "",
      urgency: 1,
      actions: [{ identifier: "default" }],
      tracked: true,
      dismiss: () => {},
    },
    {
      id: 7,
      appName: "Vesktop",
      summary: "New message",
      body: "see you at 5",
      appIcon: "",
      image: "/tmp/avatar.png",
      urgency: 2,
      actions: [],
      dismiss: () => {},
    },
  ];

  assert.deepEqual(serialiseHistory(history), [
    {
      appName: "kitty",
      summary: "Claude Code",
      body: "Build finished",
      appIcon: "kitty",
      image: "",
      urgency: 1,
    },
    {
      appName: "Vesktop",
      summary: "New message",
      body: "see you at 5",
      appIcon: "",
      image: "/tmp/avatar.png",
      urgency: 2,
    },
  ]);
});

const saved = JSON.stringify([
  {
    appName: "kitty",
    summary: "Claude Code",
    body: "Build finished",
    appIcon: "kitty",
    image: "",
    urgency: 1,
  },
  {
    appName: "Vesktop",
    summary: "New message",
    body: "see you at 5",
    appIcon: "",
    image: "/tmp/avatar.png",
    urgency: 2,
  },
]);

test("parseHistory restores records in order with distinct shell-local ids", () => {
  assert.deepEqual(parseHistory(saved, -1), {
    history: [
      {
        id: -1,
        appName: "kitty",
        summary: "Claude Code",
        body: "Build finished",
        appIcon: "kitty",
        image: "",
        urgency: 1,
      },
      {
        id: -2,
        appName: "Vesktop",
        summary: "New message",
        body: "see you at 5",
        appIcon: "",
        image: "/tmp/avatar.png",
        urgency: 2,
      },
    ],
    nextLocalId: -3,
  });
});

test("parseHistory continues from the shell's next local id", () => {
  const restored = parseHistory(saved, -5);
  assert.deepEqual(restored.history.map((n) => n.id), [-5, -6]);
  assert.equal(restored.nextLocalId, -7);
});

test("parseHistory starts empty on text that is not a saved list", () => {
  for (const text of ["", "not json {", '{"summary":"x"}', "null", "42"]) {
    assert.deepEqual(
      parseHistory(text, -1),
      { history: [], nextLocalId: -1 },
      text,
    );
  }
});

test("parseHistory keeps only well-formed entries and only their known fields", () => {
  const text = JSON.stringify([
    null,
    { appName: "kitty", body: "", appIcon: "", image: "", urgency: 1 },
    { appName: 3, summary: "x", body: "", appIcon: "", image: "", urgency: 1 },
    {
      appName: "a",
      summary: "b",
      body: "",
      appIcon: "",
      image: "",
      urgency: 7,
    },
    {
      id: 99,
      appName: "Vesktop",
      summary: "New message",
      body: "see you at 5",
      appIcon: "",
      image: "",
      urgency: 0,
      dismiss: "x",
    },
  ]);

  assert.deepEqual(parseHistory(text, -1), {
    history: [
      {
        id: -1,
        appName: "Vesktop",
        summary: "New message",
        body: "see you at 5",
        appIcon: "",
        image: "",
        urgency: 0,
      },
    ],
    nextLocalId: -2,
  });
});

test("parseDnd reads back the saved choice", () => {
  assert.equal(parseDnd('{"dnd":true}'), true);
  assert.equal(parseDnd('{"dnd":false}'), false);
});

test("parseDnd treats anything else as off", () => {
  for (
    const text of [
      "",
      "not json {",
      "null",
      "true",
      '{"dnd":"true"}',
      '{"dnd":1}',
      "[true]",
    ]
  ) {
    assert.equal(parseDnd(text), false, text);
  }
});
