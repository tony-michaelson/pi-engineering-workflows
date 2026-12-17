#!/usr/bin/env bash
# Mechanical inventory of a git repository for architecture-scan.
# Reads tracked files only; runs nothing from the repository; writes only
# into <outdir>.
#
# usage: inventory.sh <repo> <outdir>
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "usage: inventory.sh <repo> <outdir>" >&2
  exit 2
fi
mkdir -p "$2"
out=$(cd "$2" && pwd)
cd "$1"
top=$(git rev-parse --show-toplevel)
cd "$top"
export LC_ALL=C

cap=300

git ls-files > "$out/files.txt"

{
  echo "repository: $(basename "$top")"
  echo "commit: $(git rev-parse HEAD)"
  echo "branch: $(git rev-parse --abbrev-ref HEAD)"
  echo "scanned: $(date -u +%F)"
  echo "shallow: $(git rev-parse --is-shallow-repository)"
  echo "uncommitted_changes: $(git status --porcelain | wc -l | tr -d ' ')"
  echo "tracked_files: $(wc -l < "$out/files.txt" | tr -d ' ')"
  echo "submodules: $(git ls-files --stage | awk '$1 == "160000"' | wc -l | tr -d ' ')"
} > "$out/scope.txt"

# Lines per tracked text file (binary files are skipped by -I), as "lines<TAB>path".
{ git grep -I -c '' -- . 2>/dev/null || true; } |
  awk '{ i = match($0, /:[0-9]+$/); if (i) print substr($0, i + 1) "\t" substr($0, 1, i - 1) }' \
  > "$out/loc-by-file.txt"

awk -F'\t' '{
  n = split($2, parts, "/"); base = parts[n]
  ext = "(none)"; if (match(base, /\.[A-Za-z0-9_+-]+$/) && RSTART > 1) ext = substr(base, RSTART)
  lines[ext] += $1; files[ext]++
} END { for (e in lines) printf "%d\t%d\t%s\n", lines[e], files[e], e }' "$out/loc-by-file.txt" |
  sort -rn | { echo "lines	files	extension"; cat; } > "$out/loc-by-ext.txt"

awk -F'\t' '{
  n = split($2, parts, "/")
  dir = (n == 1) ? "(root)" : (n == 2 ? parts[1] : parts[1] "/" parts[2])
  lines[dir] += $1; files[dir]++
} END { for (d in lines) printf "%d\t%d\t%s\n", lines[d], files[d], d }' "$out/loc-by-file.txt" |
  sort -rn | { echo "lines	files	directory (depth 2)"; cat; } > "$out/loc-by-dir.txt"

sort -rn "$out/loc-by-file.txt" | awk 'NR <= 50' |
  { echo "lines	path"; cat; } > "$out/largest-files.txt"

# Directories to depth 3 with tracked-file counts.
awk -F/ '{
  path = ""
  for (i = 1; i < NF && i <= 3; i++) { path = (i == 1) ? $1 : path "/" $i; count[path]++ }
} END { for (p in count) printf "%s\t%d\n", p, count[p] }' "$out/files.txt" |
  sort | { echo "directory	tracked files"; cat; } > "$out/dirs.txt"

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
  section manifests '(^|/)(package\.json|pnpm-workspace\.yaml|turbo\.json|nx\.json|lerna\.json|deno\.jsonc?|Cargo\.toml|go\.(mod|work)|pyproject\.toml|setup\.(py|cfg)|requirements[^/]*\.txt|Pipfile|Gemfile|pom\.xml|build\.gradle(\.kts)?|settings\.gradle(\.kts)?|[^/]+\.(csproj|fsproj|sln)|composer\.json|mix\.exs|Package\.swift|pubspec\.yaml|CMakeLists\.txt|Makefile|justfile|Taskfile\.ya?ml|flake\.nix|WORKSPACE(\.bazel)?|BUILD(\.bazel)?|MODULE\.bazel)$'
  section lockfiles-and-toolchains '(^|/)(package-lock\.json|pnpm-lock\.yaml|yarn\.lock|bun\.lockb?|Cargo\.lock|go\.sum|poetry\.lock|uv\.lock|Pipfile\.lock|Gemfile\.lock|composer\.lock|mix\.lock|flake\.lock|\.nvmrc|\.node-version|\.python-version|\.ruby-version|\.tool-versions|rust-toolchain(\.toml)?|\.sdkmanrc)$'
  section runtime '(^|/)(Dockerfile[^/]*|[^/]*\.dockerfile|(docker-)?compose[^/]*\.ya?ml|Procfile|serverless\.ya?ml|fly\.toml|vercel\.json|netlify\.toml|wrangler\.(toml|jsonc?)|app\.ya?ml|Chart\.yaml|kustomization\.ya?ml|skaffold\.ya?ml|Tiltfile|[^/]+\.(tf|tfvars|hcl|bicep)|cdk\.json|Pulumi\.ya?ml|template\.ya?ml)$|(^|/)(k8s|kubernetes|helm|charts|deploy|deployment|infra|infrastructure|terraform|ansible)/'
  section ci '^\.github/(workflows|actions)/|(^|/)(\.gitlab-ci\.yml|Jenkinsfile|azure-pipelines\.ya?ml|bitbucket-pipelines\.yml|\.travis\.yml|cloudbuild\.ya?ml|buildspec\.ya?ml)$|^\.(circleci|buildkite|drone|woodpecker)/'
  section docs '(^|/)(README[^/]*|ARCHITECTURE[^/]*|architecture\.md|CONTRIBUTING[^/]*|SECURITY[^/]*|CHANGELOG[^/]*|LICEN[CS]E[^/]*|NOTICE[^/]*|CODEOWNERS|AGENTS\.md|CLAUDE\.md|GEMINI\.md|\.cursorrules)$|(^|/)(adr|adrs|decisions|rfcs?|specs?|design-docs?|runbooks?)/|^docs?/'
  section data '(^|/)(migrations?|migrate|schema|schemas|db|database|prisma|drizzle|alembic|flyway|liquibase|seeds?)/|\.(sql|prisma|proto|graphqls?|avsc|thrift)$|(^|/)(openapi|swagger)[^/]*\.(ya?ml|json)$'
  section tests '(^|/)(tests?|__tests__|spec|specs|e2e|integration|fixtures|testdata|__mocks__|cypress|playwright)/|(_test|\.test|\.spec|_spec|Tests?)\.[A-Za-z]+$|(^|/)test_[^/]+\.py$'
  section quality '(^|/)(\.eslintrc[^/]*|eslint\.config\.[a-z]+|biome\.jsonc?|\.prettierrc[^/]*|tsconfig[^/]*\.json|ruff\.toml|\.flake8|mypy\.ini|\.pylintrc|\.golangci\.ya?ml|clippy\.toml|rustfmt\.toml|\.rubocop\.yml|checkstyle[^/]*\.xml|\.editorconfig|\.dependency-cruiser\.[a-z]+|sonar-project\.properties|\.pre-commit-config\.yaml|lefthook\.yml|codecov\.ya?ml|\.codeclimate\.yml|stryker\.conf\.[a-z]+|renovate\.json5?|\.renovaterc[^/]*|dependabot\.ya?ml)$|^\.husky/'
  section config '(^|/)(\.env\.(example|sample|template|dist)|[^/]*\.env\.example|config|configs|settings|conf)(/|$)|(^|/)(application[^/]*\.(ya?ml|properties)|appsettings[^/]*\.json)$'
  section generated '(^|/)(generated|__generated__|gen|\.generated)/|\.(pb|gen|generated|g)\.[A-Za-z]+$|_pb2(_grpc)?\.py$|\.min\.(js|css)$'
  section secrets-present-not-read '(^|/)\.env(\.[^/]*)?$|\.(pem|key|p12|pfx|jks|keystore)$|(^|/)(id_rsa|id_ed25519|credentials(\.json)?|secrets?\.(ya?ml|json))$'
} > "$out/signals.txt"

# Entry-point candidates, by content. Fixed patterns; text files only.
{
  echo "# path:line:text for lines that look like a process or program entry point (test files left out)"
  { git grep -I -n -E \
      -e '^func main\(' \
      -e '^(pub )?(async )?fn main\(' \
      -e 'if __name__ == .__main__.' \
      -e 'public static (async )?(void|int|Task) [Mm]ain\(' \
      -e '^(CMD|ENTRYPOINT) ' \
      -e '^[[:space:]]*"(bin|main|start|serve|dev)"[[:space:]]*:' \
      -e '\.listen\(' \
      -e '(createServer|serve|ListenAndServe|uvicorn\.run|app\.run|runApp|SpringApplication\.run|Bun\.serve|Deno\.serve)\(' \
      -- . ':!*/test/*' ':!*/tests/*' ':!*/e2e/*' ':!*/__tests__/*' ':!*.test.*' ':!*.spec.*' ':!*_test.*' ':!*.md' ':!*.lock' ':!*-lock.json' ':!*-lock.yaml' 2>/dev/null || true; } |
    cut -c1-240 | awk 'NR <= 400'
} > "$out/entrypoints.txt"

echo "inventory written to $out"
ls -1 "$out"
