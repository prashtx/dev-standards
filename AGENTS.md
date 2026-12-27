# dev-standards

Shared workflows and the `new-project` skill. See `README.md`.

- Run `scripts/test.sh` before committing. It needs `actionlint` and Go.
- Project repos call the workflows at `@v1`. Renaming a workflow, job or input breaks them, and job names are also required check names in `configure-repo.sh`.
- Pass PR-controlled values (titles, branch names) to shell through `env`, never `${{ }}` inside `run`.
- Commit messages follow Conventional Commits.
