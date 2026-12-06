import { test } from "node:test";
import assert from "node:assert/strict";
import { parseCaffeine } from "../shell/logic/caffeineStore.mjs";

test("parseCaffeine reads back the saved choice", () => {
  assert.equal(parseCaffeine('{"caffeine":true}'), true);
  assert.equal(parseCaffeine('{"caffeine":false}'), false);
});

test("parseCaffeine treats anything else as off", () => {
  for (
    const text of [
      "",
      "not json {",
      "null",
      "true",
      '{"caffeine":"true"}',
      '{"caffeine":1}',
      '{"dnd":true}',
      "[true]",
    ]
  ) {
    assert.equal(parseCaffeine(text), false, text);
  }
});
