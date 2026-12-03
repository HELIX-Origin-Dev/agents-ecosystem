---
name: GitHub Org Profile Standards
description: Maintain the GitHub organization profile and default community health repository (HELIX-Origin-Dev/.github)
---

Use this skill whenever editing `HELIX-Origin-Dev/.github`, updating default community health files, or syncing the public organization profile after adding, renaming, or archiving a repository.

> Forking this ecosystem for another organization? Replace `HELIX-Origin-Dev`, `www.helix-origin.club`, and `*.helix-origin.club` with your own organization handle and domain.

## Canonical repository layout (`<org>/.github`)

- **`profile/README.md`** — Public landing page rendered at `https://github.com/HELIX-Origin-Dev`:
  - Centered hero banner linking to `https://www.helix-origin.club/` (`assets/img/social-preview.png`, `width="760"`), followed by `for-the-badge` (`height="28"`) summary pills (Portal & Live Status, Discussions Hub, License, Verified Releases).
  - Concise `## About HELIX Origin` overview linking to `https://www.helix-origin.club/`.
  - Structured flagship project tables (`Project`, `Scope`/`Category`, `Highlights`/`Description`, `Docs`, `Status / Release`) using `flat-square` (`height="20"`) Shields.io release and CI badges, with docs pointing to `https://<repo>.helix-origin.club/`.
  - `## Engineering Principles` summarizing installation isolation, SHA-256 verified releases, CI + Actions-deployed mdBook docs with enforced HTTPS, and strict secret hygiene.
  - `## Community & Resources` linking via relative paths (`../CONTRIBUTING.md`, `../SECURITY.md`, `../SUPPORT.md`) so the CI Markdown link checker validates them directly.
- **Root community health defaults:**
  - `README.md` — concise index of the `.github` repository contents.
  - `SECURITY.md` — private vulnerability disclosure via GitHub Security Advisories (never public issues) and secret hygiene rules.
  - `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SUPPORT.md` — default org-wide contribution, conduct, and support policies.
  - `PULL_REQUEST_TEMPLATE.md` — concise summary, verification checklist, and checks-run block.
  - `ISSUE_TEMPLATE/config.yml` (`blank_issues_enabled: false` + contact links for Discussions Hub, Live Portal, and `SECURITY.md`) plus `bug_report.yml` and `feature_request.yml`.
- **Discussions seeder (upsert & deduplicate):**
  - `discussions/seed.json` — JSON array of starter discussions with unique lowercase kebab-case `id`, `categorySlug`, `title`, optional `legacyTitles` (for seamless title renames), and `body` strings matching current flagship repositories and `https://<repo>.helix-origin.club/` links.
  - `scripts/seed-discussions.mjs` — zero-dependency Node.js 20+ idempotent seeder that embeds an invisible `<!-- helix-seed-id: <id> -->` marker, matches existing discussions by seed ID or current/`legacyTitles`, updates title/body/category in-place (`updateDiscussion`), and deduplicates extras (`deleteDiscussion`, keeping the thread with the most comments, tie-broken by oldest `number`).
  - `.github/workflows/seed-discussions.yml` — manual `workflow_dispatch` workflow with `dry_run` and `deduplicate` inputs and `discussions: write`.
- **Canonical labels & PR/Issue automation (`HELIX-Origin-Dev/.github`):**
  - `labels/labels.json`, `scripts/sync-labels.mjs`, & `.github/workflows/sync-labels.yml` — canonical organization label taxonomy (type, `area:*`, triage/lifecycle, and `size/XS`–`size/XL`) synced idempotently across all active non-fork `HELIX-Origin-Dev` repos using `${{ secrets.PAT_TOKEN || secrets.GITHUB_TOKEN }}`.
  - `.github/workflows/reusable-pr-automation.yml` — reusable `workflow_call` using `actions/labeler@v7` (path rules from base `.github/labeler.yml`), `size/*` labeling, and conventional PR title / Dependabot labeling. **Security invariant:** under `pull_request_target`, never checkout or execute untrusted PR head code.
  - `.github/workflows/reusable-issue-triage.yml` — reusable `workflow_call` applying `needs-triage` on open/reopen, keyword-based topic labels, automatic `needs-triage` removal when a maintainer classifies the issue, and a deduplicated one-time welcome for first-time contributors (`<!-- helix-issue-welcome -->`).
  - `.github/workflows/reusable-stale.yml` — reusable `workflow_call` running `actions/stale@v10` weekly (60d/14d issues, 30d/14d PRs, exempting `pinned`, `security`, `in-progress`, `good first issue`, `help wanted`, `dependencies`, and milestones).
  - Every `HELIX-Origin-Dev` repo adds a tailored `.github/labeler.yml` (`actions/labeler@v7` `changed-files` / `any-glob-to-any-file` syntax) and thin caller workflows (`pr-automation.yml`, `issue-triage.yml`, `stale.yml`) passing `secrets: inherit` so reusable workflows use `${{ secrets.PAT_TOKEN || secrets.GITHUB_TOKEN }}` when elevated permissions are needed.
- **CI validation (`.github/workflows/validate.yml`):**
  - Runs on `push` to `main`, `pull_request`, and `workflow_dispatch` with `contents: read`.
  - Validates `node --check scripts/seed-discussions.mjs` and `scripts/sync-labels.mjs`, `discussions/seed.json` schema (`id`, `categorySlug`, `title`, `body`, `legacyTitles`), `labels/labels.json` schema (unique names & 6-char hex colors), and `0` broken relative Markdown links across the repository.

## Cross-repository sync triggers

Whenever creating, renaming, archiving, or materially changing a flagship repository in `HELIX-Origin-Dev`, update **both** `HELIX-Origin-Dev/.github` and `HELIX-Origin-Dev.github.io` (`helix-hub-standards`):

1. Update project tables, badge URLs, and docs links in `profile/README.md`.
2. Update repository references, wishlist/ideas threads, and example tags in `discussions/seed.json`.
3. Update `ISSUE_TEMPLATE/config.yml` if org-wide scope wording changed.
4. Confirm zero stale repository names or legacy domain URLs remain anywhere in `<org>/.github`.

## Safety and verification

- Never include secrets, tokens, webhook URLs, or machine-specific local paths in tracked files.
- Do not trigger `seed-discussions.yml` or push changes without explicit user authorization in the current turn.
- Before finishing edits to `<org>/.github`, run `node --check scripts/seed-discussions.mjs`, validate `discussions/seed.json`, verify `0` broken relative Markdown links, and confirm `Validate Organization Community Health Files` passes on CI.
