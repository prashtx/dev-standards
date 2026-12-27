#!/usr/bin/env bash
# Set merge settings and protect main. Safe to run again.
# Usage: configure-repo.sh OWNER/REPO TYPE [TYPE...]
set -euo pipefail
(($# >= 2)) || { sed -n '3s/^# //p' "$0" >&2; exit 2; }
repo=$1; shift
for t in "$@"; do
  case $t in service | webapp | android | ios) ;; *) echo "Unknown type: $t" >&2; exit 2 ;; esac
done

gh api -X PATCH "repos/$repo" --silent \
  -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
  -F delete_branch_on_merge=true \
  -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=PR_BODY
echo "Merge settings: squash only, PR title as commit title"

body=$(printf '%s\n' "$@" | jq -Rn '
  [inputs | "\(.) / build"] + ["pr-title / check"] | map({context: .}) as $checks |
  { name: "Protect main", target: "branch", enforcement: "active",
    conditions: {ref_name: {include: ["~DEFAULT_BRANCH"], exclude: []}},
    rules: [
      {type: "deletion"}, {type: "non_fast_forward"},
      {type: "pull_request", parameters: {
        required_approving_review_count: 0, dismiss_stale_reviews_on_push: false,
        require_code_owner_review: false, require_last_push_approval: false,
        required_review_thread_resolution: false}},
      {type: "required_status_checks", parameters: {
        strict_required_status_checks_policy: false, required_status_checks: $checks}}
    ]}')

err=$(mktemp); trap 'rm -f "$err"' EXIT
if id=$(gh api "repos/$repo/rulesets" --jq '.[] | select(.name == "Protect main") | .id' 2>"$err"); then
  if [[ -n $id ]]; then method=PUT path=repos/$repo/rulesets/$id
  else method=POST path=repos/$repo/rulesets; fi
  if gh api -X "$method" "$path" --input - --silent <<<"$body" 2>"$err"; then
    echo "Protected main: PR and passing checks required"
    exit 0
  fi
fi
cat "$err" >&2
echo "WARNING: main is NOT protected. Private repos need a paid GitHub plan for this." >&2
exit 3
