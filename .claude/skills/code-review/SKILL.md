---
name: code-review
description: How to review code changes and prepare them for review in this project — review priorities (correctness, security, tests, design), a severity scale, how to write actionable comments, and the author's pre-review checklist. Use when reviewing a diff, merge request or pull request, responding to review comments, or before requesting a review.
metadata:
  version: '1.0.0'
  author: Smart Guide skill library
  smartguide-match-any: 'web mobile backend'
---

# Code review

The goal of review is to keep the codebase healthy and ship correct changes quickly. Review the change, not the person. Approve when the change improves the codebase overall, even if it is not how you would have written it.

## Author: before requesting review

- [ ] The change does one thing; unrelated refactors and formatting are in separate commits or MRs.
- [ ] Size is reviewable (roughly under 400 changed lines of non-generated code); larger work is split or stacked.
- [ ] Description says **what** changed, **why**, **how it was verified**, risks, and links the ticket. Screenshots or recordings for UI changes.
- [ ] Lint, format, typecheck, tests and build pass locally (commands in AGENTS.md); new behaviour has tests.
- [ ] Self-review of the diff done: no debug code, commented-out code, secrets, TODOs without tickets, or accidental files.
- [ ] Migrations, new dependencies, permission/SDK changes, config/env changes and breaking API changes are called out explicitly.

## Reviewer: priorities

1. **Correctness:** logic errors, edge cases, null handling, concurrency, error handling, resource cleanup, behaviour changes for existing callers.
2. **Security and privacy:** input validation, authorization per resource, injection, secrets, personal data in logs, unsafe dependencies.
3. **Tests:** do they prove the behaviour and the failure paths? Would they fail if the code were wrong?
4. **Design:** right layer and module, reuse of existing code, clear names, no unnecessary complexity, consistent with project patterns.
5. **Operability:** logging, metrics, migrations and rollout safety, feature flags, performance on realistic data.
6. **Readability:** code and comments understandable without the author present.

Skip style issues the formatter and linter enforce.

## Method

- Read the description and ticket first; understand the intent before the code.
- Start with the most important files (domain logic, public APIs, migrations), then tests, then the rest.
- Read surrounding code for context; check callers of changed functions.
- Pull the branch and run it when behaviour is hard to judge from the diff.

## Writing comments

- Be specific and actionable: what is wrong, why it matters, and a suggested fix (use suggestion blocks where the host supports them).
- Label severity so the author can prioritize:
  - **blocking:** must change before merge (bug, security issue, missing test for new behaviour, breaking change).
  - **should:** strongly recommended; merge only with a reason.
  - **nit:** optional polish.
  - **question:** you need to understand something; not a request yet.
- Ask questions instead of making accusations ("What happens if `items` is empty?"). Praise good solutions briefly.
- Keep each comment to one issue; link docs or existing code as evidence.

## Responding to review

- Reply to every comment: fixed (with the commit), disagreed (with reasoning), or deferred (with a ticket link). Do not resolve threads others opened unless the project allows it.
- Push fixes as new commits during review if the team squashes on merge; otherwise follow the project's convention.
- Re-request review when all blocking comments are addressed.

## Approval

- Approve when blocking issues are fixed and CI is green. Small nits can be approved with "LGTM after nits".
- Never approve changes you did not read, or your own change.
