#!/usr/bin/env bash
# Run devstd against a fake GitHub (scripts/fake-gh) and local git repos.
# shellcheck disable=SC2016  # backticks in the test text are literal
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export HOME=$T/home FAKE=$T/fake DEVSTD_STANDARDS=octo/dev-standards DEVSTD_GIT_BASE=$T/fake/git
export GIT_CONFIG_NOSYSTEM=1
unset GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL TERMUX_VERSION PREFIX
mkdir -p "$HOME" "$FAKE/git" "$T/bin"
cp scripts/fake-gh "$T/bin/gh"
export PATH=$T/bin:$PATH
G=$FAKE/git/octo
fail() { echo "FAIL: $*" >&2; exit 1; }
has() { grep -qF -- "$2" <<<"$1" || fail "expected '$2' in: $1"; }
hasnt() { ! grep -qF -- "$2" <<<"$1" || fail "didn't expect '$2' in: $1"; }
# Run with no terminal. Puts output in $out and the exit code in $rc.
run() { rc=0; out=$(setsid -w "$root/devstd" "$@" 2>&1 </dev/null) || rc=$?; }
# Run in a terminal. $1 answers the prompts in turn, separated by "|".
run_tty() {
  local answers; IFS='|' read -ra answers <<<"$1"; shift; rc=0; : > "$T/tty"
  {
    n=0
    for a in "${answers[@]}"; do
      n=$((n + 1))
      for _ in {1..200}; do [[ $(grep -cE "Paste|Fire URL" "$T/tty") -lt $n ]] || break; sleep 0.05; done
      echo "$a"
    done
  } | script -qefc "$root/devstd $*" "$T/tty" >/dev/null 2>&1 || rc=$?
  out=$(<"$T/tty")
}
want() { [[ $rc == "$1" ]] || fail "exit code $rc, expected $1: $out"; }

# new: everything in one go
fire=https://api.anthropic.com/v1/claude_code/routines/trig_01Ab/fire
run_tty "sk-ant-oat-abc|$fire|sk-ant-oat-fire" new svc --type service; want 0
has "$out" "All set."; hasnt "$out" "sk-ant-oat-abc"
[[ $(<"$G/svc.git/secrets/CLAUDE_CODE_OAUTH_TOKEN") == sk-ant-oat-abc ]] || fail "wrong secret stored"
hasnt "$(<"$FAKE/log")" "sk-ant-oat-abc"
hasnt "$out" "sk-ant-oat-fire"; hasnt "$(<"$FAKE/log")" "sk-ant-oat-fire"
[[ $(<"$G/svc.git/secrets/CLAUDE_ROUTINE_URL")$(<"$G/svc.git/secrets/CLAUDE_ROUTINE_TOKEN") == "${fire}sk-ant-oat-fire" ]] || fail "wrong routine stored"
has "$(<"$G/svc.git/label")" "name=claude-ready"
has "$(<"$FAKE/log")" "gh repo create octo/svc --private"
has "$(git -C "$G/svc.git" log -1 --format=%ae)" "7+octo@users.noreply.github.com"
hasnt "$(git -C "$G/svc.git" log -1 --format=%B)" "skip ci"
[[ $(jq -c '[.rules[] | .parameters.required_status_checks // [] | .[].context]' "$G/svc.git/ruleset") == '["service / build","pr-title / check"]' ]] || fail "wrong checks"

# check is clean, setup and upgrade have nothing to do
run check svc; want 0
run setup octo/svc; want 0; hasnt "$out" "done"
run upgrade svc; want 0; has "$out" "up to date"
run new svc --type service; want 1; has "$out" "already has code"

# adding a check keeps the user's own protection rules
jq '.bypass_actors = [{actor_id: 5}] | .rules += [{type: "required_signatures"}]
  | (.rules[] | select(.type == "pull_request").parameters.required_approving_review_count) = 1
  | (.rules[] | select(.type == "required_status_checks").parameters)
    |= (.strict_required_status_checks_policy = true | .required_status_checks = [{context: "mine", integration_id: 3}])' \
  "$G/svc.git/ruleset" > "$T/custom"; cp "$T/custom" "$G/svc.git/ruleset"
run setup svc; want 0; has "$out" "done  main protected"
diff <(jq -S '(.rules[] | select(.type == "required_status_checks").parameters.required_status_checks) += [{context: "service / build"}, {context: "pr-title / check"}]' "$T/custom") \
  <(jq -S . "$G/svc.git/ruleset") || fail "changed the user's protection rules"

# new for a type with no starter app; empty repo made by hand; no terminal; free plan
git init -q --bare -b main "$G/web.git"
DENY_RULES=1 run new web --type webapp; want 1
has "$out" "exists and is empty"; has "$out" "NOT protected"; has "$out" "reviews will fail"; has "$out" "devstd setup octo/web"
has "$(git -C "$G/web.git" log -1 --format=%B)" "[skip ci]"
run check web; want 1; has "$out" "review secret (devstd setup)"; has "$out" "off      claude-ready"

# one token prompt covers several repos, and --rotate-token replaces it
run_tty "sk-ant-oat-two|" setup web svc --rotate-token; want 0; has "$out" "claude-ready issues are off"
[[ $(<"$G/svc.git/secrets/CLAUDE_ROUTINE_TOKEN") == sk-ant-oat-fire ]] || fail "routine changed"
[[ $(<"$G/web.git/secrets/CLAUDE_CODE_OAUTH_TOKEN")$(<"$G/svc.git/secrets/CLAUDE_CODE_OAUTH_TOKEN") == sk-ant-oat-twosk-ant-oat-two ]] || fail "not rotated"
[[ $(grep -c "Paste your" <<<"$out") == 1 ]] || fail "asked for the token more than once"

# the routine: a bad URL is refused, and one answer covers several repos
run_tty "https://example.test/trig_1/fire" setup web; want 1; has "$out" "isn't a routine's Fire URL"
run_tty "$fire|sk-ant-oat-new" setup web svc --rotate-routine; want 0
[[ $(cat "$G"/{web,svc}.git/secrets/CLAUDE_ROUTINE_TOKEN) == sk-ant-oat-newsk-ant-oat-new ]] || fail "routine not rotated"

# upgrade a repo made before AGENTS.md had markers, with local edits
w=$T/w; git clone -q "$G/svc.git" "$w"
git -C "$w" config user.name t; git -C "$w" config user.email t@t
sed -i -e '/dev-standards:/d' -e 's/^- Keep a change.*/- old rule/' "$w/AGENTS.md"
printf '\n## Deploying\n\nmine & \\1 `x`\n' >> "$w/AGENTS.md"
echo "# old" >> "$w/.github/workflows/claude-review.yml"
echo "# my setting" >> "$w/.github/workflows/ci-service.yml"
echo "my rules" > "$w/REVIEW.md"; rm -r "$w/cmd"
git -C "$w" commit -qam old; git -C "$w" push -q
run check svc; want 1; has "$out" "updated  AGENTS.md"
run upgrade svc; want 0; has "$out" "Opened https://example.test/pr/1"
b=$(git -C "$G/svc.git" for-each-ref --format='%(refname:short)' 'refs/heads/chore/*')
[[ $(git -C "$G/svc.git" diff --name-only main "$b" | tr '\n' ' ') == ".github/workflows/claude-review.yml AGENTS.md " ]] || fail "upgrade touched the wrong files"
a=$(git -C "$G/svc.git" show "$b:AGENTS.md")
has "$a" "dev-standards:start"; has "$a" 'mine & \1 `x`'; hasnt "$a" "old rule"
[[ $(grep -c '^## Working in this repo' <<<"$a") == 1 ]] || fail "duplicated section"
run upgrade svc; want 0; has "$out" "Already open"
git -C "$G/svc.git" update-ref refs/heads/main "$b"; rm "$G/svc.git/pr"
run upgrade svc; want 0; has "$out" "up to date"

# bring in a repo that has its own AGENTS.md, then a second type
git init -q --bare -b main "$G/old.git"; w=$T/old; git clone -q "$G/old.git" "$w" 2>/dev/null
echo "# Mine" > "$w/AGENTS.md"; echo "module x" > "$w/go.mod"
git -C "$w" add -A; git -C "$w" -c user.name=t -c user.email=t@t commit -qm i; git -C "$w" push -q origin HEAD:main
run setup old; want 1; has "$out" "devstd upgrade octo/old --type"
run upgrade old; want 1; has "$out" "isn't using dev-standards"
run upgrade old --type service; want 0; hasnt "$out" "cmd/server"
b=$(git -C "$G/old.git" for-each-ref --format='%(refname:short)' 'refs/heads/chore/*')
[[ $(git -C "$G/old.git" show "$b:AGENTS.md" | head -1) == "# Mine" ]] || fail "lost AGENTS.md"
[[ $(git -C "$G/old.git" show "$b:go.mod") == "module x" ]] || fail "changed go.mod"

# legacy: only the two Claude workflows, plus merge settings and protection
git init -q --bare -b main "$G/js.git"; w=$T/js; git clone -q "$G/js.git" "$w" 2>/dev/null
mkdir -p "$w/.github/workflows"; echo "on: push" > "$w/.github/workflows/ci-test.yml"; echo "# Mine" > "$w/CLAUDE.md"
git -C "$w" add -A; git -C "$w" -c user.name=t -c user.email=t@t commit -qm i; git -C "$w" push -q origin HEAD:main
run upgrade js; want 1; has "$out" "or legacy"
run upgrade js --type legacy; want 0
b=$(git -C "$G/js.git" for-each-ref --format='%(refname:short)' 'refs/heads/chore/*')
[[ $(git -C "$G/js.git" diff --name-only main "$b" | tr '\n' ' ') == ".github/workflows/claude-ready.yml .github/workflows/claude-review.yml " ]] || fail "legacy changed other files"
! git -C "$G/js.git" grep -qE '__[A-Z]+__' "$b" || fail "unfilled placeholder in legacy"
has "$(<"$G/js.git/pr")" "only the"
git -C "$G/js.git" update-ref refs/heads/main "$b"; rm "$G/js.git/pr"
run_tty "sk-ant-oat-js|$fire|sk-ant-oat-fire" setup js; want 0
has "$out" "done  merge settings"; has "$out" "main protected: PRs required"
[[ $(jq -c '[.rules[].type]' "$G/js.git/ruleset") == '["deletion","non_fast_forward","pull_request"]' ]] || fail "wrong legacy rules"
run setup js; want 0; hasnt "$out" "done"
[[ $(<"$G/js.git/secrets/CLAUDE_ROUTINE_TOKEN") == sk-ant-oat-fire && -e $G/js.git/label ]] || fail "legacy setup incomplete"
run check js; want 0
run upgrade js; want 0; has "$out" "up to date"
run upgrade js --type service; want 0; has "$out" "created  .github/workflows/ci-service.yml"
b=$(git -C "$G/js.git" for-each-ref --sort=-committerdate --format='%(refname:short)' 'refs/heads/chore/*' | while read -r x; do
  if git -C "$G/js.git" cat-file -e "$x:.github/workflows/ci-service.yml" 2>/dev/null; then echo "$x"; fi; done)
git -C "$G/js.git" update-ref refs/heads/main "$b"
run setup js; want 0
[[ $(jq -c '[.rules[] | .parameters.required_status_checks // [] | .[].context]' "$G/js.git/ruleset") == '["service / build","pr-title / check"]' ]] || fail "checks not added when leaving legacy"
run upgrade svc --type legacy; want 1; has "$out" "already has the full setup"
run new js2 --type legacy; want 1

# the standards repo has workflows with the same names, so leave it alone
cp -R "$G/js.git" "$G/dev-standards.git"
run upgrade dev-standards; want 1; has "$out" "edit it directly"
run setup dev-standards; want 1; has "$out" "nothing to set up"
rm -r "$G/dev-standards.git"

# bad input
SCOPES="repo" run upgrade svc; want 1; has "$out" "gh auth refresh -s workflow"
run setup nope; want 1; has "$out" "can't open octo/nope"
run new x --type rust; want 1
run upgrade; want 1

# install, release and self-update, from a clone with its own origin
unset DEVSTD_STANDARDS
git init -q --bare -b main "$G/dev-standards.git"
s=$T/src; mkdir "$s"; cp -R devstd templates "$s"; git init -q -b main "$s"
c() { git -C "$s" -c user.name=t -c user.email=t@t "$@"; }
c add -A; c commit -qm one; c remote add origin "$G/dev-standards.git"; c push -q origin main
git clone -q "$G/dev-standards.git" "$HOME/.dev-standards"
"$HOME/.dev-standards/devstd" install >/dev/null
d=$HOME/.local/bin/devstd
[[ $("$d" release) == "v1 moved from  to "* ]] || fail "release"
echo >> "$s/devstd"; c commit -qam failing; c push -q origin main
if o=$(CHECKS=failure "$d" release 2>&1); then fail "released with failing checks"; fi
has "$o" "test: failure"
sed -i 's/^Usage:/Usage v2:/' "$s/devstd"; c commit -qam two; c push -q origin main
"$d" release >/dev/null
has "$("$d" check svc 2>&1 || true)" "octo/svc"
has "$("$d" help)" "Usage v2:"
echo x > "$HOME/.dev-standards/junk"; echo y >> "$s/devstd"; c commit -qam three; c push -q origin main; "$d" release >/dev/null
has "$("$d" check svc 2>&1 || true)" "local changes"
TERMUX_VERSION=1 PREFIX=$T/usr "$d" install >/dev/null; [[ -L $T/usr/bin/devstd ]] || fail "termux install"
echo "devstd: all tests passed"
