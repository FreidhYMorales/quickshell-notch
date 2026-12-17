import { test } from "node:test";
import assert from "node:assert/strict";
import { countdownLeft } from "../shell/logic/countdown.mjs";

// A five-second countdown of one-second digits, as the recorder runs it.
const left = (elapsed) => countdownLeft(elapsed, 5, 1000);

test("the first digit lasts a full second of real time", () => {
  assert.equal(left(0), 5);
  assert.equal(left(655), 5);
  assert.equal(left(999), 5);
});

test("each later digit shows once its second has really passed", () => {
  assert.equal(left(1000), 4);
  assert.equal(left(2500), 3);
  assert.equal(left(3000), 2);
  assert.equal(left(4999), 1);
});

test("the countdown is over only after five full seconds", () => {
  assert.equal(left(5000), 0);
  assert.equal(left(12000), 0);
});

test("a clock that steps back never shows more than the full count", () => {
  assert.equal(left(-300), 5);
});
