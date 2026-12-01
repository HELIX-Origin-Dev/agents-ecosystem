# Roadmap

Status: active development  
Last reviewed: 2026-11-30

This roadmap describes the intended direction of the portable agent ecosystem repository. It is a planning document, not a release schedule or a promise of dated delivery. No product version is assigned until a release is explicitly declared; current changes are recorded in [CHANGELOG.md](CHANGELOG.md).

Contribution expectations are in [CONTRIBUTING.md](CONTRIBUTING.md).

## Status labels

| Label | Meaning |
|---|---|
| Complete | The delivered behavior is present in the tracked repository state. |
| In progress | Files or plans exist, but verification or user-owned external setup remains. |
| Planned | Work is defined but not yet implemented in this repository. |
| Deferred | Work is intentionally out of scope for the current phase. |

## Milestones

| Milestone | Status | Outcome | Next actions |
|---|---|---|---|
| Repository foundation | Complete | Shared agent-neutral `src/`, six per-agent `adapters/<agent>/` trees, manifests, root health files, and ignore rules are present. | Keep shared rules lean and agent-specific files inside adapters. |
| Native OS installers | Complete | PowerShell 7.x (`scripts/install.ps1`) for Windows and Bash (`scripts/install.sh`) for macOS/Linux replace Node.js; skip-by-default (no junk backups), `--force` backup+overwrite, multi-source arrays, and portable transforms are implemented. | Keep parity between `install.ps1` and `install.sh` under CI. |
| Context & token optimization | Complete | Always-on instructions collapsed (~85–92% reduction); formal research gate, reviewer subagent, and handoff updates made opt-in; boilerplate skills pruned; DCM per-step system-prompt hook removed to preserve prompt caching. | Keep always-on rules well under agent size budgets. |
| Per-agent adapter maturity | Complete | Verified native layouts, standards, and dedicated config skills exist for OpenCode V2, Claude Code, Codex, Cursor, Google Antigravity, and GitHub Copilot. | Re-verify native layouts when upstream agent discovery rules change. |
| CI, docs & governance | Complete | Unified `ci.yml` (PowerShell 7 + Bash behavioral tests, `PSScriptAnalyzer`, `ShellCheck`, manifest & link checks), cached mdBook `pages.yml`, tag-triggered `release.yml`, and split GitHub branch/tag protection rulesets are configured. | Monitor CI runs and keep action pins up to date via Dependabot. |
| Release proposal | Deferred | A SemVer proposal is prepared only when the user declares a release. | Keep all notes under `Unreleased` until that declaration exists. |

```mermaid
flowchart LR
  F["Repository foundation"] --> I["Native OS installers"]
  I --> O["Context optimization"]
  O --> A["Per-agent adapter maturity"]
  A --> G["CI, docs, and governance"]
  G --> R["Release proposal after explicit declaration"]
```

## Scope boundaries

- Six agents are supported through native layouts: OpenCode V2, Claude Code, Codex, Cursor, Google Antigravity, and GitHub Copilot.
- Shared portable assets live in `src/`; per-agent configs, instructions, skills, and plugins live in `adapters/<agent>/`.
- `service.json` and all credential-bearing files are excluded before any read, copy, log, or output.
- Docs use canonical links, GFM, ISO dates, placeholders only, and no machine-specific absolute paths.
- This roadmap does not perform a release; any version bump, tag, or GitHub Release requires explicit action.

## Documentation

- [Published documentation](https://agents-ecosystem.helix-origin.club)
- [Installation](docs/user/installation.md)
- [Scope and collision policy](docs/user/scope-and-collision-policy.md)
- [Troubleshooting](docs/user/troubleshooting.md)
- [Architecture](docs/developer/architecture.md)
- [Developer research index](docs/developer/research/README.md)
