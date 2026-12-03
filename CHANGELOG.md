# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). This project does not assign a product version until a release is explicitly declared.

## [Unreleased]

## [0.4.2] - 2026-12-03

### Added

- Added `.github/labeler.yml` and reusable PR labeler/automation, issue triage, and stale management workflows (`pr-automation.yml`, `issue-triage.yml`, `stale.yml`) calling `HELIX-Origin-Dev/.github` with `secrets: inherit` (`PAT_TOKEN` fallback).
- Documented canonical org label sync (`labels/labels.json`, `sync-labels.mjs`) and reusable PR/issue/stale automation standards in `src/global/skills/github-org-profile-standards/SKILL.md`.

## [0.4.1] - 2026-12-03

### Changed

- Updated `src/global/skills/github-org-profile-standards/SKILL.md` to standardize upsert (in-place title/body/category updates via `id` marker + `legacyTitles`) and deduplication in `scripts/seed-discussions.mjs`.

## [0.4.0] - 2026-12-03

### Added

- Added global GitHub Pages standards in `src/global/instructions/10-core-standards.md` and a dedicated on-demand skill `src/global/skills/github-pages-standards/SKILL.md` enforcing GitHub Actions deployment (`build_type: "workflow"`), HTTPS enforcement (`https_enforced: true`), and `HELIX-Origin-Dev` wildcard custom-domain (`*.helix-origin.club`) standards across all six supported agents.
- Added global mdBook standards in `src/global/instructions/10-core-standards.md` and a dedicated on-demand skill `src/global/skills/mdbook-standards/SKILL.md` (with bundled `resources/custom.css`) standardizing `rust`/`navy` themes, `mdbook-mermaid`, cached GitHub Actions Pages builds, and responsive table/code-wrap/mobile CSS fixes across all six supported agents.
- Added global HELIX Origin hub website standards in `src/global/instructions/10-core-standards.md` and a dedicated on-demand skill `src/global/skills/helix-hub-standards/SKILL.md` covering zero-build `HELIX-Origin-Dev.github.io` conventions, cache-busting import formats, `config.js` metadata, `256×256` repo icons, `1280×640` social previews, and `HELIX-Origin-Dev/.github` org profile synchronization across all six supported agents.
- Added global GitHub organization profile repository standards in `src/global/instructions/10-core-standards.md` and a dedicated on-demand skill `src/global/skills/github-org-profile-standards/SKILL.md` covering `HELIX-Origin-Dev/.github` layout (`profile/README.md`, community health defaults, `discussions/seed.json`, and `validate.yml` checks) across all six supported agents.
- Added repository social preview image (`.github/social-preview.png`).

### Fixed

- Enforced the canonical release-notes emoji mapping table directly inside `src/global/skills/release-notes/SKILL.md` and updated `.github/workflows/release.yml` to map changelog category headings and validate required heading emojis automatically.

## [0.3.0] - 2026-11-30

### Added

- Native OS installers: PowerShell 7.x (`scripts/install.ps1`) for Windows and Bash (`scripts/install.sh`) for macOS and Linux, removing the Node.js requirement for installation.
- Dedicated per-agent `instructions/`, `skills/`, and `local/` folders under `adapters/<agent>/` for Claude Code, Codex, Cursor, Google Antigravity, GitHub Copilot, and OpenCode V2, including tailored config skills for each agent.
- Portable installer transforms (`opencode-config`, `antigravity-rule`, `agent-file`, `copilot-agent`, `copilot-prompt`) and multi-source component arrays.
- Unified CI workflow (`.github/workflows/ci.yml`) running PowerShell 7 (`PSScriptAnalyzer`, AST checks, manifest/orphan/skill validation, isolated behavioral tests, and Markdown link checks) and Bash (`bash -n`, `ShellCheck`, and isolated 6-agent end-to-end install tests) on `windows-latest` and `ubuntu-latest`.
- Tag-triggered release packaging workflow (`.github/workflows/release.yml`) producing `agents-ecosystem-<tag>.zip`, SHA-256 checksums, and changelog-backed GitHub Releases with dry-run dispatch support.
- Split GitHub repository rulesets (`branch-safety`, `ci-checks`, `copilot-review`, `pr-reviews`, `release-tags`, `signed-commits`) aligned with sibling `HELIX-Origin-Dev` repositories.
- `.gitattributes` enforcing LF line endings for `*.sh` and CRLF for `*.ps1`.

### Changed

- Collapsed 18 always-on instruction files (~28.5 KB) into one concise shared core (`src/global/instructions/10-core-standards.md`, ~2.4 KB) plus per-agent standards, cutting always-loaded context by ~85–92% and staying well under Antigravity's 24 KB rule cap.
- Made the formal logged research gate (`/research`), `local-reviewer` subagent, and `HANDOFF.md`/`.opencode/PROGRESS.md` updates opt-in/on-demand instead of mandatory on every edit or session start.
- Moved OpenCode-specific configs, skills, commands, and the DCM plugin from `src/global/` into `adapters/opencode/global/` so `src/` holds strictly shared agent-neutral assets.
- Tuned OpenCode V2 default compaction to `buffer: "30%"` and `keep.tokens: 24000` (and aligned DCM default policy to 160k ceiling / 140k threshold / 24k keep / 30% buffer) to avoid frequent compaction and file re-reads.
- Anchored `manifest/assets.json` exclusion patterns to sensitive filename formats so valid Markdown skills/docs are not accidentally blocked.
- Optimized GitHub Actions workflows by caching mdBook binaries, path-filtering Pages and CodeQL runs, and removing the unused dependency-review workflow.

### Breaking

- Replaced `scripts/install.mjs` (Node.js) with native OS installers (`scripts/install.ps1` on Windows PowerShell 7.x and `scripts/install.sh` on macOS/Linux Bash); scripts invoking `node scripts/install.mjs` must migrate to the native installer.
- Relocated OpenCode-specific configs, skills, commands, and the DCM plugin from `src/global/` to `adapters/opencode/global/`.
- Updated adapter install destinations to verified native layouts (`~/.claude/CLAUDE.md` and direct `skills/agents/commands` for Claude Code, `<project>/AGENTS.md` for Codex, `.github/` for GitHub Copilot, and `plugins/agent-ecosystem/rules/AGENTS.md` for Antigravity).
- Removed the `dcm.usage` tool alias (use `dcm.status`), ~43 generic boilerplate skills, redundant `adapters/*/{global,local}/native.json`, and invented Copilot `settings.json` fragments.

### Fixed

- Removed the per-step `ctx.session.hook("context")` system-prompt injection from DCM (`index.ts`) that mutated the system prompt every turn and invalidated provider prompt caching.
- Fixed DCM `resolveGlobalConfigPath()` to honor `OPENCODE_CONFIG_HOME`, excluded ephemeral reasoning tokens from current-step context estimates, cached hardware profile in TUI rendering, pruned old config backups to the latest 5, and removed dead helper code.
- Fixed DCM JSONC config reader and surgical updater (`index.ts`) brace-depth off-by-one and single-line `keep` object bugs using reverse-ordered character-offset edits.
- Fixed Bash installer (`scripts/install.sh`) single-file delimiter collapsing, subshell exit-code swallowing, and macOS Bash 3.2 `set -u` empty-array edge cases; fixed PowerShell 7 installer (`scripts/install.ps1`) `StrictMode` single-element array unrolling, relative `-Project` path resolution, and skill `name:` presence checks.
- Fixed installer skip mode so unchanged/skipped files no longer write `.agent-ecosystem.bak-*` backup files, skipped `.gitkeep` placeholders and empty local instruction stubs, and added `*.agent-ecosystem.bak-*` to `.gitignore`.

### Removed

- Node.js installer (`scripts/install.mjs`).
- ~43 generic boilerplate skills and 138 empty `.gitkeep` skill folders.
- Redundant `adapters/*/{global,local}/native.json`, unused `adapters/opencode/*/plugins.json`, invented Copilot `dcm` settings fragments, and unused `.github/workflows/dependency-review.yml`.

### Security

- Tightened `opencode.jsonc` shell permissions so destructive filesystem, privileged, and remote network commands (`rm`, `Remove-Item`, `sudo`, `curl`, `wget`, `Invoke-WebRequest`, `ssh`, `scp`, `docker rm/rmi/prune`, `kubectl delete/apply`, etc.) require explicit authorization instead of falling through to allow-all.

## [0.2.0] - 2026-11-26

### Added

- Canonical skill display labels use polished Title Case; non-OpenCode adapters emit lowercase kebab-case `name` values from the parent skill directory.
- The installer skips unchanged files on force runs instead of rewriting them.

### Changed

- DCM is copied directly from the canonical source tree into agent-native layouts; no npm package installation is performed.
- OpenCode receives DCM only in the global plugin directory to prevent a duplicate local plugin load.
- Marketplace catalogs are retained as structure only and declare no active npm package source.
- Plugin source documentation now describes direct source installation and the GitHub Packages research boundary.

### Breaking

- The npm install path and GitHub Packages publication are no longer supported; consumers must install from canonical source with the cross-platform installer.
- Automation that depended on the declarative npm plugin source catalog or the publishable DCM package must be removed or rewritten to use direct source installation.

### Removed

- DCM npm package metadata and lockfile.
- GitHub Packages publication workflow and Dependabot npm package entry.
- Declarative npm plugin source catalog.
- `.npmrc.example`.

### Fixed

- Duplicate DCM plugin discovery from the project-local OpenCode plugin directory.
- Unchanged-file backup churn during repeated force installs.

## [0.1.0] - 2026-11-26

### Added

- Canonical global source tree with portable config templates, instructions, skills, agents, commands, templates, and the OpenCode V2-only plugin.
- Local source placeholders for project-scoped assets.
- Manifests for assets, scopes, and six per-agent native adapters.
- Cross-platform installer with global, local, mixed scope, interactive selection, dry-run, and force options.
- Collision handling with timestamped backups and skip-by-default behavior.
- User documentation for installation, scope and collision policy, and troubleshooting.
- Developer documentation for architecture, adapter authoring, testing, and canonical research.
- GitHub-ready root files: `.gitignore`, README, changelog, contributing guide, code of conduct, security policy, support guide, license, issue forms, and pull request template.
- Root roadmap and repository-scope privacy notice with links to canonical research and support paths.
- GitHub Pages documentation source in `docs/` using mdBook, with a custom-domain file and a documentation landing page.
- Repository automation for GitHub Pages deployment, CodeQL analysis, dependency review, Dependabot updates, and CODEOWNERS review protection.
- GitHub Actions workflow that prepares and publishes eligible plugin packages to GitHub Package Registry.
- Real DCM plugin package at version `0.1.0` with OpenCode V2 server and TUI exports.
- Built-in mdBook theme picker with Auto, Light, Rust, Coal, Navy, and Ayu themes, two-tone Rust default, persisted choices, and native sidebar navigation with search.
- Manual workflow dispatch to delete up to 100 failed or cancelled GitHub Actions workflow runs, with an optional capped amount.

### Changed

- Machine-specific config paths normalized into install-time template variables.
- DCM reports current context as a labeled last-completed-step estimate and keeps cumulative session tokens and cost separate as lifetime accounting.
- DCM exposes a complete status view through `dcm.status`, `dcm.usage`, a TUI session panel, `/dcm-status`, and a conservative footer label.
- README documentation links now include the published site, roadmap, privacy notice, and documentation source.
- Package documentation now distinguishes the publishable DCM package from Claude Code and Codex marketplace catalogs.
- Documentation uses built-in mdBook themes with a two-tone Rust default, Navy dark theme, integrated search, syntax highlighting, and Mermaid rendering.
- Documentation uses mdBook's native sidebar navigation, mobile menu, keyboard shortcuts, and default 750px content width.
- Project documentation now contains only product-focused guides and research; site setup and repository-mechanics material is recorded outside the tracked docs.
- GitHub Packages publication workflow uses Node 26 LTS and verified full-SHA action pins.

### Fixed

- DCM no longer presents cumulative session tokens or `cache.read` totals as current context occupancy.

### Security

- Credential-bearing paths excluded before any installer read, copy, log, or output.
- Transitive `glob` and `minimatch` advisories are remediated in the DCM lockfile.
