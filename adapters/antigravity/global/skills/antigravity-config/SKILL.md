---
name: Antigravity Config
description: Maintain native Google Antigravity rules, skills, plugins, hooks, and MCP configurations
---

Use this skill when editing `~/.gemini/config/` or workspace `.agents/` files.

## Native Layout

- Global (`~/.gemini/config/`):
  - `plugins/<plugin-name>/plugin.json` — native plugin bundle (auto-discovers `rules/AGENTS.md`, `skills/`, `hooks.json`, `mcp_config.json`).
  - `rules/`, `skills/<skill-id>/SKILL.md`, `hooks.json`, `mcp_config.json`.
- Workspace (`.agents/`):
  - `GEMINI.md` / `AGENTS.md` (directory-scoped always-on rules, no frontmatter).
  - `.agents/rules/*.md` (optional YAML `trigger`: `always_on`, `model_decision`, `glob`, or `manual`).
  - `.agents/skills/<skill-id>/SKILL.md` (`name` must be lowercase kebab-case matching the directory).
  - `.agents/plugins/<plugin-name>/plugin.json`.

## Best Practices

- Keep every rule file well under the 24,000-byte per-file cap and the 20,000-token aggregate rules budget.
- In native plugins, place `hooks.json` directly at the plugin root (not under `hooks/`), and place consolidated rules at `rules/AGENTS.md`.
- Emit only supported fields in `plugin.json` (`name`, `author`, `homepage`, `repository`, `disabled`).
- Never place secrets or machine-specific paths in tracked `.agents/` files.
