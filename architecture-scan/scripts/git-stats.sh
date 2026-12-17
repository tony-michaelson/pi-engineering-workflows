#!/usr/bin/env bash
# History statistics for architecture-scan: churn, bug-fix frequency,
# hotspots, authorship concentration, activity. Reads git history only and
# writes only into <outdir>. Prints no author names.
#
# usage: git-stats.sh <repo> <outdir> [months, default 12]
set -euo pipefail

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
  echo "usage: git-stats.sh <repo> <outdir> [months]" >&2
  exit 2
fi
months=${3:-12}
case "$months" in '' | *[!0-9]*) echo "months must be a whole number" >&2; exit 2 ;; esac
mkdir -p "$2"
out=$(cd "$2" && pwd)
cd "$1"
cd "$(git rev-parse --show-toplevel)"
export LC_ALL=C

since="$months months ago"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

git ls-files > "$tmp/files"

{
  echo "window_months: $months"
  echo "shallow: $(git rev-parse --is-shallow-repository)"
  echo "commits_total: $(git rev-list --count HEAD)"
  echo "commits_in_window: $(git rev-list --count --no-merges --since="$since" HEAD)"
  echo "first_commit: $(git log --reverse --format=%ad --date=short | awk 'NR <= 1')"
  echo "last_commit: $(git log -1 --format=%ad --date=short)"
  echo "authors_total: $(git log --format=%aE | sort -u | wc -l | tr -d ' ')"
  echo "authors_in_window: $(git log --no-merges --since="$since" --format=%aE | sort -u | wc -l | tr -d ' ')"
} > "$out/history.txt"
if [ "$(git rev-parse --is-shallow-repository)" = true ]; then
  echo "note: shallow clone; every number below undercounts" >> "$out/history.txt"
fi

# Commits touching each file that still exists, in the window.
counted() { # stdin: one path per line (repeats) -> "count<TAB>path" for tracked files
  awk 'NR == FNR { tracked[$0] = 1; next } ($0 in tracked) { n[$0]++ }
       END { for (p in n) printf "%d\t%s\n", n[p], p }' "$tmp/files" - | sort -rn
}

git log --no-merges --since="$since" --name-only --format= | counted > "$tmp/churn"
{ echo "commits	path"; head -n 200 "$tmp/churn"; } > "$out/churn.txt"

git log --no-merges --since="$since" --name-only --format= -i -E \
  --grep='(^|[^a-z])(fix|bug|hotfix|revert|regress)' | counted > "$tmp/fix"
{ echo "fix_commits	path"; head -n 200 "$tmp/fix"; } > "$out/fix-churn.txt"

# Hotspots: commits in window x current lines.
{ git grep -I -c '' -- . 2>/dev/null || true; } |
  awk '{ i = match($0, /:[0-9]+$/); if (i) print substr($0, i + 1) "\t" substr($0, 1, i - 1) }' > "$tmp/loc"
awk -F'\t' 'NR == FNR { loc[$2] = $1; next } ($2 in loc) { printf "%d\t%d\t%d\t%s\n", $1 * loc[$2], $1, loc[$2], $2 }' \
  "$tmp/loc" "$tmp/churn" | sort -rn | awk 'NR <= 50' |
  { echo "score	commits	lines	path"; cat; } > "$out/hotspots.txt"

# Authorship concentration per directory (depth 2), without names.
git log --no-merges --since="$since" --name-only --format='@%aE' |
  awk -F/ '
    /^@/ { author = $0; next }
    NF == 0 { next }
    { dir = (NF == 1) ? "(root)" : (NF == 2 ? $1 : $1 "/" $2); changes[dir]++; by[dir SUBSEP author]++ }
    END {
      for (key in by) { split(key, k, SUBSEP); authors[k[1]]++; if (by[key] > top[k[1]]) top[k[1]] = by[key] }
      for (d in changes) printf "%d\t%d\t%d%%\t%s\n", changes[d], authors[d], int(100 * top[d] / changes[d]), d
    }' | sort -rn |
  { echo "file_changes	authors	top_author_share	directory (depth 2)"; cat; } > "$out/authors-by-dir.txt"

# Commits per month, last 24 months.
git log --no-merges --since="24 months ago" --format=%ad --date=format:%Y-%m | sort | uniq -c |
  awk '{ printf "%s\t%d\n", $2, $1 }' | { echo "month	commits"; cat; } > "$out/activity.txt"

echo "git statistics written to $out"
