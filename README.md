# dev-standards

Defaults for new projects: shared CI, independent Claude PR review, and PR and commit conventions.

- `devstd`: the command that sets up, checks and upgrades repos
- `templates/`: the files it puts in each repo
- `.github/workflows/`: reusable workflows that project repos call at `@v1`
- `plugins/dev-standards/`: the Claude Code skill, which runs `devstd` from `v1`

## Install

Works in Termux (`pkg install git gh jq` first) and on Linux:

```sh
gh auth login -s workflow
git clone https://github.com/prashtx/dev-standards ~/.dev-standards
~/.dev-standards/devstd install
```

It updates itself to the `v1` tag each time it runs. Don't edit that clone; use a separate one for changes.

You also need a review token. Run `claude setup-token` once on a computer and keep the result in a password manager.

## Use

```sh
devstd new hello-service --type service   # create a repo and set everything up
devstd setup hello-service                # merge settings, main protection, review secret
devstd check hello-service                # show what's missing
devstd upgrade hello-service              # open a PR with the latest template files
```

Types are `service`, `webapp`, `android` and `ios`. Every command is safe to run again.

- **New project:** run `devstd new`, then start a Claude Code session on the repo and describe the app.
- **Existing repo:** run `devstd upgrade REPO --type TYPE`, merge the PR, then run `devstd setup REPO`.
- **New review token:** run `devstd setup --rotate-token REPO...` with every repo that uses it.

`main` can't be protected in private repos on GitHub's free plan. `setup` says so, and does the rest.

### What `upgrade` changes

- **Replaces** the PR template and the review and PR title workflows.
- **Replaces the marked section** of `AGENTS.md`. Text outside the markers is yours.
- **Adds** any missing standard file.
- **Leaves alone** your code, `REVIEW.md`, `CLAUDE.md` and the `ci-*.yml` files.

## The skill

On a computer:

```sh
claude plugin marketplace add prashtx/dev-standards
claude plugin install dev-standards@dev-standards
```

Then ask in plain words: "use the new-project skill to start a Go service called billing-api".

Phone and web sessions don't see plugins installed on your computer. From a Claude Code session with this repo, ask Claude to package `plugins/dev-standards` so you can save it to your claude.ai account. That's needed again only when `SKILL.md` changes, because the skill downloads everything else from `v1`.

## How review works

- Runs when a PR is opened ready, reopened, or changed from draft to ready. Drafts are skipped.
- Runs in a fresh Claude session on GitHub, using your Claude subscription's usage.
- Advisory only. CI and the PR title are the required checks.
- To review again, run `gh pr ready --undo`, then `gh pr ready`.
- Skipped for forks and Dependabot, which don't get the secret.

## Changing things

Run `scripts/test.sh`, open a PR, and merge it. Then make it live for every repo and every `devstd`:

```sh
devstd release
```

That moves the `v1` tag to `main`, if `main`'s checks have passed. Workflow changes apply at once; template changes reach a repo when you run `devstd upgrade` on it. For a breaking workflow change, tag `v2` and move repos one at a time.
