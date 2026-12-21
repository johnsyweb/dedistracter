---
status: accepted
---

# aube with paranoid mode for package management

Dedistracter is a set of shell scripts packaged as a Debian package. Node is used only to run [semantic-release](https://semantic-release.gitbook.io/). The release workflow installed semantic-release and its plugins globally with `npm install -g`, ignoring `package.json`, with no lockfile, no cooling period and no policy for lifecycle scripts. We moved to [aube](https://aube.jdx.dev/) with strict install-time protections, matching the rest of the fleet (nominmaxable, finish-funnel, Eventuate).

## Decision

1. **aube as the sole package manager** — native `aube-lock.yaml`; the workflow installs from it instead of fetching the latest packages on every release.
2. **`paranoid: true`** in `aube-workspace.yaml` — jailed builds, strict store integrity, and a seven-day minimum release age (aligned with Renovate; see ADR 0002).
3. **Explicit build approval** — lifecycle scripts run only when listed in `allowBuilds`, which is currently empty.
4. **CVE audit in CI** — `aube audit --audit-level moderate --ignore-unfixable` via `./script/audit`, and in `./script/cibuild`.
5. **Version pinning** — `node`, `aube` and `shellcheck` in `mise.toml`, `packageManager: "aube@2.11.3"` in `package.json`, and `packageManagerStrictVersion: true`.
6. **Frozen installs in CI** — `aube ci` via `./script/ci-install`.
7. **Local tasks** — `mise run bootstrap`, `update`, `update-deps`, `lint` and `cibuild`.

## Considered options

**Keep `npm install -g` in the workflow (rejected)** — unpinned, uncooled and unaudited code runs with a release token.

**aube without paranoid mode (rejected)** — weaker protection against freshly published malicious packages and unreviewed lifecycle scripts.

## Consequences

- Contributors who only edit the shell scripts still need [mise](https://mise.jdx.dev/) to run `mise run cibuild`.
- New dependencies with lifecycle scripts need an explicit `allowBuilds` entry before CI passes.
