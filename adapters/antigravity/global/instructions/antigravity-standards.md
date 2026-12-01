# Antigravity Standards

Applies to Google Antigravity (App, CLI, IDE).

- Global customizations live under `~/.gemini/config/`; workspace customizations live under `.agents/` (or `GEMINI.md` / `AGENTS.md`).
- Keep always-on rule files well below the 24,000-byte per-file cap and 20,000-token aggregate rules budget so nothing is truncated or demoted.
- Prefer progressive disclosure: keep always-on rules lean and place multi-step procedures in on-demand `skills/<skill-id>/SKILL.md`.
- Native plugins use `plugins/<name>/plugin.json` (automatically discovering `rules/AGENTS.md`, `skills/`, `hooks.json`, and `mcp_config.json`).
- Use Antigravity's native `/context` and `/compact` commands for context visibility and checkpoints.
