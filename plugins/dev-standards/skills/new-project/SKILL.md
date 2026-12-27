---
name: new-project
description: Create a new GitHub repo, or bring an existing one up to standard, with CI, independent Claude PR review, AGENTS.md and PR conventions. Use only when the user explicitly asks to start or set up a project this way.
disable-model-invocation: true
---

# New project

`SKILL_DIR` below is the directory holding this file. Request: $ARGUMENTS

## 1. Settle the inputs

You need: name, type (`service`, `webapp`, `android`, `ios`), visibility (default private) and a sentence on what it does. Ask only for what's missing, in one question. For a repo with several types, run the scaffold once per type.

Get the owner from `gh api user --jq .login`. The shared workflows live in `<owner>/dev-standards`; if they're elsewhere, pass `--standards`.

For an existing repo, work on a branch, skip step 2's starter app and finish with a PR instead of pushing to main.

## 2. Create the project locally

Make the app first so generators run in an empty directory, then scaffold. Use current stable versions, not remembered ones.

- **service**: nothing to do; the scaffold includes a small Go server and test.
- **webapp**: `npm create vite@latest <name> -- --template react-ts --no-interactive` unless the user wants another framework. Then `npm install`, add Vitest with one real test, and make sure `lint`, `typecheck`, `test` (`vitest run`) and `build` scripts exist.
- **android**: a minimal Kotlin + Jetpack Compose app, with the Gradle wrapper committed (including its jar) and one unit test.
- **ios**: a minimal SwiftUI app defined by an XcodeGen `project.yml`, with a unit test target. The scheme must have the project's name and run the tests.

Then, in the project directory:

```sh
"$SKILL_DIR/scripts/scaffold.sh" --type <type> --name <name> --owner <owner>
```

It never changes existing files; it lists them as `kept`. Merge anything useful into those by hand, especially `.gitignore`. If the app is in a subdirectory, add `working-directory` under `with:` in the CI file.

Fill in the description in `AGENTS.md` and correct any command that doesn't match. Run every listed command this machine supports, and note the ones you couldn't run.

## 3. Publish

Commit as `chore: set up project` and create the repo:

```sh
gh repo create <owner>/<name> --private --source . --push
```

This first commit goes straight to `main`, because the PR workflows need to exist there. If you can't create repos from this session, ask the user to create an empty one.

## 4. Turn on review and protection

Ask the user to run this in their own terminal and paste the token at its prompt. Never ask for the token in chat, and never read or print it:

```sh
gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo <owner>/<name>
```

They get the token from `claude setup-token` and can reuse it across repos. Confirm with `gh secret list --repo <owner>/<name>`.

Then run `"$SKILL_DIR/scripts/configure-repo.sh" <owner>/<name> <type>...`. Exit code 3 means `main` isn't protected: tell the user, and don't change the repo's visibility to get around it.

## 5. Prove it works

1. On a branch, write a short README and open a **draft** PR.
2. Check that CI runs and the Claude review is skipped.
3. Run `gh pr ready`, then check that the review runs and posts a comment.
4. Leave the merge to the user.

If a workflow can't be found, `dev-standards` is private and not shared; its README has the fix. Read failed logs with `gh run view --log-failed`.

Finish by reporting the repo and PR links, what passed, and anything skipped or left for the user.
