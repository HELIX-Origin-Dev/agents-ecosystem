---
name: Claude Code Config
description: Maintain native Claude Code global and project instructions, skills, agents, commands, hooks, and plugins
---

Use this skill when editing `~/.claude/` or project `.claude/` files.

## Native Layout

- Global (`~/.claude/`):
  - `CLAUDE.md` — always-loaded user instructions.
  - `settings.json` — user settings, permissions, status line, and hooks.
  - `skills/<skill-id>/SKILL.md` — on-demand skills (`name` must be lowercase kebab-case matching the directory).
  - `agents/<agent-id>.md` — custom subagents with YAML frontmatter (`name`, `description`).
  - `commands/<command-id>.md` — custom slash commands.
- Project (`./` and `./.claude/`):
  - `CLAUDE.md` or `.claude/CLAUDE.md` — repository instructions.
  - `.claude/skills/`, `.claude/agents/`, `.claude/commands/`, `.claude/settings.json`.
  - `.claude/settings.local.json` — personal project overrides (keep git-ignored).

## Best Practices

- Verify unfamiliar settings keys or hook schemas against official docs at <https://code.claude.com/docs/>.
- Keep `CLAUDE.md` short and move specialized procedures into `skills/` so they load on demand.
- Do not bundle skills inside unregistered `plugins/` folders; install directly under `skills/` unless distributing via `/plugin marketplace`.
- Never place secrets, API keys, or machine-specific paths in tracked `.claude/` files.
