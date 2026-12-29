---
name: new-project
description: Create a new GitHub repo, or bring an existing one up to standard, with CI, independent Claude PR review, AGENTS.md and PR conventions. Use only when the user explicitly asks to start or set up a project this way.
---

# New project

Request: $ARGUMENTS

The templates and setup steps live in the `devstd` command in `prashtx/dev-standards`. Always get the current version, so this skill never works from an old copy:

- If `devstd` is on the PATH, use it. It updates itself.
- Otherwise run `git clone -q --depth 1 --branch v1 https://github.com/prashtx/dev-standards "$(mktemp -d)/dev-standards"` and run `devstd` from that folder. If the clone is refused in a cloud session, attach the repo with `add_repo` (read access) and try once more.

`devstd help` lists the commands. In a cloud session (including any started from a phone), read "Cloud sessions" below first.

## Pick the path

- **The repo already has the standard files** (made with `devstd new`): it needs only the app. Skip to "Build the app", work on a branch, and open a PR.
- **An existing repo without them**: run `devstd upgrade <repo> --type <type>`, which opens a PR. After the user merges it, they run `devstd setup <repo>`.
- **No repo yet**: continue here.

You need: name, type (`service`, `webapp`, `android`, `ios`), visibility (default private) and a sentence on what it does. Ask only for what's missing, in one question.

If this machine has the user's own `gh` login, run `devstd new <name> --type <type>` (add `--public` if asked), then clone the repo and build the app on a branch. It asks for the review token in a terminal, which you can't provide: when it reports the token is missing, that's expected, and the user runs `devstd setup <name>` themselves.

## Build the app

Use current stable versions, not remembered ones.

- **service**: the template includes a small Go server and test. Build on that.
- **webapp**: `npm create vite@latest <name> -- --template react-ts --no-interactive` unless the user wants another framework. Then `npm install`, add Vitest with one real test, and make sure `lint`, `typecheck`, `test` (`vitest run`) and `build` scripts exist.
- **android**: a minimal Kotlin + Jetpack Compose app, with the Gradle wrapper committed (including its jar) and one unit test.
- **ios**: a minimal SwiftUI app defined by an XcodeGen `project.yml`, with a unit test target. The scheme must match `scheme` in the CI file and run the tests.

Run generators in an empty temporary folder and copy the result in, without replacing the standard files. Merge anything useful into `.gitignore`. If the app is in a subdirectory, add `working-directory` under `with:` in the CI file.

Fill in the description in `AGENTS.md` and correct any command that doesn't match. Leave the section between the `dev-standards` markers alone: `devstd upgrade` replaces it. Run every listed command this machine supports, and note the ones you couldn't run.

## Prove it works

1. Open a **draft** PR. If GitHub refuses drafts for this repo (a plan limit on some private repos), open a normal one and skip steps 2 and 3.
2. Check that CI runs and the Claude review is skipped.
3. Mark it ready once the review secret is set, then check that the review runs and posts a comment.
4. Leave the merge to the user.

Finish by reporting the repo and PR links, what passed, and anything skipped. If the secret, merge settings or `main` protection aren't confirmed, end with the one command that finishes them, ready to paste into Termux or any shell with `devstd` installed:

```sh
devstd setup <owner>/<name>
```

Never ask for the review token in chat, and never read or print it. Don't make a repo public to get around a protection limit.

## Cloud sessions

GitHub access there covers only attached repos and pushes only branches. `gh pr` commands fail because GraphQL is blocked, and secrets and repo settings are usually refused. Don't look for ways around a refusal, and don't run `devstd new` or `devstd setup`: those are the user's.

- **No repo yet**: suggest the quickest route first, which is for the user to run `devstd new <name> --type <type>` and start a session on that repo. If they'd rather carry on here, call `offer_new_repository`, tell them to leave the repo empty, and end the turn. Once it exists, attach it with `add_repo` (push access). Then run `devstd scaffold --type <type> --name <name> --owner <owner> --dir <folder>`, build the app, run its checks, commit as `chore: set up project` and push to `main`. The PR workflows need to exist there.
- **Open a draft PR**: `gh api repos/<owner>/<name>/pulls -f title=... -f head=... -f base=main -f body=... -F draft=true`
- **Mark it ready**: ask the user to tap "Ready for review" on the PR page, unless a GitHub tool in the session can do it.
- **Check results**: `gh api repos/<owner>/<name>/actions/runs`

Xcode is never available there, and the Android SDK usually isn't. For those projects, CI on the first PR is the first real build: say so.
