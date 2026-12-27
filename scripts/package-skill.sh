#!/usr/bin/env bash
# Build a zip of the skill to upload to claude.ai, for use in cloud sessions.
# claude.ai rejects the disable-model-invocation key, so it is removed here.
set -euo pipefail
cd "$(dirname "$0")/.."
out=$PWD/dist/new-project.zip
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp -R plugins/dev-standards/skills/new-project "$tmp/"
grep -v '^disable-model-invocation:' "$tmp/new-project/SKILL.md" > "$tmp/SKILL.md"
mv "$tmp/SKILL.md" "$tmp/new-project/SKILL.md"
mkdir -p dist; rm -f "$out"
(cd "$tmp" && zip -qr "$out" new-project)
echo "$out"
