import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import {
  chmodSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { after, test } from "node:test";
import { fileURLToPath } from "node:url";

const dispatch = fileURLToPath(
  new URL("../kickoff-agent/scripts/dispatch.sh", import.meta.url),
);
const base = mkdtempSync(join(tmpdir(), "kickoff-agent-"));
after(() => rmSync(base, { recursive: true, force: true }));

const git = (cwd, ...args) =>
  execFileSync(
    "git",
    ["-c", "user.name=t", "-c", "user.email=t@example.invalid", ...args],
    { cwd, encoding: "utf8" },
  ).trim();

// A bare origin with one commit on `staging`, and a reference checkout holding
// a gitignored file the config copies into each clone.
const origin = join(base, "origin.git");
git(base, "init", "-q", "--bare", "-b", "staging", origin);
const root = join(base, "project");
mkdirSync(root);
git(root, "clone", "-q", origin, "staging");
const reference = join(root, "staging");
writeFileSync(join(reference, ".gitignore"), "bin/\n");
writeFileSync(join(reference, "README.md"), "hello\n");
git(reference, "add", ".");
git(reference, "commit", "-q", "-m", "init");
git(reference, "push", "-q", "origin", "staging");
mkdirSync(join(reference, "bin"));
writeFileSync(join(reference, "bin", "tool"), "binary\n");

const rules = join(base, "rules.md");
writeFileSync(rules, "- Project rule: never touch {DIR} literally.\n");
writeFileSync(
  join(root, "kickoff.conf"),
  [
    "# test config",
    "REPO=acme/widgets",
    "BASE=staging",
    "REFERENCE=staging",
    "SESSION=test-session",
    "INSTALL=touch .installed",
    "COPY=bin/tool",
    "COPY=missing/path",
    "MODEL=openai/gpt-test",
    "SKILL=/opt/skills/self-review-auto",
    `RULES=${rules}`,
    "LOCK=/tmp/test.lock",
    "VALIDATE=npm run validate",
    "MERGE=squash",
    "TICKET=SHFT-{ISSUE}",
    "",
  ].join("\n"),
);

// Fake herdr and gh: log every call, answer the JSON the dispatcher parses.
const bin = join(base, "bin");
mkdirSync(bin);
const log = join(base, "herdr.log");
const labels = join(base, "labels.json");
writeFileSync(labels, "[]");
writeFileSync(
  join(bin, "herdr"),
  `#!/usr/bin/env bash
printf '%s\\n' "$*" >> ${JSON.stringify(log)}
shift 2
case "$1 $2" in
  "workspace list") printf '{"result":{"workspaces":%s}}' "$(cat ${JSON.stringify(labels)})" ;;
  "workspace create") echo '{"result":{"root_pane":{"pane_id":"w9:p1"}}}' ;;
  "pane get") echo '{"result":{"pane":{"agent":"pi"}}}' ;;
esac
`,
);
writeFileSync(
  join(bin, "gh"),
  `#!/usr/bin/env bash
case "$*" in
  *" 7 "*) echo '{"state":"CLOSED","title":"Old","url":"https://github.com/acme/widgets/issues/7"}' ;;
  *) echo '{"state":"OPEN","title":"Fix the {BASE} sash","url":"https://github.com/acme/widgets/issues/42"}' ;;
esac
`,
);
chmodSync(join(bin, "herdr"), 0o755);
chmodSync(join(bin, "gh"), 0o755);

function run(...args) {
  const r = spawnSync("bash", [dispatch, ...args], {
    cwd: reference,
    encoding: "utf8",
    env: {
      ...process.env,
      PATH: `${bin}:${process.env.PATH}`,
      KICKOFF_ROOT: "",
      KICKOFF_WAIT: "1",
      KICKOFF_REPO_URL: origin,
    },
  });
  return { code: r.status, out: r.stdout + r.stderr };
}

test("check accepts a fresh name and refuses bad, reference and taken names", () => {
  assert.equal(run("check", "42-fix-sash").code, 0);
  assert.match(run("check", "Fix-Sash").out, /bad folder name/);
  writeFileSync(
    labels,
    '[{"workspace_id":"w3","label":"#43 other"},{"workspace_id":"w4","label":"43-other"}]',
  );
  const taken = run("check", "43-other");
  assert.equal(taken.code, 1);
  assert.match(taken.out, /workspace w4 is already labelled/);
  writeFileSync(labels, "[]");
});

test("new clones, branches off the fresh base, copies files and runs setup", () => {
  const r = run("new", "42-fix-sash", "issue-42-fix-sash");
  assert.equal(r.code, 0, r.out);
  const clone = join(root, "42-fix-sash");
  assert.equal(
    git(clone, "rev-parse", "--abbrev-ref", "HEAD"),
    "issue-42-fix-sash",
  );
  assert.equal(
    git(clone, "rev-parse", "HEAD"),
    git(clone, "rev-parse", "origin/staging"),
  );
  assert.equal(readFileSync(join(clone, "bin", "tool"), "utf8"), "binary\n");
  assert.ok(existsSync(join(clone, ".installed")));
  assert.match(r.out, /skip COPY missing\/path/);
  assert.match(run("new", "42-fix-sash", "x").out, /already exists/);
});

test("brief fills every placeholder and refuses a closed issue", () => {
  const out = join(base, "brief.md");
  const r = run("brief", "42-fix-sash", "42", "ship", out);
  assert.equal(r.code, 0, r.out);
  const text = readFileSync(out, "utf8");
  assert.doesNotMatch(
    text.replace("{BASE} sash", "").replace("{DIR} literally", ""),
    /\{[A-Z_]+\}/,
  );
  assert.match(text, /issue #42 of acme\/widgets: "Fix the \{BASE\} sash"/);
  assert.match(text, /branch `issue-42-fix-sash`/);
  assert.match(text, /`flock \/tmp\/test\.lock <command>`/);
  assert.match(text, /`npm run validate`/);
  assert.match(text, /gh pr merge <n> --squash/);
  assert.match(text, /title is exactly `SHFT-42: <description>`/);
  assert.match(text, /gh issue close 42 --repo acme\/widgets/);
  assert.match(text, /Project rule: never touch \{DIR\} literally/);
  const prepared = run("brief", "42-fix-sash", "42", "prepare", out);
  assert.equal(prepared.code, 0, prepared.out);
  assert.match(readFileSync(out, "utf8"), /Preparation only/);
  const overridden = run("brief", "42-fix-sash", "42", "ship", out, "SHFT-493");
  assert.equal(overridden.code, 0, overridden.out);
  assert.match(
    readFileSync(out, "utf8"),
    /title is exactly `SHFT-493: <description>`/,
  );
  assert.match(
    run("brief", "42-fix-sash", "42", "ship", out, "bad id!").out,
    /bad ticket id/,
  );
  assert.match(run("brief", "42-fix-sash", "7", "ship", out).out, /not open/);
});

test("launch opens an unfocused workspace and starts pi with the brief", () => {
  const prompt = join(base, "brief.md");
  writeFileSync(log, "");
  const r = run("launch", "42-fix-sash", "#42 fix-sash", prompt);
  assert.equal(r.code, 0, r.out);
  assert.match(r.out, /pi started/);
  const calls = readFileSync(log, "utf8");
  assert.match(
    calls,
    /--session test-session workspace create --label #42 fix-sash --cwd \S+42-fix-sash --no-focus/,
  );
  assert.ok(
    calls.includes(
      `pane send-text w9:p1 pi --model openai/gpt-test --approve --skill /opt/skills/self-review-auto "$(cat ${prompt})"`,
    ),
    calls,
  );
});
