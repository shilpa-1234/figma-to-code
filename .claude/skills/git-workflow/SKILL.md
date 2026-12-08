---
name: git-workflow
description: Git and merge-request workflow conventions — branch naming, Conventional Commits, small focused commits, keeping branches up to date, merge/pull request descriptions, CI expectations and safe git operations. Use when creating branches, writing commit messages, preparing or updating a merge/pull request, or resolving conflicts.
metadata:
  version: '1.0.0'
  author: Smart Guide skill library
  smartguide-match-any: 'web mobile backend'
---

# Git workflow

Follow the repository's CONTRIBUTING guide, branch protection rules and PR/MR templates first. These rules are the defaults.

## Branches

- Never commit directly to the default or protected branches (`main`, `master`, `develop`, `release/*`).
- Branch from the up-to-date default branch: `git fetch origin && git switch -c <type>/<ticket>-<short-slug> origin/main`.
- Names: `feat/PROJ-123-checkout-coupons`, `fix/PROJ-456-null-cart-total`, `chore/upgrade-gradle`, `docs/…`, `refactor/…`, `test/…`. Lowercase, hyphens, ticket key when there is one.
- One branch per logical change; delete merged branches.

## Commits

- [Conventional Commits](https://www.conventionalcommits.org): `<type>(<scope>): <imperative summary>` — types `feat`, `fix`, `refactor`, `perf`, `test`, `docs`, `build`, `ci`, `chore`, `revert`. Breaking changes with `!` and a `BREAKING CHANGE:` footer.
- Summary ≤ 72 characters, imperative mood ("add", not "added"), no trailing period. Body explains why and any trade-offs; reference the ticket (`Refs: PROJ-123`).
- Small, focused commits that each build and pass tests; separate formatting-only and refactoring commits from behaviour changes.
- Never commit secrets, `.env` files, build output, dependencies (`node_modules`, `Pods`, `build/`), IDE settings or large binaries; respect `.gitignore`.

## Staying up to date

- Rebase your own feature branch on the default branch to resolve conflicts early (`git fetch && git rebase origin/main`), unless the team prefers merge commits. Never rebase shared branches others have pulled.
- Resolve conflicts by understanding both sides; run the tests after resolving.

## Merge / pull requests

- Open as draft early for visibility; mark ready when CI is green and the self-review is done.
- Title follows the commit convention. Description uses the repository template and covers:
  - **What** changed and **why** (link the ticket);
  - **How it was verified** (commands run, test results, screenshots/recordings for UI);
  - **Risks and rollout**: migrations, feature flags, config/env changes, breaking API changes, new dependencies or permissions;
  - follow-ups left out of scope.
- Keep MRs small (aim < 400 changed lines of non-generated code); stack or split bigger work.
- Address every review comment (fix, explain or defer with a ticket); re-request review after changes.

## CI

- All required checks must pass before merge: lint, format, typecheck, tests, build, security scans.
- Do not skip, disable or retry-until-green failing checks; fix the cause or open a ticket with an owner for flaky tests.

## Safe operations

- Never force-push to shared or protected branches; on your own branch prefer `git push --force-with-lease`.
- Never rewrite published history of the default branch, delete remote branches you do not own, or run `git reset --hard`/`git clean -fd` on work that is not committed or stashed.
- Use `git revert` to undo merged changes.
- Tags and releases follow the project's versioning (SemVer) and are created by the release process, not by hand on feature branches.
