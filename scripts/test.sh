#!/usr/bin/env bash
# Lint the workflows, check what the scaffold produces and test devstd. Needs actionlint;
# uses shellcheck and claude when they are installed.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
export DEVSTD_STANDARDS=octo/dev-standards
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

actionlint
if command -v shellcheck >/dev/null; then shellcheck devstd scripts/*; fi
# Not --strict: plugin.json has no version on purpose, so installs follow commits.
if command -v claude >/dev/null; then claude plugin validate .; fi

for type in service webapp android ios; do
  d=$tmp/$type
  ./devstd scaffold --type "$type" --name demo --owner octo --dir "$d" >/dev/null
  if grep -rnE '__[A-Z]+__' "$d"; then fail "unfilled placeholder in $type"; fi
  git -C "$d" init -q
  (cd "$d" && actionlint)
  for f in "$d"/.github/workflows/*.yml; do
    used=$(sed -n 's#.*octo/dev-standards/\(.*\)@v1$#\1#p' "$f")
    [[ -n $used && -f $root/$used ]] || fail "$f calls a missing workflow"
  done
  echo mine > "$d/AGENTS.md"
  again=$(./devstd scaffold --type "$type" --name demo --owner octo --dir "$d")
  [[ $again != *created* ]] || fail "second run created files for $type"
  [[ $(<"$d/AGENTS.md") = mine ]] || fail "scaffold overwrote a file"
done
(cd "$tmp/service" && go vet ./... && go test ./...)
./scripts/test-devstd.sh
./scripts/test-claude-ready.sh
echo "All checks passed"
