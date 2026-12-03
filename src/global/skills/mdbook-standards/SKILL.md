---
name: mdBook Standards
description: Standardize mdBook site configuration, Mermaid integration, cached GitHub Actions builds, and responsive custom CSS fixes
---

Use this skill whenever creating, updating, styling, or auditing an mdBook documentation site.

## Canonical CSS fixes (`docs/css/custom.css`)

Copy the bundled stylesheet from [resources/custom.css](resources/custom.css) into `docs/css/custom.css` (referenced by `additional-css = ["docs/css/custom.css"]` in `book.toml`). It standardizes:

- **Typography:** `Source Sans 3` (`15px`) for prose/headings and `Source Code Pro` (`13px`) for code blocks and inline code.
- **Readable layout width:** `--content-max-width: 1100px` and `--page-padding: 24px`, while capping prose blocks (`p`, `ul`, `ol`, `blockquote`, `h1`–`h6`) at `max-width: 78ch` so wide tables and Mermaid diagrams can use the full width without over-wide text lines.
- **Word-wrap & overflow protection:** `overflow-wrap: break-word; word-break: normal;` across prose, headings, lists, links, tables, table inline code/links, code blocks, sidebar links, and menu titles.
- **Table layout fixes:** `.table-wrapper` horizontal overflow protection, `width: 100%; table-layout: fixed; border-collapse: collapse; font-size: 13.5px;`, compact `padding: 4px 6px; vertical-align: top;`, and `white-space: normal;` on `th/td code` and `th/td a`.
- **Media & Mermaid centering:** `max-width: 100%; height: auto;` on `img`, `video`, `svg`, and `.mermaid svg`, with centered `.content .mermaid` blocks (`display: block; margin-inline: auto;`).
- **Code wrapping:** `white-space: pre-wrap;` on `.content pre > code` and `white-space: normal;` on `.content :not(pre) > code` so long commands and paths wrap cleanly without overflowing.
- **Mobile breakpoint (`max-width: 620px`):** Tighter `--page-padding: 12px`, `overflow-wrap: anywhere !important; word-break: break-word !important;` across content/table/code/sidebar elements, `padding: 0.75rem;` on code blocks, and `max-width: none;` on prose blocks.

## Standard `book.toml`

Use built-in mdBook themes (`rust` default light, `navy` preferred dark), built-in search, and the `mdbook-mermaid` preprocessor:

```toml
[book]
title = "<Project Name>"
authors = ["HELIX-Origin-Dev"]
description = "<Concise project documentation description>"
src = "docs"
language = "en"

[build]
build-dir = "book"
create-missing = false

[preprocessor.mermaid]
command = "mdbook-mermaid"

[output.html]
default-theme = "rust"
preferred-dark-theme = "navy"
site-url = "https://<repo>.helix-origin.club/"
cname = "<repo>.helix-origin.club"
git-repository-url = "https://github.com/HELIX-Origin-Dev/<repo>"
edit-url-template = "https://github.com/HELIX-Origin-Dev/<repo>/edit/main/{path}"
additional-js = ["mermaid.min.js", "mermaid-init.js"]
additional-css = ["docs/css/custom.css"]

[output.html.search]
enable = true
```

> Forking for another organization? Replace `HELIX-Origin-Dev` and `<repo>.helix-origin.club` with your organization and domain.

## Repository layout & `.gitignore`

- Required tracked files: `book.toml`, `docs/SUMMARY.md`, `docs/index.md`, `docs/CNAME` (matching `cname`), `docs/css/custom.css`, and `.github/workflows/pages.yml`.
- Keep build-generated outputs ignored in `.gitignore`: `book/`, `mermaid.min.js`, and `mermaid-init.js` (generated dynamically during CI via `mdbook-mermaid install .` and `mdbook build`).

## GitHub Actions workflow (`.github/workflows/pages.yml`)

Pair with `github-pages-standards` (`build_type: "workflow"` and `https_enforced: true`):

- Trigger on `push` to `main` filtered to `docs/**`, `book.toml`, and `.github/workflows/pages.yml`, plus `workflow_dispatch`.
- Permissions: `contents: read`, `pages: write`, `id-token: write`; concurrency group `"pages"` with `cancel-in-progress: false`.
- Cache `~/.cargo/bin/mdbook` and `~/.cargo/bin/mdbook-mermaid` via `actions/cache` before running `cargo install mdbook mdbook-mermaid --locked`.
- Run `mdbook-mermaid install .`, then `mdbook build`, upload `book` via `actions/upload-pages-artifact` (`include-hidden-files: true`), and deploy via `actions/deploy-pages`.

## Verification

1. Confirm `book.toml` sets `default-theme = "rust"`, `preferred-dark-theme = "navy"`, `create-missing = false`, `additional-css = ["docs/css/custom.css"]`, and matching `site-url`/`cname`.
2. Confirm `docs/css/custom.css` matches [resources/custom.css](resources/custom.css) (including table fixes, Mermaid centering, code wrapping, and `@media (max-width: 620px)` mobile rules).
3. Confirm `0` broken relative Markdown links across `docs/` and that `Deploy mdBook site to Pages` passes cleanly.
