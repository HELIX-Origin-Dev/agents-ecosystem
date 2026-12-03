---
name: GitHub Pages Standards
description: Enforce GitHub Actions workflow deployment, HTTPS enforcement, and HELIX-Origin-Dev wildcard custom-domain standards for GitHub Pages sites
---

Use this skill whenever creating, configuring, migrating, renaming, or auditing a GitHub Pages site or its deployment workflow.

## Core requirements

- **GitHub Actions deployment only (`build_type: "workflow"`):** Always configure GitHub Pages to build and deploy via a GitHub Actions workflow (`actions/configure-pages`, `actions/upload-pages-artifact`, `actions/deploy-pages`), never legacy branch-based publishing (`legacy`).
- **Always enforce HTTPS (`https_enforced: true`):** Whenever enabling GitHub Pages, setting or changing a custom domain (`cname`), or renaming a repository, verify `https_enforced` via `gh api repos/<owner>/<repo>/pages` and ensure `https_enforced: true` is enabled once the TLS certificate is approved or issued.
  - Note: updating `cname` or renaming a repository can reset `https_enforced` to `false` until re-enabled after certificate provisioning.
- **Workflow hygiene:**
  - Use least-privilege permissions (`contents: read`, `pages: write`, `id-token: write`).
  - Use a dedicated concurrency group (`group: pages`, `cancel-in-progress: false`) so active deployments are not interrupted mid-publish.
  - Filter `push` triggers to documentation/site paths (plus `workflow_dispatch`) and cache build tools (such as `mdBook`) where applicable.

## Organization wildcard DNS policy (`HELIX-Origin-Dev`)

> Forking this ecosystem for another GitHub organization? Update the organization name and wildcard domain below to match your own DNS setup.

- **Wildcard DNS/CDN (`*.helix-origin.club`):** A wildcard DNS/CDN record is already configured for all repositories under `HELIX-Origin-Dev`, automatically routing `<repo>.helix-origin.club` to GitHub Pages.
- **Project sites:** Set Pages `cname` to `<repo>.helix-origin.club`, repository `homepage` to `https://<repo>.helix-origin.club/`, and keep any static `docs/CNAME` or `book.toml` `site-url` aligned on repo creation or rename.
- **Organization portal (`HELIX-Origin-Dev.github.io`):** Uses `www.helix-origin.club` (`https://www.helix-origin.club/`).
- **No manual per-repo DNS records:** Do not instruct the user to manually create per-repo DNS `CNAME` records under `helix-origin.club`.

## Authorization boundary

- Read-only inspection (`gh api repos/<owner>/<repo>/pages`, `gh run list`, `gh run view`, HTTP `HEAD` verification) is allowed without prompting.
- Any mutating `gh api` call (`POST` or `PUT` on `/pages` to change `build_type`, `cname`, or `https_enforced`) requires fresh explicit user authorization in the current turn.

## Verification

1. Confirm `gh api repos/<owner>/<repo>/pages` reports `build_type: "workflow"`, the expected `cname`, and `https_enforced: true`.
2. Confirm the GitHub Actions Pages workflow completes with `success`.
3. Confirm the published site returns `HTTP 200` over `https://` and redirects `http://` to `https://`.
