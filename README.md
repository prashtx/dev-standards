# dev-standards

Defaults for new projects: shared CI, independent Claude PR review, and PR and commit conventions.

- `.github/workflows/`: reusable workflows that project repos call at `@v1`
- `plugins/dev-standards/skills/new-project/`: the skill that sets up a repo, and its templates

## One-time setup

1. Push this repo to GitHub as `dev-standards` and tag it:
   ```sh
   git tag v1 && git push origin main v1
   ```
2. **Only if this repo is private**, let your other repos use its workflows. Public repos still can't call them.
   ```sh
   gh api -X PUT repos/OWNER/dev-standards/actions/permissions/access -f access_level=user
   ```
3. Install the skill on each computer:
   ```sh
   claude plugin marketplace add OWNER/dev-standards
   claude plugin install dev-standards@dev-standards
   ```
4. Create a review token with `claude setup-token` and keep it in a password manager. Each project repo needs it as a secret, because personal GitHub accounts have no account-wide Actions secrets.

### Phone and web sessions

These run in the cloud and don't see plugins installed on your computer. From a Claude Code session with this repo, ask Claude to save `plugins/dev-standards` to your claude.ai account. That copy doesn't follow this repo, so ask again after changing the skill or its templates. Workflow changes don't need it.

## Use

```
/dev-standards:new-project a Go service called billing-api
```

You can also ask in plain words: "use the new-project skill to start a Go service called billing-api".

It also works on existing repos: it adds missing files and never overwrites.

## How review works

- Runs when a PR is opened ready, reopened, or changed from draft to ready. Drafts are skipped.
- Runs in a fresh Claude session on GitHub, using your Claude subscription's usage.
- Advisory only. CI and the PR title are the required checks.
- To review again, run `gh pr ready --undo`, then `gh pr ready`.
- Skipped for forks and Dependabot, which don't get the secret.

## Changing things

Run `scripts/test.sh` first. Workflow changes reach every repo when you move the tag:

```sh
git tag -f v1 && git push -f origin v1
```

For a breaking change, tag `v2` and update repos one at a time. Template changes affect only new repos.
