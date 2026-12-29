# dev-standards

Shared workflows, the `devstd` command and the `new-project` skill. See `README.md`.

- Run `scripts/test.sh` before committing. It needs `actionlint`, Go and `jq`.
- Project repos call the workflows at `@v1`. Renaming a workflow, job or input breaks them, and job names are also required check names in `devstd`.
- Pass PR-controlled values (titles, branch names) to shell through `env`, never `${{ }}` inside `run`.
- Put setup steps in `devstd`, not in the skill, so both always match.
- `devstd` must run in Termux: Bash, `git`, `gh` and `jq` only, and no hardcoded `/tmp`.
- `scripts/fake-gh` stands in for GitHub in tests. Extend it when `devstd` makes a new kind of request.
- `routine-prompt.md` is pasted into claude.ai by hand. When it changes, say so in the PR.
- Commit messages follow Conventional Commits.
