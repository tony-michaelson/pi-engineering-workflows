#!/usr/bin/env bash
# Repository-side inventory for devops-scan: the tracked files that bear on
# CI, delivery, hosting, mobile distribution and operations, the lines of
# workflow files that decide when and where things run, and git refs.
# Reads tracked files and git metadata only; runs nothing from the
# repository; writes only into <outdir>.
#
# usage: inventory.sh <repo> <outdir> [months, default 12]
set -euo pipefail

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
  echo "usage: inventory.sh <repo> <outdir> [months]" >&2
  exit 2
fi
months=${3:-12}
case "$months" in '' | *[!0-9]*) echo "months must be a whole number" >&2; exit 2 ;; esac
mkdir -p "$2"
out=$(cd "$2" && pwd)
cd "$1"
top=$(git rev-parse --show-toplevel)
cd "$top"
export LC_ALL=C

cap=300
since="$months months ago"

git ls-files > "$out/files.txt"

default=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)
{
  echo "repository: $(basename "$top")"
  echo "remote: $(git remote get-url origin 2>/dev/null | sed -E 's|^[a-z]+://[^@/]*@|https://|' || echo none)"
  echo "commit: $(git rev-parse HEAD)"
  echo "branch: $(git rev-parse --abbrev-ref HEAD)"
  echo "default_branch_per_local_clone: ${default:-unknown}"
  echo "scanned: $(date -u +%F)"
  echo "shallow: $(git rev-parse --is-shallow-repository)"
  echo "tracked_files: $(wc -l < "$out/files.txt" | tr -d ' ')"
} > "$out/scope.txt"

section() { # section <title> <extended regex over paths>
  local title=$1 pattern=$2 total
  echo "## $title"
  total=$({ grep -E -c -- "$pattern" "$out/files.txt" || true; })
  { grep -E -- "$pattern" "$out/files.txt" || true; } | awk -v n="$cap" 'NR <= n'
  if [ "$total" -gt "$cap" ]; then echo "(+$((total - cap)) more)"; fi
  echo "($total files)"
  echo
}

{
  section ci '^\.github/(workflows|actions)/|(^|/)(\.gitlab-ci\.yml|Jenkinsfile|azure-pipelines\.ya?ml|bitbucket-pipelines\.yml|\.travis\.yml|cloudbuild\.ya?ml|buildspec\.ya?ml|appveyor\.yml|bitrise\.yml|codemagic\.yaml)$|^\.(circleci|buildkite|drone|woodpecker)/'
  section containers '(^|/)(Dockerfile[^/]*|[^/]*\.dockerfile|\.dockerignore|(docker-)?compose[^/]*\.ya?ml)$'
  section orchestration '(^|/)(Chart\.yaml|values[^/]*\.ya?ml|kustomization\.ya?ml|skaffold\.ya?ml|Tiltfile|helmfile\.ya?ml)$|(^|/)(k8s|kubernetes|helm|charts|manifests|argocd|flux)/'
  section iac '\.(tf|tfvars|hcl|bicep)$|(^|/)(cdk\.json|Pulumi\.ya?ml|serverless\.ya?ml|template\.ya?ml|sst\.config\.[a-z]+|terragrunt\.hcl)$|(^|/)(terraform|infra|infrastructure|ansible|cloudformation|pulumi)/'
  section hosting '(^|/)(Procfile|fly\.toml|vercel\.json|netlify\.toml|wrangler\.(toml|jsonc?)|app\.ya?ml|render\.ya?ml|railway\.(json|toml)|firebase\.json|\.firebaserc|amplify\.yml|nginx[^/]*\.conf|Caddyfile|heroku\.yml|apprunner\.yaml)$'
  section mobile '(^|/)(app\.json|app\.config\.[a-z]+|eas\.json|Fastfile|Appfile|Matchfile|Gemfile|Podfile|[^/]+\.xcconfig|Info\.plist|[^/]+\.entitlements|[^/]+\.xcscheme|project\.pbxproj|build\.gradle(\.kts)?|gradle\.properties|AndroidManifest\.xml|google-services\.json|GoogleService-Info\.plist|pubspec\.yaml|codemagic\.yaml|bitrise\.yml)$|(^|/)(ios|android|fastlane)/[^/]+$'
  section release '(^|/)(CHANGELOG[^/]*|\.releaserc[^/]*|release\.config\.[a-z]+|release-please-config\.json|\.release-please-manifest\.json|\.goreleaser\.ya?ml|lerna\.json|cliff\.toml|\.versionrc[^/]*|VERSION|version\.txt)$|^\.changeset/|(^|/)scripts/[^/]*(release|deploy|publish|promote)[^/]*$'
  section dev-env '^\.devcontainer/|(^|/)(Makefile|justfile|Taskfile\.ya?ml|\.tool-versions|\.nvmrc|\.node-version|\.python-version|\.ruby-version|rust-toolchain(\.toml)?|flake\.nix|shell\.nix|\.envrc|Brewfile|Vagrantfile|\.pre-commit-config\.yaml|lefthook\.yml)$|^\.husky/|(^|/)scripts/[^/]*(setup|bootstrap|install)[^/]*$'
  section upgrades '(^|/)(renovate\.json5?|\.renovaterc[^/]*|dependabot\.ya?ml)$'
  section observability '(^|/)(prometheus[^/]*\.ya?ml|alert[^/]*\.ya?ml|alerts?/[^/]+|grafana/.*|dashboards?/[^/]+|datadog[^/]*\.ya?ml|otel[^/]*\.ya?ml|opentelemetry[^/]*\.ya?ml|sentry\.[^/]+|\.sentryclirc|newrelic\.[^/]+|fluent[^/]*\.conf|vector\.(toml|ya?ml))$'
  section ops-docs '(^|/)(README[^/]*|CONTRIBUTING[^/]*|SECURITY[^/]*|CODEOWNERS|AGENTS\.md|CLAUDE\.md|RELEASING[^/]*|DEPLOY[^/]*)$|(^|/)(runbooks?|playbooks?|postmortems?|incidents?|ops|operations)/|(^|/)docs?/[^/]*(deploy|release|branch|ci|infra|ops|runbook|incident|oncall|on-call)[^/]*$'
  section data-ops '(^|/)(migrations?|migrate|alembic|flyway|liquibase)/|(^|/)scripts/[^/]*(backup|restore|migrate|seed)[^/]*$'
  section secrets-present-not-read '(^|/)\.env(\.[^/]*)?$|\.(pem|key|p8|p12|pfx|jks|keystore|mobileprovision)$|(^|/)(id_rsa|id_ed25519|credentials(\.json)?|secrets?\.(ya?ml|json)|service-account[^/]*\.json)$'
} > "$out/signals.txt"

# The lines of CI files that decide when, where and with what rights things run.
{
  echo "# path:line:text from CI definitions (triggers, branches, tags, environments, permissions, secrets, allowed failures)"
  { git grep -I -n -E \
      -e '^(on|true):|^"on":' \
      -e '^[[:space:]]*(push|pull_request|pull_request_target|workflow_dispatch|workflow_call|workflow_run|schedule|release|merge_group|deployment)[[:space:]]*:' \
      -e '^[[:space:]]*(branches|branches-ignore|tags|tags-ignore|paths|types)[[:space:]]*:' \
      -e '^[[:space:]]*-?[[:space:]]*cron[[:space:]]*:' \
      -e '^[[:space:]]*(environment|runs-on|concurrency|permissions|timeout-minutes|continue-on-error|needs|if)[[:space:]]*:' \
      -e '(secrets|vars)\.[A-Za-z_][A-Za-z0-9_]*' \
      -e '\|\|[[:space:]]*true' \
      -e 'id-token[[:space:]]*:' \
      -- '.github/workflows' '.github/actions' '.gitlab-ci.yml' '.circleci' 'azure-pipelines.yml' 'bitbucket-pipelines.yml' 'bitrise.yml' 'codemagic.yaml' 2>/dev/null || true; } |
    cut -c1-240 | awk 'NR <= 1500'
} > "$out/workflow-lines.txt"

# Actions and reusable workflows, with how each is pinned.
{
  echo "pin	count	action"
  { git grep -I -h -o -E '^[[:space:]]*(-[[:space:]]*)?uses:[[:space:]]*[^[:space:]#]+' -- '.github' 2>/dev/null || true; } |
    sed -E 's/^[[:space:]-]*uses:[[:space:]]*//; s/^["'\'']//; s/["'\'']$//' |
    awk '{
      ref = ""; name = $0; at = index($0, "@")
      if (at) { name = substr($0, 1, at - 1); ref = substr($0, at + 1) }
      if (name ~ /^\.\//) pin = "local"
      else if (ref ~ /^[0-9a-f]{40}$/) pin = "sha"
      else if (ref == "") pin = "none"
      else if (ref ~ /^v?[0-9]/) pin = "tag"
      else pin = "branch"
      n[pin "\t" name]++
    } END { for (k in n) { split(k, p, "\t"); printf "%s\t%d\t%s\n", p[1], n[k], p[2] } }' | sort
} > "$out/actions.txt"

# Branches and tags known to this clone.
{
  echo "## remote branches (last commit date, name)"
  git for-each-ref --sort=-committerdate --format='%(committerdate:short)	%(refname)' refs/remotes |
    { grep -v '/HEAD$' || true; } | sed 's|refs/remotes/||' | awk -v n="$cap" 'NR <= n'
  echo
  echo "remote_branches: $(git for-each-ref refs/remotes | grep -vc '/HEAD$' || true)"
  echo "remote_branches_idle_90_days: $(git for-each-ref --format='%(committerdate:unix)' refs/remotes | awk -v now="$(date +%s)" 'now - $1 > 90 * 86400' | wc -l | tr -d ' ')"
  echo
  echo "## tags (newest 40 of $(git tag | wc -l | tr -d ' '))"
  git for-each-ref --sort=-creatordate --format='%(creatordate:short)	%(refname:short)' refs/tags | awk 'NR <= 40'
} > "$out/refs.txt"

# Shape of the default branch's first-parent history in the window.
if [ -n "$default" ] && git rev-parse --verify --quiet "origin/$default" > /dev/null; then
  git log --first-parent --since="$since" --format='%P	%s' "origin/$default" |
    awk -F'\t' '{
      parents = split($1, p, " ")
      if (parents >= 2) kind = "merge commit (two parents)"
      else if ($2 ~ /\(#[0-9]+\)$/) kind = "single parent, subject ends (#n): squash or rebase of a pull request"
      else kind = "single parent, no pull request number in subject"
      n[kind]++; total++
    } END { printf "commits on origin/%s first-parent history in window: %d\n", branch, total; for (k in n) printf "%d\t%s\n", n[k], k }' branch="$default" \
    > "$out/default-branch-history.txt"
else
  echo "default branch unknown to this clone" > "$out/default-branch-history.txt"
fi

echo "inventory written to $out"
ls -1 "$out"
