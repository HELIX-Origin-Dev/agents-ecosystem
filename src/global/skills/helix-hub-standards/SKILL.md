---
name: HELIX Hub Standards
description: Maintain the HELIX Origin organization hub (HELIX-Origin-Dev.github.io), repo metadata, icons, org profile sync, and zero-build GitHub Pages conventions
---

Use this skill whenever editing the HELIX Origin hub (`HELIX-Origin-Dev.github.io`, `https://www.helix-origin.club/`), adding/renaming/archiving a `HELIX-Origin-Dev` repository, or syncing the organization profile (`HELIX-Origin-Dev/.github`).

> Forking this ecosystem for another organization? Replace `HELIX-Origin-Dev`, `HELIX-Origin-Dev.github.io`, and `www.helix-origin.club` with your own organization portal repository and domain.

## Zero-build static architecture (`HELIX-Origin-Dev.github.io`)

- Keep the hub **zero-build** for GitHub Pages: pure semantic HTML5 (`index.html`, `404.html`), modular CSS under `assets/css/` (`styles.css`, `tokens.css`, `base.css`, `layout.css`, `components.css`, `sections.css`, `overlays.css`, `responsive.css`), native ES modules under `assets/js/` (`config.js`, `github-service.js`, `markdown.js`, `ui.js`, `app.js`), `.nojekyll`, `robots.txt`, `sitemap.xml`, and root `CNAME` (`www.helix-origin.club`).
- Keep `scripts/sync-status.mjs` zero-dependency Node.js 20+. Do not introduce frontend bundlers, frameworks, or `node_modules` build steps.
- Preserve **cache-busting compatibility** with `.github/workflows/deploy-pages.yml`:
  - Keep JS module filenames lowercase kebab-case (`[a-z-]+\.js`) and import them with single quotes (`from './module-name.js'`).
  - Keep CSS module filenames lowercase kebab-case (`[a-z-]+\.css`) and import them in `assets/css/styles.css` with double quotes (`@import url("./module-name.css");`).
  - Keep `assets/css/styles.css` and `assets/js/app.js` references double-quoted in `index.html` and `404.html` so the deploy workflow stamps `?v=<sha7>` cleanly.

## Repository onboarding, rename, and archival checklist

Whenever creating, renaming, or retiring a repository in `HELIX-Origin-Dev`, keep these surfaces aligned:

1. **Hub metadata (`HELIX-Origin-Dev.github.io/assets/js/config.js`):**
   - Add, rename, or remove the repo key in `PORTAL_CONFIG.repoMeta` (`featured`, `category`, `fallbackDescription`, `docsTitle`, `icon: 'assets/img/repos/<repo>.png'`, `topics`).
   - Never hardcode repo or docs URL overrides in `repoMeta`; live URLs and `homepage` resolve automatically from GitHub API and `scripts/sync-status.mjs`.
   - Keep meta repos (`.github`, `HELIX-Origin-Dev.github.io`) listed in `PORTAL_CONFIG.excludedRepos` and `EXCLUDED_REPOS` in `scripts/sync-status.mjs`.
2. **Repository icon (`HELIX-Origin-Dev.github.io/assets/img/repos/<repo>.png`):**
   - Provide a square **`256×256` PNG** icon matching the HELIX Origin brand style, and delete obsolete icon filenames after a rename.
3. **Social preview (`.github/social-preview.png`):**
   - Generate a **`1280×640` PNG** social preview at `.github/social-preview.png` in the target repository (and mirror to `assets/img/social-preview.png` for the hub itself). Remind the user to upload it in GitHub **Settings → General → Social preview** (not API-configurable).
4. **Organization profile (`HELIX-Origin-Dev/.github`):**
   - Update `profile/README.md` (project tables, Shields.io CI/release badges, and docs links) and `discussions/seed.json` to match any added, renamed, or retired flagship repository.
5. **Telemetry snapshot (`data/status.json`):**
   - Do not hand-edit `data/status.json`. `.github/workflows/deploy-pages.yml` regenerates it automatically on push to `main` and every 30 minutes (`*/30 * * * *`) via `node scripts/sync-status.mjs`.

## Security, Pages, and verification

- Pair with `github-pages-standards`: deploy strictly via `.github/workflows/deploy-pages.yml` (`build_type: "workflow"`, `https_enforced: true`, `cname: "www.helix-origin.club"`).
- Keep `assets/js/markdown.js` XSS-safe when rendering untrusted README or release Markdown, and never commit tokens or credentials in `data/status.json` or `assets/js/config.js`.
- Verify locally over HTTP (ES modules do not run over `file://`), confirm `node --check scripts/sync-status.mjs` and `assets/js/*.js` syntax, confirm every `repoMeta` icon file exists at `256×256`, and verify `Sync Status & Deploy GitHub Pages` completes with `success`.
