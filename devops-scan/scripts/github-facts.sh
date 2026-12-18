#!/usr/bin/env bash
# Read-only GitHub facts for devops-scan, through the `gh` CLI the developer
# is already signed in with. Every call is a read (REST GET, or a GraphQL
# query); nothing is created, changed, re-run or deleted. A refused call is
# recorded in github-status.txt and the script goes on. Secret and variable
# values are never requested (GitHub does not return them); only names.
# People's logins are not written.
#
# usage: github-facts.sh <owner/repo> <outdir> [pull requests, default 50] [runs, default 100]
set -uo pipefail

if [ "$#" -lt 2 ] || [ "$#" -gt 4 ]; then
  echo "usage: github-facts.sh <owner/repo> <outdir> [pulls] [runs]" >&2
  exit 2
fi
slug=$1
pulls=${3:-50}
runs=${4:-100}
case "$slug" in */*) ;; *) echo "repository must be owner/repo" >&2; exit 2 ;; esac
case "$pulls$runs" in *[!0-9]*) echo "counts must be whole numbers" >&2; exit 2 ;; esac
[ "$pulls" -gt 100 ] && pulls=100
[ "$runs" -gt 100 ] && runs=100
owner=${slug%%/*}
name=${slug#*/}
mkdir -p "$2"
out=$(cd "$2" && pwd)
status="$out/github-status.txt"
: > "$status"
echo "queried: $(date -u +%F) repository: $slug" >> "$status"

fetch() { # fetch <file stem> <gh api arguments...>
  local stem=$1 err
  shift
  if err=$(gh api "$@" 2>&1 > "$out/github-$stem.json"); then
    echo "ok	$stem	gh api $1" >> "$status"
  else
    rm -f "$out/github-$stem.json"
    echo "refused	$stem	gh api $1: $(printf '%s' "$err" | tr '\n' ' ' | cut -c1-160)" >> "$status"
  fi
}

fetch repo "repos/$slug" --jq '{default_branch, visibility, fork, archived,
  allow_merge_commit, allow_squash_merge, allow_rebase_merge, allow_auto_merge,
  delete_branch_on_merge, allow_update_branch, web_commit_signoff_required,
  security_and_analysis}'

default=$(gh api "repos/$slug" --jq .default_branch 2>/dev/null || true)

# One JSON object per line (the listing is paginated).
fetch branches "repos/$slug/branches?per_page=100" --paginate --jq '.[] | {name, protected}'
fetch rulesets "repos/$slug/rulesets?includes_parents=true" --jq '[.[] | {id, name, target, enforcement, source_type}]'
for id in $(gh api "repos/$slug/rulesets?includes_parents=true" --jq '.[].id' 2>/dev/null || true); do
  fetch "ruleset-$id" "repos/$slug/rulesets/$id" --jq '{name, target, enforcement, conditions, rules,
    bypass_actors: [.bypass_actors[]? | {actor_type, bypass_mode}]}'
done

# The rules in force on each long-lived-looking branch (readable without admin rights),
# and classic branch protection (admin only).
for branch in $(gh api "repos/$slug/branches?per_page=100" --paginate \
  --jq '.[] | select(.protected or (.name | test("^(main|master|trunk|develop|dev|development|staging|stage|qa|uat|prod|production|release.*)$"))) | .name' 2>/dev/null || true) $default; do
  safe=$(printf '%s' "$branch" | tr -c 'A-Za-z0-9._-' '_')
  [ -f "$out/github-rules-$safe.json" ] && continue
  fetch "rules-$safe" "repos/$slug/rules/branches/$branch" --jq '[.[] | {type, parameters, ruleset_id}]'
  fetch "protection-$safe" "repos/$slug/branches/$branch/protection" --jq '{
    required_pull_request_reviews: (.required_pull_request_reviews | if . then {required_approving_review_count, dismiss_stale_reviews, require_code_owner_reviews, require_last_push_approval} else null end),
    required_status_checks: (.required_status_checks | if . then {strict, contexts} else null end),
    enforce_admins: .enforce_admins.enabled, required_linear_history: .required_linear_history.enabled,
    allow_force_pushes: .allow_force_pushes.enabled, allow_deletions: .allow_deletions.enabled,
    required_signatures: .required_signatures.enabled, required_conversation_resolution: .required_conversation_resolution.enabled,
    lock_branch: .lock_branch.enabled}'
done

fetch environments "repos/$slug/environments" --jq '[.environments[]? | {name,
  protection_rules: [.protection_rules[]? | {type, wait_timer, reviewers: (.reviewers | length?)}],
  deployment_branch_policy}]'
fetch deployments "repos/$slug/deployments?per_page=50" --jq '[.[] | {environment, ref, created_at, production_environment}]'
fetch workflows "repos/$slug/actions/workflows?per_page=100" --jq '[.workflows[] | {name, path, state}]'
fetch releases "repos/$slug/releases?per_page=20" --jq '[.[] | {tag_name, target_commitish, prerelease, draft, published_at}]'
fetch secrets "repos/$slug/actions/secrets?per_page=100" --jq '{count: .total_count, names: [.secrets[].name]}'
fetch variables "repos/$slug/actions/variables?per_page=100" --jq '{count: .total_count, names: [.variables[].name]}'
fetch collaborators "repos/$slug/collaborators?per_page=100" --jq 'group_by(.role_name) | map({role: .[0].role_name, count: length})'
fetch alerts "repos/$slug/dependabot/alerts?state=open&per_page=100" --jq 'group_by(.security_advisory.severity) | map({severity: .[0].security_advisory.severity, open: length})'
fetch actions-permissions "repos/$slug/actions/permissions/workflow"

fetch runs "repos/$slug/actions/runs?per_page=$runs" --jq '[.workflow_runs[] | {workflow: .name, event, branch: .head_branch,
  status, conclusion, attempt: .run_attempt, started: .run_started_at, updated: .updated_at,
  seconds: ((.updated_at | fromdateiso8601) - (.run_started_at | fromdateiso8601))}]'
if [ -f "$out/github-runs.json" ]; then
  if err=$(gh api "repos/$slug/actions/runs?per_page=$runs" --jq '
      def pct(p): sort | if length == 0 then null else .[((length - 1) * p | floor)] end;
      [.workflow_runs[] | select(.status == "completed")
        | {w: .name, c: .conclusion, a: .run_attempt, t: .run_started_at,
           s: ((.updated_at | fromdateiso8601) - (.run_started_at | fromdateiso8601))}]
      | group_by(.w) | map({workflow: .[0].w, runs: length,
          from: (map(.t) | min), to: (map(.t) | max),
          passed: (map(select(.c == "success")) | length),
          failed: (map(select(.c == "failure")) | length),
          other: (map(select(.c != "success" and .c != "failure")) | length),
          rerun: (map(select(.a > 1)) | length),
          median_seconds: (map(.s) | pct(0.5)), p90_seconds: (map(.s) | pct(0.9))})' \
      2>&1 > "$out/github-runs-summary.json"); then
    echo "ok	runs-summary	derived from the runs call" >> "$status"
  else
    rm -f "$out/github-runs-summary.json"
    echo "refused	runs-summary	$(printf '%s' "$err" | tr '\n' ' ' | cut -c1-160)" >> "$status"
  fi
fi

# Recent merged pull requests: how they were merged, reviewed and checked. No logins.
fetch pulls graphql -f owner="$owner" -f name="$name" -F count="$pulls" -f query='
  query($owner: String!, $name: String!, $count: Int!) {
    repository(owner: $owner, name: $name) {
      pullRequests(states: MERGED, first: $count, orderBy: {field: UPDATED_AT, direction: DESC}) {
        nodes {
          number baseRefName createdAt mergedAt reviewDecision
          author { __typename }
          commits(last: 1) { totalCount nodes { commit { statusCheckRollup { state } } } }
          approvals: reviews(states: APPROVED) { totalCount }
          mergeCommit { message parents { totalCount } statusCheckRollup { state } }
        }
      }
    }
  }' --jq '[.data.repository.pullRequests.nodes[] | {
    number, base: .baseRefName, opened: .createdAt, merged: .mergedAt,
    hours_open: (((.mergedAt | fromdateiso8601) - (.createdAt | fromdateiso8601)) / 3600 | floor),
    by_bot: (.author.__typename == "Bot"), commits: .commits.totalCount,
    approvals: .approvals.totalCount, review_decision: .reviewDecision,
    method: (if .mergeCommit == null then "unknown"
             elif .mergeCommit.parents.totalCount >= 2 then "merge commit"
             elif (.mergeCommit.message | split("\n")[0] | test("\\(#[0-9]+\\)$")) then "squash"
             else "rebase or other" end),
    checks_on_head_commit: (.commits.nodes[0].commit.statusCheckRollup.state // "none reported"),
    checks_on_merge_commit: (.mergeCommit.statusCheckRollup.state // "none reported")}]'

# Commits on the default branch that no pull request is associated with.
if [ -n "$default" ]; then
  fetch direct-pushes graphql -f owner="$owner" -f name="$name" -f branch="$default" -f query='
    query($owner: String!, $name: String!, $branch: String!) {
      repository(owner: $owner, name: $name) {
        ref(qualifiedName: $branch) { target { ... on Commit { history(first: 100) {
          nodes { committedDate associatedPullRequests { totalCount } }
        } } } }
      }
    }' --jq '.data.repository.ref.target.history.nodes | {commits_examined: length,
      from: (map(.committedDate) | min), to: (map(.committedDate) | max),
      without_pull_request: (map(select(.associatedPullRequests.totalCount == 0)) | length)}'
fi

cat "$status"
