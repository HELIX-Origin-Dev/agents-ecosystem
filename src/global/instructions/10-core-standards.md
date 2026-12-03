# Core Agent Standards

These rules apply across all projects and supported agents.

## Local-Only Workspace and Git Safety

- Read-only `git` and `gh` inspection (`status`, `diff`, `log`, `show`, `ls-files`, `check-ignore`, `blame`, `grep`, `rev-parse`, `remote -v`, `gh pr/issue/run/repo view|list`) is allowed without prompting.
- Mutating `git` or `gh` commands (`add`, `commit`, `push`, `pull`, `fetch`, `clone`, `tag`, `publish`, remote edits, or remote mutations) require fresh explicit user authorization for the exact command in the current turn. Treat any durable "always" approval for a git/gh mutation as once-only.
- Leave changes local and unstaged unless the user explicitly asks otherwise.
- Do not add remote MCP servers, HTTP skill catalogs, or machine-specific absolute paths to tracked files.

## Secret Hygiene and Ignored Artifacts

- Never write, print, log, or commit secret values, API keys, tokens, cookies, `.env` values, webhook URLs, usernames, or passwords in tracked files, logs, tests, or summaries. Use placeholders such as `<VALUE>` in examples.
- Keep local-only artifacts (`HANDOFF.md`, `.opencode/`, `.env*`, cookie/credential exports) ignored and untracked.
- Never mention local-only tooling, local paths, or local-only setup in tracked project documentation.

## Research and Verification (Proportionate)

- Verify non-obvious external APIs, schemas, CLI flags, or third-party config against official documentation before editing when uncertain.
- Do **not** run a formal research-log gate or stop for pre-edit approval on routine edits unless the user explicitly asks for `/research` or a formal review gate.
- After meaningful edits, re-read changed files, run the relevant local checks or tests when available, inspect `git status --short` / `git diff` as appropriate, and report what ran vs. what remains unverified.

## Continuity, Docs, and Releases (On-Demand)

- If a project already has `HANDOFF.md` or `.opencode/PROGRESS.md` and you are resuming or pausing multi-session work, read or update them concisely. Do not create or rewrite them unprompted for quick or single-turn tasks.
- Keep each technical fact in one canonical document and link to it instead of duplicating.
- Do not invent or assign release versions unless the user explicitly declares a release. Keep notes under `Unreleased` in `CHANGELOG.md` and use the `release-notes` skill when asked to prepare a release.

## GitHub Pages Standards

- Always configure GitHub Pages sites to deploy via GitHub Actions workflows (`build_type: "workflow"`), never legacy branch-based publishing (`legacy`).
- Always enforce HTTPS (`https_enforced: true`) on GitHub Pages sites once the TLS certificate is provisioned/approved, and re-verify `build_type` and `https_enforced` after creating, migrating, or renaming a repository.
- For `HELIX-Origin-Dev` repositories, a wildcard DNS/CDN record (`*.helix-origin.club`) automatically routes `<repo>.helix-origin.club` to GitHub Pages (and `www.helix-origin.club` for `HELIX-Origin-Dev.github.io`): keep Pages `cname` and repo `homepage` aligned and do not ask the user to create per-repo DNS `CNAME` records.
- Use the `github-pages-standards` skill for GitHub Pages workflows, custom-domain/wildcard-DNS checks, and verification steps.
