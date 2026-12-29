# dev-standards

Defaults for new projects: shared CI, independent Claude PR review, and PR and commit conventions.

- `devstd`: the command that sets up, checks and upgrades repos
- `templates/`: the files it puts in each repo
- `.github/workflows/`: reusable workflows that project repos call at `@v1`
- `routine-prompt.md`: the prompt for the routine that turns issues into PRs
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
devstd setup hello-service                # merge settings, main protection, secrets, label
devstd check hello-service                # show what's missing
devstd upgrade hello-service              # open a PR with the latest template files
```

Types are `service`, `webapp`, `android` and `ios`. Every command is safe to run again.

- **New project:** run `devstd new`, then start a Claude Code session on the repo and describe the app.
- **Existing repo:** run `devstd upgrade REPO --type TYPE`, merge the PR, then run `devstd setup REPO`.
- **Existing repo you don't want restyled:** use `--type legacy` in the same way. The only files it adds are the Claude review and `claude-ready` workflows. `setup` then does the same as for any repo, except that `main` requires a PR but no particular checks. To require your own CI, add its checks to the "Protect main" ruleset on GitHub; `setup` keeps them. To adopt the rest later, run `devstd upgrade REPO` with one of the other types.
- **New review token or routine:** run `devstd setup --rotate-token REPO...` or `--rotate-routine REPO...` with every repo that uses it.

`main` can't be protected in private repos on GitHub's free plan. `setup` says so, and does the rest.

### What `upgrade` changes

In a `legacy` repo, only the two Claude workflows. In any other repo, it:

- **Replaces** the PR template and the `claude-ready`, review and PR title workflows.
- **Replaces the marked section** of `AGENTS.md`. Text outside the markers is yours.
- **Adds** any missing standard file.
- **Leaves alone** your code, `REVIEW.md`, `CLAUDE.md` and the `ci-*.yml` files.

## Issues to PRs

Add the `claude-ready` label to an issue, and Claude opens a PR for it from a cloud session. The label is removed when the session starts, and a comment links to it.

Set up once:

1. At [claude.ai/code/routines](https://claude.ai/code/routines), create a task named `claude-ready` and paste in [`routine-prompt.md`](routine-prompt.md) as its prompt.
2. Select your project repos, and remove any connectors it doesn't need.
3. Choose **API** as the trigger, and save the Fire URL and token in your password manager. The token is shown once.

Then for each repo:

1. Add the repo to the routine on claude.ai.
2. Run `devstd setup REPO` and paste the URL and token when asked. If the repo predates this feature, run `devstd upgrade REPO` and merge the PR first.

How it behaves:

- **Only you can start it.** The label does nothing when anyone else adds it. This works for repos under a personal account, not an organization. In public repos, read an issue before labelling it.
- **If Claude has questions,** it asks on the issue. Reply and add the label again.
- **To have it revise its PR,** comment on the issue or PR and add the label to the issue again.
- **Finished work opens ready,** which starts CI and the review. Unfinished work opens as a draft. Claude never merges.
- **It uses your Claude plan's limits,** and so does the review. A routine accepts 30 starts an hour.
- **Changes to `routine-prompt.md`** don't reach claude.ai by themselves. Paste the new version into the routine.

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
