#!/usr/bin/env bash
# Kick off a Pi agent on a GitHub issue: a fresh clone in its own folder, a branch cut from the freshly
# fetched base, and a new herdr workspace running pi with a filled brief.
#
#   dispatch.sh check  <name>                           exit 0 if <name> is unused; else print why, exit 1
#   dispatch.sh new    <name> <branch>                  clone into $ROOT/<name>, branch off origin/<base>, set up
#   dispatch.sh brief  <name> <issue> <ship|prepare> <out-file> [<ticket-id>]
#                                                       fill the brief template into <out-file>; the PR title
#                                                       starts with <ticket-id> (default: TICKET with {ISSUE} filled)
#   dispatch.sh launch <name> <label> <prompt-file>     create the workspace, start pi with the prompt file
#
# $ROOT is $KICKOFF_ROOT, else the nearest ancestor of the current directory holding kickoff.conf.
# <name> is "<issue>-<short-kebab-title>", e.g. 201-live-sash-drag. Folders are never reused.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
die() { echo "$*" >&2; exit 1; }

find_root() {
  if [[ -n "${KICKOFF_ROOT:-}" ]]; then
    [[ -f "$KICKOFF_ROOT/kickoff.conf" ]] || die "no kickoff.conf in KICKOFF_ROOT=$KICKOFF_ROOT"
    (cd "$KICKOFF_ROOT" && pwd); return
  fi
  local d="$PWD"
  while [[ "$d" != / ]]; do
    [[ -f "$d/kickoff.conf" ]] && { echo "$d"; return; }
    d="$(dirname "$d")"
  done
  die "no kickoff.conf found above $PWD; set KICKOFF_ROOT"
}

ROOT="$(find_root)"

# kickoff.conf: KEY=value lines, read literally (never sourced). Repeatable keys: COPY, SKILL, SYSTEM_PROMPT.
REPO="" BASE=main REFERENCE="" SESSION="" INSTALL="" MODEL="" LOCK="" VALIDATE="" MERGE=none RULES="" TICKET="#{ISSUE}"
COPY=() SKILL=() SYSTEM_PROMPT=()
expand() { local v="$1"; [[ "$v" == "~/"* ]] && v="$HOME/${v#\~/}"; printf '%s' "$v"; }
while IFS= read -r line || [[ -n "$line" ]]; do
  [[ "$line" =~ ^[[:space:]]*(#|$) ]] && continue
  [[ "$line" =~ ^([A-Z_]+)=(.*)$ ]] || die "kickoff.conf: bad line: $line"
  key="${BASH_REMATCH[1]}" val="${BASH_REMATCH[2]}"
  case "$key" in
    REPO|BASE|REFERENCE|SESSION|INSTALL|MODEL|VALIDATE|MERGE|TICKET) printf -v "$key" '%s' "$val" ;;
    LOCK|RULES) printf -v "$key" '%s' "$(expand "$val")" ;;
    COPY) COPY+=("$val") ;;
    SKILL) SKILL+=("$(expand "$val")") ;;
    SYSTEM_PROMPT) SYSTEM_PROMPT+=("$(expand "$val")") ;;
    *) die "kickoff.conf: unknown key $key" ;;
  esac
done <"$ROOT/kickoff.conf"
[[ "$REPO" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || die "kickoff.conf: REPO must be owner/name"
[[ "$BASE" =~ ^[A-Za-z0-9._/-]+$ ]] || die "kickoff.conf: bad BASE"
t="${TICKET//\{ISSUE\}/1}"; [[ "$t" =~ ^[A-Za-z0-9#][A-Za-z0-9#_-]*$ && "$TICKET" == *"{ISSUE}"* ]] \
  || die "kickoff.conf: TICKET must be a pattern containing {ISSUE}, e.g. SHFT-{ISSUE} (default #{ISSUE})"
[[ "$MERGE" =~ ^(none|merge|squash|rebase)$ ]] || die "kickoff.conf: MERGE must be none, merge, squash or rebase"
SESSION="${KICKOFF_SESSION:-${SESSION:-${HERDR_SESSION:-}}}"
[[ -n "$SESSION" ]] || die "no herdr session: set SESSION in kickoff.conf or run inside herdr"
MODEL="${KICKOFF_MODEL:-$MODEL}"

hr() { herdr --session "$SESSION" "$@"; }
valid_name() { [[ "$1" =~ ^[0-9]+-[a-z0-9][a-z0-9-]{0,40}$ ]] || die "bad folder name '$1' (<issue>-<kebab>, max ~45 chars)"; }

label_collisions() {
  hr workspace list | python3 -I -c '
import json, sys
names = {a.lower() for a in sys.argv[1:]}
for w in json.load(sys.stdin)["result"]["workspaces"]:
    if w["label"].lower() in names:
        print("workspace %s is already labelled %r" % (w["workspace_id"], w["label"]))
' "$@"
}

check() {
  local name="$1" reasons
  valid_name "$name"
  [[ -z "$REFERENCE" || "$name" != "$REFERENCE" ]] || die "$name is the reference checkout"
  reasons="$(label_collisions "$name")"
  [[ -e "$ROOT/$name" ]] && reasons+="${reasons:+$'\n'}$ROOT/$name already exists (folders are not reused)"
  [[ -z "$reasons" ]] && return 0
  echo "$name is taken:"; echo "$reasons" | sed 's/^/  - /'; return 1
}

new() {
  local name="$1" br="$2" r ref="" url p
  check "$name" >/dev/null || { check "$name"; exit 1; }
  git check-ref-format --branch "$br" >/dev/null 2>&1 || die "bad branch name '$br'"
  r="$ROOT/$name"
  [[ -n "$REFERENCE" && -d "$ROOT/$REFERENCE/.git" ]] && ref="$ROOT/$REFERENCE"
  url="${KICKOFF_REPO_URL:-}"
  [[ -z "$url" && -n "$ref" ]] && url="$(git -C "$ref" remote get-url origin)"
  [[ -n "$url" ]] || url="https://github.com/$REPO.git"
  # Borrow objects from the reference checkout to save the download; --dissociate copies them.
  git clone -q ${ref:+--reference-if-able "$ref" --dissociate} "$url" "$r" || { rm -rf "${r:?}"; die "clone of $url failed"; }
  git -C "$r" fetch -q origin "$BASE"
  git -C "$r" checkout -q -b "$br" "origin/$BASE" --no-track
  [[ "$(git -C "$r" rev-parse HEAD)" == "$(git -C "$r" rev-parse "origin/$BASE")" ]] || die "HEAD is not origin/$BASE"
  for p in "${COPY[@]}"; do
    [[ "$p" != /* && "$p" != *..* ]] || die "kickoff.conf: COPY must be a relative path inside the repo: $p"
    [[ -n "$ref" && -e "$ref/$p" ]] || { echo "skip COPY $p (not in the reference checkout)"; continue; }
    mkdir -p "$r/$(dirname "$p")"
    cp -a "$ref/$p" "$r/$(dirname "$p")/"
  done
  if [[ -n "$INSTALL" ]]; then
    (cd "$r" && bash -c "$INSTALL" >"$r/.kickoff-install.log" 2>&1) || die "install failed; see $r/.kickoff-install.log"
    rm -f "$r/.kickoff-install.log"
  fi
  echo "$r: on $br at $(git -C "$r" rev-parse --short HEAD) (origin/$BASE)${INSTALL:+, installed}"
}

brief() {
  local name="$1" issue="$2" mode="$3" out="$4" ticket="${5:-}" r json
  r="$ROOT/$name"
  [[ -d "$r/.git" ]] || die "no repo at $r; run new first"
  [[ "$issue" =~ ^[0-9]+$ ]] || die "issue must be a number"
  [[ "$mode" =~ ^(ship|prepare)$ ]] || die "mode must be ship or prepare"
  [[ -z "$RULES" || -f "$RULES" ]] || die "RULES file $RULES not found"
  [[ -n "$ticket" ]] || ticket="${TICKET//\{ISSUE\}/$issue}"
  [[ "$ticket" =~ ^[A-Za-z0-9#][A-Za-z0-9#_-]*$ ]] || die "bad ticket id '$ticket'"
  json="$(gh issue view "$issue" --repo "$REPO" --json title,url,state)"
  python3 -I "$HERE/fill_brief.py" "$HERE/../assets/brief-$mode.md" "$out" "$json" \
    "ISSUE=$issue" "TICKET=$ticket" "REPO=$REPO" "BASE=$BASE" "DIR=$r" "BRANCH=$(git -C "$r" rev-parse --abbrev-ref HEAD)" \
    "LOCK_FILE=$LOCK" "VALIDATE_CMD=$VALIDATE" "MERGE_METHOD=$MERGE" "RULES_FILE=$RULES"
  echo "wrote $out"
}

launch() {
  local name="$1" label="$2" prompt="$3" r pane i out cmd a
  r="$ROOT/$name"
  [[ -d "$r/.git" ]] || die "no repo at $r"
  [[ -s "$prompt" ]] || die "prompt file $prompt is missing or empty"
  [[ -z "$(label_collisions "$label")" ]] || { label_collisions "$label"; die "label taken; not launching"; }
  # --approve trusts the clone's project-local files, so the session doesn't stop on a trust prompt.
  cmd="pi"
  [[ -n "$MODEL" ]] && cmd+=" --model $(printf '%q' "$MODEL")"
  cmd+=" --approve"
  for a in "${SYSTEM_PROMPT[@]}"; do cmd+=" --append-system-prompt $(printf '%q' "$a")"; done
  for a in "${SKILL[@]}"; do cmd+=" --skill $(printf '%q' "$a")"; done
  cmd+=" \"\$(cat $(printf '%q' "$prompt"))\""
  pane="$(hr workspace create --label "$label" --cwd "$r" --no-focus \
    | python3 -I -c 'import json,sys;print(json.load(sys.stdin)["result"]["root_pane"]["pane_id"])')"
  hr pane send-text "$pane" "$cmd" >/dev/null
  hr pane send-keys "$pane" Enter >/dev/null
  for i in $(seq 1 "${KICKOFF_WAIT:-20}"); do
    sleep 1
    out="$(hr pane get "$pane" 2>/dev/null || true)"
    if grep -q '"agent":"pi"' <<<"$out"; then echo "workspace $label (pane $pane, session $SESSION): pi started"; return 0; fi
  done
  echo "workspace $label (pane $pane, session $SESSION): launched; no confirmation yet, check the pane"
}

cmd="${1:-}"; shift || true
case "$cmd" in
  check) [[ $# -eq 1 ]] || die "usage: dispatch.sh check <name>"; check "$1" ;;
  new) [[ $# -eq 2 ]] || die "usage: dispatch.sh new <name> <branch>"; new "$@" ;;
  brief) [[ $# -eq 4 || $# -eq 5 ]] || die "usage: dispatch.sh brief <name> <issue> <ship|prepare> <out-file> [<ticket-id>]"; brief "$@" ;;
  launch) [[ $# -eq 3 ]] || die "usage: dispatch.sh launch <name> <label> <prompt-file>"; launch "$@" ;;
  *) die "usage: dispatch.sh {check|new|brief|launch} ... (see the header of this script)" ;;
esac
