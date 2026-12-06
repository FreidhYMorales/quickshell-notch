import { test } from "node:test";
import assert from "node:assert/strict";
import { serialiseHistory } from "../shell/logic/notifStore.mjs";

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
