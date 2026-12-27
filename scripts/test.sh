#!/usr/bin/env bash
# Lint the workflows and check what the scaffold produces. Needs actionlint;
# uses shellcheck and claude when they are installed.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD skill=$PWD/plugins/dev-standards/skills/new-project
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

actionlint
if command -v shellcheck >/dev/null; then shellcheck scripts/*.sh "$skill"/scripts/*.sh; fi
# Not --strict: plugin.json has no version on purpose, so installs follow commits.
if command -v claude >/dev/null; then claude plugin validate .; fi

for type in service webapp android ios; do
  d=$tmp/$type
  "$skill/scripts/scaffold.sh" --type "$type" --name demo --owner octo --dir "$d" >/dev/null
  if grep -rnE '__[A-Z]+__' "$d"; then fail "unfilled placeholder in $type"; fi
  git -C "$d" init -q
  (cd "$d" && actionlint)
  for f in "$d"/.github/workflows/*.yml; do
    used=$(sed -n 's#.*octo/dev-standards/\(.*\)@v1$#\1#p' "$f")
    [[ -n $used && -f $root/$used ]] || fail "$f calls a missing workflow"
  done
  echo mine > "$d/AGENTS.md"
  again=$("$skill/scripts/scaffold.sh" --type "$type" --name demo --owner octo --dir "$d")
  [[ $again != *created* ]] || fail "second run created files for $type"
  [[ $(<"$d/AGENTS.md") = mine ]] || fail "scaffold overwrote a file"
done
(cd "$tmp/service" && go vet ./... && go test ./...)
echo "All checks passed"
