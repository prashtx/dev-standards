#!/usr/bin/env bash
# Run the script inside claude-ready.yml with stand-ins for gh, curl and sleep.
# shellcheck disable=SC2016  # the stand-ins are written unexpanded on purpose
set -euo pipefail
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; export T
fail() { echo "FAIL: $*" >&2; exit 1; }
sed '1,/^        run: |$/d; s/^          //' .github/workflows/claude-ready.yml > "$T/step.sh"
grep -q FIRE_URL "$T/step.sh" || fail "couldn't extract the script"
mkdir "$T/bin"
printf '%s\n' '#!/usr/bin/env bash' 'echo "gh $*" >> "$T/log"' \
  'case "$*" in *DELETE*) exit "${DELETE_RC:-0}" ;; *comments*) ;; *) echo "${LABELS-claude-ready}" ;; esac' > "$T/bin/gh"
printf '%s\n' '#!/usr/bin/env bash' 'echo "curl $*" >> "$T/log"; cat > "$T/sent"' \
  'while (($#)); do case $1 in -o) o=$2 ;; -H) [[ $2 != @* ]] || cat "${2#@}" > "$T/auth" ;; esac; shift; done' \
  '[[ $STATUS != 000 ]] || exit 28' \
  'echo "{\"claude_code_session_url\":\"https://claude.ai/code/session_1\"}" > "$o"; printf %s "$STATUS"' > "$T/bin/curl"
printf '#!/bin/sh\n' > "$T/bin/sleep"; chmod +x "$T"/bin/*
jq -n '{repository: {full_name: "octo/demo", owner: {login: "octo"}},
  issue: {number: 12, html_url: "https://github.com/octo/demo/issues/12", user: {login: "eve"},
    title: "Quote \" $(touch pwned) `id`", body: "line 1\n\"two\" \\ $HOME"}}' > "$T/event"
run() { # STATUS [VAR=VALUE...]
  : > "$T/log"; rc=0
  (cd "$T" && env PATH="$T/bin:$PATH" STATUS="$1" GITHUB_EVENT_PATH="$T/event" GITHUB_REPOSITORY=octo/demo \
    GITHUB_SERVER_URL=https://github.com GITHUB_RUN_ID=1 RUNNER_TEMP="$T" FIRE_TOKEN=tok \
    FIRE_URL=https://api.anthropic.com/v1/claude_code/routines/trig_01Ab/fire "${@:2}" \
    bash --noprofile --norc -eo pipefail step.sh) > "$T/out" 2>&1 || rc=$?
}
logged() { grep -qF -- "$1" "$T/log" || fail "expected '$1' in: $(<"$T/log")"; }
unlogged() { ! grep -qF -- "$1" "$T/log" || fail "didn't expect '$1' in: $(<"$T/log")"; }

run 200; [[ $rc == 0 ]] || fail "$(<"$T/out")"
logged "DELETE repos/octo/demo/issues/12/labels/claude-ready"; logged "(https://claude.ai/code/session_1)"
unlogged "Bearer"; [[ $(<"$T/auth") == "Authorization: Bearer tok" ]] || fail "bad auth header"
[[ $(jq -r '.text | fromjson | .title, .body, .owner, .issue' "$T/sent") == "$(jq -r '.issue.title, .issue.body, "octo", 12' "$T/event")" ]] || fail "issue text was changed"
[[ ! -e $T/pwned ]] || fail "issue text was executed"

run 200 DELETE_RC=1; [[ $rc == 0 ]] || fail "a failed label removal should not fail the job"
logged "(https://claude.ai/code/session_1)"; logged "Please remove it"

run 200 LABELS=bug; [[ $rc == 0 ]] || fail "re-run failed"; unlogged curl
run 200 FIRE_TOKEN=; [[ $rc == 1 ]] || fail "ran without a token"; unlogged curl; logged "devstd setup octo/demo"
run 200 FIRE_URL=https://evil.test/v1/claude_code/routines/trig_1/fire; [[ $rc == 1 ]] || fail "accepted a bad URL"; unlogged curl
run 503; [[ $rc == 1 && $(grep -c ^curl "$T/log") == 3 ]] || fail "503 should be tried three times"
for s in 000 400 401 404 429 500; do
  run "$s"; [[ $rc == 1 && $(grep -c ^curl "$T/log") == 1 ]] || fail "$s should be tried once"
  logged "Couldn't start Claude"; unlogged DELETE
done
echo "claude-ready: all tests passed"
