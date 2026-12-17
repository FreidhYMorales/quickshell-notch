// The digit a countdown of `total` steps of `tick` ms shows after `elapsed` ms
// of real time: `total` until the first full step has passed, 0 once every
// step has. Timers can fire early, so the digit comes from the clock, never
// from counting timer wake-ups.
export function countdownLeft(elapsed, total, tick) {
  if (elapsed <= 0) {
    return total;
  }
  return Math.max(0, total - Math.floor(elapsed / tick));
}
