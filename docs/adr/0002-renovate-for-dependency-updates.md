---
status: accepted
---

# Renovate for dependency updates (replacing Dependabot)

Dependabot's npm ecosystem does not refresh `aube-lock.yaml`, and the repository had no pull request CI for it to gate on. We want the fleet pattern: hosted Renovate, seven-day cooling, automerge when every check is green, and lock regeneration without a custom GitHub App.

## Decision

1. **Mend Renovate (hosted)** owns npm, GitHub Actions and Docker base-image updates via [johnsyweb/renovate-config](https://github.com/johnsyweb/renovate-config).
2. **aube-lock workflow** on `renovate/**` regenerates `aube-lock.yaml`, runs `./script/cibuild`, and publishes the `renovate-verify` Check Run on the final HEAD. After a lockfile commit it approves the pull request runs waiting on that commit, so the real required checks run there. A `workflow_dispatch` run isn't linked to the pull request, so it can't satisfy them. It never publishes copies of those checks: a copy can pass before the real CI has finished.
3. **Merge gate** — the `require-ci-clean-build` ruleset, managed in [johnsyweb/github-infra](https://github.com/johnsyweb/github-infra), requires `renovate-verify` and `ci`. aube-lock publishes `renovate-verify` on Renovate pushes; the `renovate-verify` job in `ci.yml` publishes the same name for every other pull request once `ci` passes. The `ci` job is never skipped on Renovate pull requests, because GitHub counts a skipped required check as passing.
4. **Releases push over SSH** — a ruleset blocks `GITHUB_TOKEN` pushes to `main` on a user-owned repository, so the release job pushes with the write deploy key titled `semantic-release` (secret `RELEASE_DEPLOY_KEY`), which inherits the ruleset bypass. Keep only that write key.
5. **Renovate membership** is declared in github-infra.
6. **Atomic cutover** — `.github/dependabot.yml` is removed in the same change as Renovate lands.
7. **Cooling** — Renovate `minimumReleaseAge: 7 days`; aube `minimumReleaseAge: 10080` (minutes).
8. **Commits** — Conventional Commits `chore(deps): …`.
9. **Local** — `mise run update-deps` runs `aube outdated` then `aube update` (within ranges).
10. **allowBuilds** — fail closed; human review when a new lifecycle script appears.

## Considered options

**Keep Dependabot (rejected)** — less aligned with the fleet; Dependabot does not understand aube.

**Self-hosted Renovate for postUpgradeTasks (rejected)** — more moving parts; hosted Renovate plus aube-lock Check Runs matches the rest of the fleet.

## Consequences

- Add this repository to github-infra `renovate/repos.yaml` and `renovate/rulesets.yaml`.
- Open Dependabot PRs are closed after cutover; Renovate becomes the sole updater.
