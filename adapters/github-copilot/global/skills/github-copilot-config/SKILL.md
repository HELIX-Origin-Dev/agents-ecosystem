---
name: GitHub Copilot Config
description: Maintain native GitHub Copilot global (~/.copilot) and repository (.github) instructions, skills, agents, prompts, and hooks
---

Use this skill when editing `$COPILOT_HOME` (`~/.copilot/`) or repository `.github/` Copilot files.

## Native Layout

- Global (`$COPILOT_HOME`, fallback `~/.copilot/`):
  - `copilot-instructions.md` — global instructions across all repositories.
  - `instructions/*.instructions.md` — modular instructions with YAML `applyTo` globs.
  - `skills/<skill-id>/SKILL.md` — personal Agent Skills (`name` matches lowercase kebab-case directory).
  - `agents/<agent-id>.agent.md` — personal custom agents (invoked with `/agent`).
  - `prompts/<prompt-id>.prompt.md` — reusable prompt templates.
  - `hooks/hooks.json` — lifecycle hooks (`preCompact` is notification-only).
- Repository (`.github/`):
  - `.github/copilot-instructions.md`, `.github/instructions/*.instructions.md`, `.github/skills/`, `.github/agents/*.agent.md`, `.github/prompts/*.prompt.md`.

## Best Practices

- Verify unfamiliar fields against official docs at <https://docs.github.com/en/copilot/>.
- Never overwrite internal `~/.copilot/config.json` or commit personal local overrides into a repository.
- Use `.agent.md` for custom agents, `.prompt.md` for prompt files, and `.instructions.md` (with `applyTo`) for path-scoped rules.
- Never place secrets or machine-specific paths in tracked `.github/` files.
