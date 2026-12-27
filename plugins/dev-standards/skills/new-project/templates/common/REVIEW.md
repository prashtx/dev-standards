# Review rules

Read by the Claude PR review, from the base branch.

## Always flag

- Behaviour that contradicts the PR description
- Swallowed errors, and missing handling of failures from I/O or other services
- Untrusted input reaching a query, shell command, file path or HTML without validation
- Secrets or personal data in code, logs or error messages
- Changed behaviour with no test covering it
- Breaking changes to an API, schema or stored data without a migration path

## Don't flag

- Formatting and anything else the linters check
- Generated files and lockfiles
- Problems that were there before this PR, unless the PR makes them worse
