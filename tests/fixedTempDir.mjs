import { readdirSync, readFileSync } from "node:fs";
import { join, relative } from "node:path";

// Built in two parts so this file does not match itself.
export const fixed = "/tmp/" + "opencode";

function files(dir) {
  const found = [];
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const path = join(dir, entry.name);
    if (entry.isDirectory()) found.push(...files(path));
    else if (/\.(mjs|qml|sh)$/.test(entry.name)) found.push(path);
  }
  return found;
}

// The files under `dir` that hard-code the fixed folder, relative to `dir`.
export function offendersIn(dir) {
  return files(dir)
    .filter((path) => readFileSync(path, "utf8").includes(fixed))
    .map((path) => relative(dir, path))
    .sort();
}
