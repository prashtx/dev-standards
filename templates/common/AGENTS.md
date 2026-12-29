# __NAME__

<!-- One or two sentences: what this project does and who uses it. -->

## Commands

__COMMANDS__

Run all of these before opening or updating a PR. CI runs the same checks.

<!-- dev-standards:start (replaced by `devstd upgrade`; put project rules outside this section) -->
## Working in this repo

- Never commit to `main`. Branch as `<type>/<short-description>`, e.g. `feat/login-form`.
- Add or update tests with every behaviour change. A bug fix starts with a test that fails without it.
- Keep a change to one purpose. Put unrelated cleanup in its own PR.
- Ask before adding a dependency that the standard library or an existing one could cover.
- Never commit secrets, `.env` files, signing keys or keystores.

## Commit messages

[Conventional Commits](https://www.conventionalcommits.org): `<type>(<optional scope>): <summary>`

- Types: `feat`, `fix`, `docs`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, `revert`.
- Summary: imperative, no full stop, 72 characters at most.
- Body, when the reason isn't obvious: why the change is needed, not a retelling of the diff.
- Mark breaking changes with `!` and explain them in a `BREAKING CHANGE:` footer.

## Pull requests

- PRs are squash-merged and the title becomes the commit message, so it must follow the format above. CI checks it.
- Fill in the PR template. Say what you tested and what you didn't.
- Open as a draft while work is unfinished: `gh pr create --draft`.
- Run `gh pr ready` when it's finished. That starts an independent Claude review.
- In Claude cloud sessions `gh pr` commands are blocked: open PRs with `gh api`, and ask the user to tap "Ready for review".
- Fix each review finding or reply saying why not. Don't resolve one silently.
- New pushes don't trigger another review. After large changes, run `gh pr ready --undo`, then `gh pr ready`.
- Don't merge unless the user asks.
<!-- dev-standards:end -->
