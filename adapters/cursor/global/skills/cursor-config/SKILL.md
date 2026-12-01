---
name: Cursor Config
description: Maintain native Cursor rules (.mdc), skills, agents, commands, and local plugins
---

Use this skill when editing `~/.cursor/` or project `.cursor/` files.

## Native Layout

- Global (`~/.cursor/`):
  - `skills/<skill-id>/SKILL.md` — global Agent Skills (`name` must be lowercase kebab-case matching the directory).
  - `plugins/local/<plugin-name>/.cursor-plugin/plugin.json` — local development plugins bundling rules, agents, commands, and skills.
  - `cli-config.json` — Cursor CLI settings.
- Project (`.cursor/`):
  - `.cursor/rules/*.mdc` — project rules requiring YAML frontmatter (`description`, optional `globs`, `alwaysApply: true|false`). Plain `.md` files in `.cursor/rules/` are ignored.
  - `.cursor/skills/<skill-id>/SKILL.md` — project Agent Skills.
  - `.cursor/agents/`, `.cursor/commands/` — project subagents and commands.

## Best Practices

- Verify unfamiliar frontmatter or plugin keys against official docs at <https://cursor.com/docs/>.
- Reserve `alwaysApply: true` for short core rules; use `globs` or description-based selection for everything else to save context tokens.
- Never place secrets or machine-specific paths in `.cursor/` files.
