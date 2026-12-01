---
name: Codex Config
description: Maintain native Codex global and project AGENTS.md, config.toml, skills, and hooks
---

Use this skill when editing `$CODEX_HOME` (`~/.codex/`) or project `AGENTS.md` and `.codex/` files.

## Native Layout

- Global (`$CODEX_HOME`, fallback `~/.codex/`):
  - `AGENTS.md` (or `AGENTS.override.md`) — always-loaded global instructions.
  - `config.toml` — Codex CLI, App, and IDE configuration.
  - `skills/<skill-id>/SKILL.md` — on-demand Agent Skills (`name` matches lowercase kebab-case directory).
- Project:
  - `<project>/AGENTS.md` (and nested directory `AGENTS.md`) — discovered by walking from project root to working directory; do not place project `AGENTS.md` inside `.codex/`.
  - `<project>/.codex/skills/<skill-id>/SKILL.md` — project-local skills.

## Best Practices

- Verify unfamiliar `config.toml` keys or hook events against official docs at <https://developers.openai.com/codex/>.
- Keep `AGENTS.md` concise to stay well under `project_doc_max_bytes` (default 32 KiB).
- Never store `CODEX_HOME` as a hardcoded machine path or commit secrets in `config.toml`.
